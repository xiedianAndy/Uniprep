//
//  SupabaseClient.swift
//  Uniprep
//
//  Supabase wrapper with optional dependency.
//  - If Supabase SDK is installed: real implementation is enabled.
//  - If not installed: code still compiles and calls will throw a clear error.
//
//  Created by Auto on 2026/1/14.
//

import Foundation

#if canImport(Supabase)
import Supabase
#endif

/// Supabase 客户端单例
/// 用于管理与 Supabase 后端的所有交互
final class SupabaseManager {
    static let shared = SupabaseManager()

#if canImport(Supabase)
    /// Supabase 客户端实例（仅在安装 Supabase SDK 时可用）
    let client: SupabaseClient
#endif

    private init() {
#if canImport(Supabase)
        let supabaseURL = URL(string: SupabaseConfig.url)!
        let supabaseKey = SupabaseConfig.anonKey
        let options = SupabaseClientOptions(
            auth: .init(emitLocalSessionAsInitialSession: true)
        )
        self.client = SupabaseClient(supabaseURL: supabaseURL, supabaseKey: supabaseKey, options: options)
#else
        // Supabase SDK 未安装：保持可编译
#endif
    }
    
    // MARK: - 日期格式化工具
    
    /// 将 Date 转换为 PostgreSQL date 格式字符串 (yyyy-MM-dd)
    static func dateToString(_ date: Date?) -> String? {
        guard let date = date else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }
    
    /// 将 PostgreSQL date 格式字符串 (yyyy-MM-dd) 转换为 Date
    static func stringToDate(_ string: String?) -> Date? {
        guard let string = string else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.date(from: string)
    }

    // MARK: - 认证方法（不依赖 Supabase 类型的公开 API）

    /// 邮箱密码注册/登录
    /// - 已有用户：直接登录
    /// - 新用户：自动注册；若开启邮箱验证则会抛出 `emailVerificationRequired`
    func signInWithEmail(email: String, password: String) async throws -> User {
#if canImport(Supabase)
        do {
            let session = try await client.auth.signIn(email: email, password: password)
            return try await fetchOrCreateUser(from: session.user)
        } catch {
            let msg = error.localizedDescription.lowercased()
            // 重要：不要把“密码错误”当成“未注册”去走注册流程，否则会误发验证邮件。
            //
            // Supabase 真实行为：很多情况下都会返回类似 "Invalid login credentials"
            // 并不能可靠区分「用户不存在」和「密码错误」。
            //
            // 这里采取更符合主流 App 的策略：
            // - 默认把登录失败当成“密码错误/账号不存在”，提示用户检查；
            // - 只有在明确识别到 “user not found / user does not exist” 等文案时，才尝试走注册（可选）。
            if msg.contains("user not found") || msg.contains("user does not exist") {
                return try await signUpWithEmail(email: email, password: password)
            }
            throw SupabaseAuthError.invalidCredentials
        }
#else
        throw SupabaseAuthError.sdkNotInstalled
#endif
    }

    /// 邮箱密码注册
    func signUpWithEmail(email: String, password: String) async throws -> User {
#if canImport(Supabase)
        let response = try await client.auth.signUp(email: email, password: password)

        // 如果开启邮箱验证，session 可能为空
        if response.session == nil {
            throw SupabaseAuthError.emailVerificationRequired
        }

        // supabase-swift 2.x：signUp 返回的 user 为非 Optional
        let authUser = response.user
        return try await fetchOrCreateUser(from: authUser)
#else
        throw SupabaseAuthError.sdkNotInstalled
#endif
    }

    /// 发送邮箱 OTP 验证码（用于注册/登录）
    func sendEmailOTP(email: String) async throws {
#if canImport(Supabase)
        try await client.auth.signInWithOTP(email: email)
#else
        throw SupabaseAuthError.sdkNotInstalled
#endif
    }
    
    /// 使用 OTP 验证码登录/注册
    /// - Parameters:
    ///   - email: 邮箱地址
    ///   - token: 验证码
    ///   - type: OTP 类型（.email 用于登录，.signup 用于注册）
    func verifyOTP(email: String, token: String, type: OTPType = .email) async throws -> User {
#if canImport(Supabase)
        // 注意：verifyOTP 在 supabase-swift 2.x 返回的是 Auth.AuthResponse（不是 Session）
        let response: Auth.AuthResponse
        switch type {
        case .signup:
            response = try await client.auth.verifyOTP(email: email, token: token, type: .signup)
        case .email:
            response = try await client.auth.verifyOTP(email: email, token: token, type: .email)
        case .magiclink:
            response = try await client.auth.verifyOTP(email: email, token: token, type: .magiclink)
        }

        // 绝大多数情况下，验证成功会带 session；若为空则说明尚未完成有效会话建立
        guard let session = response.session else {
            throw SupabaseAuthError.emailVerificationRequired
        }

        return try await fetchOrCreateUser(from: session.user)
#else
        throw SupabaseAuthError.sdkNotInstalled
#endif
    }
    
    /// OTP 类型枚举
    enum OTPType {
        case email     // 登录
        case signup    // 注册
        case magiclink // Magic Link 模板发 6 位验证码时用
    }

    /// 登出
    func signOut() async throws {
#if canImport(Supabase)
        try await client.auth.signOut()
#else
        // no-op
#endif
    }

    /// 提交反馈（存入 feedbacks 表）
    func submitFeedback(content: String, userId: String?, deviceInfo: String) async throws {
#if canImport(Supabase)
        let payload = FeedbackRecord(
            userId: userId,
            content: content,
            deviceInfo: deviceInfo,
            createdAt: ISO8601DateFormatter().string(from: Date())
        )
        try await client.from("feedbacks").insert(payload).execute()
#else
        throw SupabaseAuthError.sdkNotInstalled
#endif
    }

    // MARK: - 以下 API 仅在安装 Supabase SDK 时可用

#if canImport(Supabase)
    /// feedbacks 表记录
    private struct FeedbackRecord: Codable {
        let userId: String?
        let content: String
        let deviceInfo: String
        let createdAt: String

        enum CodingKeys: String, CodingKey {
            case userId = "user_id"
            case content
            case deviceInfo = "device_info"
            case createdAt = "created_at"
        }
    }

    func getCurrentSession() async throws -> Session? {
        try await client.auth.session
    }

    func getCurrentUser() async throws -> Auth.User? {
        try await client.auth.user()
    }
    
    /// 合并时转移源用户的 Google 身份到当前用户（需先执行迁移 20260131120000_transfer_identity_on_merge.sql）
    func transferGoogleIdentityOnMerge(sourceUserId: String, targetUserId: String) async throws -> Bool {
        struct RpcResponse: Decodable {
            let success: Bool?
            let identity_transferred: Bool?
            let error: String?
        }
        let params: [String: String] = [
            "source_user_id": sourceUserId,
            "target_user_id": targetUserId
        ]
        let response: RpcResponse = try await client
            .rpc("transfer_google_identity_on_merge", params: params)
            .execute()
            .value
        return response.success == true && (response.identity_transferred == true || response.identity_transferred == nil)
    }
    
    /// 解析登录用邮箱：用户输入主邮箱或任意关联邮箱（Google/Facebook/Apple），返回该账号的主邮箱
    /// 用于「关联邮箱 + 主账号密码」登录（方案一）。解码异常或 RPC 失败时返回 nil，避免崩溃。
    func resolveLoginEmail(identifier: String) async throws -> String? {
        struct ScalarString: Decodable {
            let value: String?
            init(from decoder: Decoder) throws {
                let c = try decoder.singleValueContainer()
                if c.decodeNil() { value = nil }
                else { value = try c.decode(String.self) }
            }
        }
        let params: [String: String] = ["identifier": identifier]
        do {
            let result: ScalarString = try await client
                .rpc("resolve_login_email", params: params)
                .execute()
                .value
            return result.value
        } catch {
            // 解码失败或 RPC 未部署时抛出，由调用方回退为 identifier
            throw error
        }
    }
    
    /// 同步当前用户的 linked_emails（关联/解绑 Google/Facebook/Apple 后由客户端调用）
    func updateLinkedEmails(_ emails: [String]) async throws {
        let params: [String: [String]] = ["emails": emails]
        try await client
            .rpc("update_linked_emails", params: params)
            .execute()
    }

    // MARK: - Profiles 表（与你的 SUPABASE_PROFILE_SETUP.md 对齐）

    /// profiles 表记录（只包含 profiles 真实存在的字段）
    private struct ProfileRecord: Codable {
        let id: String
        var nickname: String?
        var avatarUrl: String?
        var birthday: String?  // 使用字符串存储日期 (yyyy-MM-dd)
        var gender: String?
        var updatedAt: Date?

        enum CodingKeys: String, CodingKey {
            case id
            case nickname
            case avatarUrl = "avatar_url"
            case birthday
            case gender
            case updatedAt = "updated_at"
        }
    }

    /// profiles 更新 payload（只更新 profiles 字段）
    private struct ProfileUpdatePayload: Encodable {
        var nickname: String?
        var avatarUrl: String?
        var birthday: String?  // 使用字符串存储日期 (yyyy-MM-dd)
        var gender: String?
        var updatedAt: Date?

        enum CodingKeys: String, CodingKey {
            case nickname
            case avatarUrl = "avatar_url"
            case birthday
            case gender
            case updatedAt = "updated_at"
        }
    }

    private func merge(authUser: Auth.User, profile: ProfileRecord) -> User {
        var merged = User(
            id: authUser.id.uuidString,
            email: authUser.email,
            phone: authUser.phone,
            nickname: profile.nickname,
            avatarUrl: profile.avatarUrl,
            emailVerified: authUser.emailConfirmedAt != nil,
            phoneVerified: authUser.phoneConfirmedAt != nil,
            birthday: SupabaseManager.stringToDate(profile.birthday),
            gender: profile.gender.flatMap { Gender(rawValue: $0) },
            createdAt: authUser.createdAt,
            updatedAt: profile.updatedAt ?? Date()
        )
        // 如果 gender 存的是非枚举值（历史数据），保持 nil，不阻塞主流程
        if profile.gender != nil && merged.gender == nil {
            merged.gender = nil
        }
        return merged
    }

    /// 从 Supabase Auth 用户获取或创建应用用户
    /// 注意：iOS 端不再访问 public.users（避免 schema 不一致导致报错）
    func fetchOrCreateUser(from authUser: Auth.User) async throws -> User {
        let userId = authUser.id.uuidString.lowercased()
        do {
            let profile: ProfileRecord = try await client
                .from("profiles")
                .select()
                .eq("id", value: userId)
                .single()
                .execute()
                .value
            return merge(authUser: authUser, profile: profile)
        } catch {
            // profiles 不存在：创建一行最小记录（依赖你已配置的 insert policy / trigger）
            let defaultNickname = authUser.email?.split(separator: "@").first.map(String.init)
            let newProfile = ProfileRecord(
                id: authUser.id.uuidString,
                nickname: defaultNickname,
                avatarUrl: nil,
                birthday: nil,
                gender: nil,
                updatedAt: Date()
            )
            do {
                try await client.from("profiles").insert(newProfile).execute()
                return merge(authUser: authUser, profile: newProfile)
            } catch {
                let errorMsg = error.localizedDescription.lowercased()
                let errorString = String(describing: error).lowercased()
                
                // 主键冲突：profile 已存在（可能由 Supabase 触发器自动创建），改为 SELECT 获取
                if errorMsg.contains("duplicate key") || errorMsg.contains("profiles_pkey") || errorString.contains("duplicate key") {
                    let profile: ProfileRecord = try await client
                        .from("profiles")
                        .select()
                        .eq("id", value: userId)
                        .single()
                        .execute()
                        .value
                    return merge(authUser: authUser, profile: profile)
                }
                
                // 检查是否是权限问题（RLS 策略）
                if errorMsg.contains("permission") || 
                   errorMsg.contains("policy") ||
                   errorMsg.contains("row-level security") ||
                   errorString.contains("permission") {
                    throw SupabaseAuthError.databasePermissionDenied
                }
                
                // 检查是否是表结构问题
                if errorMsg.contains("column") || 
                   errorMsg.contains("does not exist") ||
                   errorMsg.contains("relation") {
                    throw SupabaseAuthError.databaseSchemaError
                }
                
                // 其他数据库错误
                throw SupabaseAuthError.databaseError(error.localizedDescription)
            }
        }
    }
    
    /// OAuth 登录后获取或创建用户（支持抓取第三方平台的头像和昵称）
    func fetchOrCreateUserWithOAuth(
        from authUser: Auth.User,
        email: String?,
        fullName: PersonNameComponents?,
        avatarUrl: String? = nil
    ) async throws -> User {
        let userId = authUser.id.uuidString.lowercased()
        do {
            let existing: ProfileRecord = try await client
                .from("profiles")
                .select()
                .eq("id", value: userId)
                .single()
                .execute()
                .value
            
            // 如果已有用户但缺少头像或昵称，尝试更新
            var updatedProfile = existing
            var needsUpdate = false
            
            if avatarUrl != nil && existing.avatarUrl == nil {
                updatedProfile.avatarUrl = avatarUrl
                needsUpdate = true
            }
            
            if let fullName = fullName {
                let name = [fullName.givenName, fullName.familyName]
                    .compactMap { $0 }
                    .joined(separator: " ")
                if !name.isEmpty && existing.nickname == nil {
                    updatedProfile.nickname = name
                    needsUpdate = true
                }
            }
            
            if needsUpdate {
                let payload = ProfileUpdatePayload(
                    nickname: updatedProfile.nickname,
                    avatarUrl: updatedProfile.avatarUrl,
                    birthday: updatedProfile.birthday,
                    gender: updatedProfile.gender,
                    updatedAt: Date()
                )
                let saved: ProfileRecord = try await client
                    .from("profiles")
                    .update(payload)
                    .eq("id", value: userId)
                    .select()
                    .single()
                    .execute()
                    .value
                return merge(authUser: authUser, profile: saved)
            }
            
            return merge(authUser: authUser, profile: existing)
        } catch {
            let nickname = fullName.map { [$0.givenName, $0.familyName].compactMap { $0 }.joined(separator: " ") }
            let newProfile = ProfileRecord(
                id: authUser.id.uuidString,
                nickname: (nickname?.isEmpty == false ? nickname : authUser.email?.split(separator: "@").first.map(String.init)),
                avatarUrl: avatarUrl,
                birthday: nil,
                gender: nil,
                updatedAt: Date()
            )
            do {
                try await client.from("profiles").insert(newProfile).execute()
                return merge(authUser: authUser, profile: newProfile)
            } catch let insertError {
                let errorMsg = insertError.localizedDescription.lowercased()
                let errorString = String(describing: insertError).lowercased()
                // 主键冲突：profile 已存在（Supabase 触发器或已有账号），改为 SELECT 获取
                if errorMsg.contains("duplicate key") || errorMsg.contains("profiles_pkey") || errorString.contains("duplicate key") {
                    let existing: ProfileRecord = try await client
                        .from("profiles")
                        .select()
                        .eq("id", value: userId)
                        .single()
                        .execute()
                        .value
                    return merge(authUser: authUser, profile: existing)
                }
                throw insertError
            }
        }
    }
    
    /// 创建用户 Profile
    private func createUserProfile(
        from authUser: Auth.User,
        linkedEmail: String?,
        nickname: String? = nil,
        avatarUrl: String? = nil
    ) async throws -> User {
        // profiles 表通常只包含用户可编辑资料字段（nickname/avatar_url/birthday/gender/updated_at）
        // 不要把完整 User 结构（email_verified/created_at 等）直接插入 profiles，否则会因列不存在而失败。
        struct ProfileInsertPayload: Encodable {
            let id: String
            let nickname: String?
            let avatarUrl: String?
            let birthday: String?  // 使用字符串存储日期 (yyyy-MM-dd)
            let gender: String?
            let updatedAt: Date?

            enum CodingKeys: String, CodingKey {
                case id
                case nickname
                case avatarUrl = "avatar_url"
                case birthday
                case gender
                case updatedAt = "updated_at"
            }
        }

        let newUser = User(
            id: authUser.id.uuidString,
            email: linkedEmail ?? authUser.email,
            phone: authUser.phone,
            nickname: nickname,
            avatarUrl: avatarUrl,
            emailVerified: authUser.emailConfirmedAt != nil,
            phoneVerified: authUser.phoneConfirmedAt != nil,
            birthday: nil,
            gender: nil,
            createdAt: authUser.createdAt,
            updatedAt: Date()
        )

        let payload = ProfileInsertPayload(
            id: newUser.id,
            nickname: newUser.nickname,
            avatarUrl: newUser.avatarUrl,
            birthday: SupabaseManager.dateToString(newUser.birthday),
            gender: newUser.gender?.rawValue,
            updatedAt: Date()
        )

        // 只插入 profiles（与你的 SUPABASE_PROFILE_SETUP.md 对齐）
        // 如果这里失败，说明 profiles 表结构/权限/RLS 有问题，应当直接报错而不是悄悄写入 users 表。
        try await client
            .from("profiles")
            .insert(payload)
            .execute()
        
        return newUser
    }

    func updateUserProfile(_ user: User) async throws -> User {
        // 只更新 profiles 表允许的字段，避免触发 users 表缺列（例如 gender）导致 schema cache 报错
        struct ProfileUpdatePayload: Encodable {
            let nickname: String?
            let avatarUrl: String?
            let birthday: String?  // 使用字符串存储日期 (yyyy-MM-dd)
            let gender: String?
            let updatedAt: Date?

            enum CodingKeys: String, CodingKey {
                case nickname
                case avatarUrl = "avatar_url"
                case birthday
                case gender
                case updatedAt = "updated_at"
            }
        }

        struct ProfileRecord: Decodable {
            let id: String
            let nickname: String?
            let avatarUrl: String?
            let birthday: String?  // 使用字符串存储日期 (yyyy-MM-dd)
            let gender: String?
            let updatedAt: Date?

            enum CodingKeys: String, CodingKey {
                case id
                case nickname
                case avatarUrl = "avatar_url"
                case birthday
                case gender
                case updatedAt = "updated_at"
            }
        }

        let payload = ProfileUpdatePayload(
            nickname: user.nickname,
            avatarUrl: user.avatarUrl,
            birthday: SupabaseManager.dateToString(user.birthday),
            gender: user.gender?.rawValue,
            updatedAt: Date()
        )

        do {
            let updatedProfile: ProfileRecord = try await client
                .from("profiles")
                .update(payload)
                .eq("id", value: user.id)
                .select()
                .single()
                .execute()
                .value

            var merged = user
            merged.nickname = updatedProfile.nickname
            merged.avatarUrl = updatedProfile.avatarUrl
            merged.birthday = SupabaseManager.stringToDate(updatedProfile.birthday)
            merged.gender = updatedProfile.gender.flatMap { Gender(rawValue: $0) }
            merged.updatedAt = updatedProfile.updatedAt ?? Date()
            return merged
        } catch {
            // 明确提示：不要 silent fallback 到 users（users 可能根本不存在/缺列）
            throw error
        }
    }

    /// 监听认证状态变化
    func onAuthStateChange(_ callback: @escaping (AuthChangeEvent, Session?) -> Void) -> ObservationToken {
        client.onAuthStateChange { event, session in
            callback(event, session)
        }
    }
    
    /// 上传文件到 Supabase Storage
    /// - Note: Supabase SDK 的 `upload(... options:)` 通常要求 `FileOptions` 非 Optional。
    ///         这里统一给一个默认值，避免外部每次解包。
    func uploadFile(bucket: String, path: String, file: Data, options: FileOptions? = nil) async throws -> String {
        let resolvedOptions = options ?? FileOptions()
        _ = try await client.storage
            .from(bucket)
            .upload(path, data: file, options: resolvedOptions)
        let publicURL = try client.storage.from(bucket).getPublicURL(path: path)
        return publicURL.absoluteString
    }
#endif
}

// MARK: - Supabase 认证错误

enum SupabaseAuthError: LocalizedError {
    case sdkNotInstalled
    case emailVerificationRequired
    case userNotFound
    case invalidCredentials
    case networkError
    case userAlreadyExists  // 注册时：邮箱已被注册
    case invalidEmailFormat  // 注册时：邮箱格式错误
    case weakPassword  // 注册时：密码强度不足
    case databaseError(String)  // 数据库错误（保存用户时）
    case databasePermissionDenied  // 数据库权限错误（RLS 策略）
    case databaseSchemaError  // 数据库表结构错误
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .sdkNotInstalled:
            return "未安装 Supabase SDK。请先在 Xcode 添加 Swift Package：supabase-swift"
        case .emailVerificationRequired:
            return "请查收验证邮件并点击链接完成注册"
        case .userNotFound:
            return "用户不存在"
        case .invalidCredentials:
            return "邮箱或密码错误"
        case .networkError:
            return "网络连接失败，请检查网络"
        case .userAlreadyExists:
            return "该邮箱已被注册，请直接登录或使用其他邮箱"
        case .invalidEmailFormat:
            return "邮箱格式不正确，请检查后重试"
        case .weakPassword:
            return "密码强度不足，请使用至少8位包含字母和数字的密码"
        case .databaseError(let message):
            // 提供友好的数据库错误提示
            if message.lowercased().contains("saving new user") {
                return "注册失败：无法保存用户信息。请检查网络连接或稍后重试"
            }
            return "数据库错误：\(message)"
        case .databasePermissionDenied:
            return "注册失败：数据库权限不足。请联系技术支持"
        case .databaseSchemaError:
            return "注册失败：数据库配置错误。请联系技术支持"
        case .unknown(let error):
            return error.localizedDescription
        }
    }
}

// MARK: - ObservationToken

/// 用于管理认证状态监听的 Token
final class ObservationToken {
    private let cancellation: () -> Void

    init(cancellation: @escaping () -> Void) {
        self.cancellation = cancellation
    }

    func cancel() {
        cancellation()
    }

    deinit {
        cancel()
    }
}

#if canImport(Supabase)
// MARK: - SupabaseClient 扩展

extension SupabaseClient {
    /// 便捷方法：监听认证状态变化
    func onAuthStateChange(_ callback: @escaping (AuthChangeEvent, Session?) -> Void) -> ObservationToken {
        let task = Task {
            for await (event, session) in self.auth.authStateChanges {
                callback(event, session)
            }
        }

        return ObservationToken { task.cancel() }
    }
}
#endif

