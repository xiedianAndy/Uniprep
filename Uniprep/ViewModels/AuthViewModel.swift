//
//  AuthViewModel.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//

import Foundation
import Combine
import SwiftUI
import AuthenticationServices
import GoogleSignIn
#if canImport(Supabase)
import Supabase
#endif

/// 认证视图模型（MVVM 架构）
/// 负责管理所有登录方式的业务逻辑
@MainActor
final class AuthViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published var identifier = "" // 邮箱、用户名或手机号
    @Published var password = ""
    @Published var phone = ""
    @Published var code = ""
    @Published var countdown = 0 // 验证码倒计时

    // MARK: - 注册（Email OTP）专用状态

    @Published var registrationEmail = ""
    @Published var registrationName = ""
    @Published var registrationPassword = ""
    @Published var registrationOTP = ""
    @Published var registrationCountdown = 0
    @Published var registrationStep: RegistrationStep = .enterEmail
    @Published var isRegistrationSending = false
    @Published var isRegistrationVerifying = false

    enum RegistrationStep {
        case enterEmail
        case verifyOTP
    }
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showEmailVerificationAlert = false
    
    // MARK: - Dependencies
    
    private let authService = AuthService.shared
    private let supabase = SupabaseManager.shared
    private let appStateManager = AppStateManager.shared

    private var countdownTask: Task<Void, Never>?

    // MARK: - Email OTP 注册（验证码）流程

    /// 发送注册验证码（Email OTP）
    func sendEmailOTPForRegistration() async throws {
        guard isValidEmail(registrationEmail) else {
            errorMessage = "请输入正确的邮箱"
            throw AuthError.sendCodeFailed("请输入正确的邮箱")
        }

        isRegistrationSending = true
        errorMessage = nil
        defer { isRegistrationSending = false }

        #if canImport(Supabase)
        do {
            try await supabase.client.auth.signInWithOTP(email: registrationEmail)
            registrationStep = .verifyOTP
            registrationCountdown = 60
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }

    /// 倒计时 tick（由 View 的 Timer.publish 驱动，避免 Task 循环导致 UI 卡顿）
    func tickRegistrationCountdown() {
        guard registrationStep == .verifyOTP, registrationCountdown > 0 else { return }
        registrationCountdown -= 1
    }

    /// 自动验证：当 OTP 满 6 位时调用
    func verifyRegistrationOTPIfNeeded() async {
        guard registrationStep == .verifyOTP else { return }
        guard registrationOTP.count == 6 else { return }
        guard !isRegistrationVerifying else { return }

        do {
            try await verifyRegistrationOTPAndFinalize()
        } catch {
            // 错误信息已写入 errorMessage，由 View 决定是否震动/清空
        }
    }

    /// 验证 OTP 并在成功后：设置密码 + 写入昵称到 profiles
    func verifyRegistrationOTPAndFinalize() async throws {
        // 先校验必要信息（避免出现“验码成功但密码没设置”的半成品账号）
        let trimmedName = registrationName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "请输入姓名"
            throw AuthError.registerFailed("请输入姓名")
        }
        guard isPasswordValid(registrationPassword) else {
            errorMessage = "请设置至少 8 位且包含字母和数字的密码"
            throw AuthError.registerFailed("密码不符合要求")
        }

        isRegistrationVerifying = true
        errorMessage = nil
        defer { isRegistrationVerifying = false }

        #if canImport(Supabase)
        do {
            // 1) 验证 OTP（注册类型）
            let response: Auth.AuthResponse = try await supabase.client.auth.verifyOTP(
                email: registrationEmail,
                token: registrationOTP,
                type: .signup
            )
            guard let session = response.session else {
                errorMessage = "验证码无效或已过期，请重新获取"
                throw AuthError.registerFailed("验证码无效或已过期")
            }

            // 2) 立即设置密码（未来用邮箱+密码登录）
            // 注：supabase-swift 2.x 通过 update(user:) 更新密码
            _ = try await supabase.client.auth.update(
                user: UserAttributes(password: registrationPassword)
            )

            // 3) 确保 profiles 存在，并写入昵称
            var user = try await supabase.fetchOrCreateUser(from: session.user)
            user.nickname = trimmedName
            let finalUser = try await supabase.updateUserProfile(user)

            // 4) 触发登录态切换
            await handleLoginSuccess(user: finalUser)
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    // MARK: - 账号/密码/邮箱登录（三选一）
    
    /// 使用账号/密码登录（支持邮箱、用户名、手机号）
    /// 会先查询 profiles 表，找到匹配的用户
    func signInWithIdentifier() async throws {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        guard !identifier.isEmpty, !password.isEmpty else {
            errorMessage = "请输入账号和密码"
            throw AuthError.loginFailed("请输入账号和密码")
        }
        
        #if canImport(Supabase)
        // 判断 identifier 是邮箱、手机号还是用户名
        if isValidEmail(identifier) {
            // 邮箱登录：支持主邮箱或任意关联邮箱（Google/Facebook/Apple）+ 主账号密码
            // RPC 未部署或网络异常时安全回退为 identifier，避免崩溃
            let trimmed = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
            let mainEmail: String?
            do {
                mainEmail = try await supabase.resolveLoginEmail(identifier: trimmed)
            } catch {
                mainEmail = nil
            }
            try await signInWithEmail(email: mainEmail ?? trimmed, password: password)
        } else if isValidPhone(identifier) {
            // 手机号登录（通过 Supabase Auth）
            try await signInWithPhone(phone: identifier, password: password)
        } else {
            // 用户名登录：先查询 profiles 表找到对应的邮箱或手机号
            try await signInWithUsername(username: identifier, password: password)
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    /// 邮箱密码登录
    private func signInWithEmail(email: String, password: String) async throws {
        do {
            let user = try await supabase.signInWithEmail(email: email, password: password)
            await handleLoginSuccess(user: user)
        } catch SupabaseAuthError.emailVerificationRequired {
            showEmailVerificationAlert = true
            throw SupabaseAuthError.emailVerificationRequired
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
    }
    
    /// 手机号密码登录
    private func signInWithPhone(phone: String, password: String) async throws {
        #if canImport(Supabase)
        // Supabase 支持手机号密码登录
        do {
            let session = try await supabase.client.auth.signIn(phone: phone, password: password)
            let user = try await supabase.fetchOrCreateUser(from: session.user)
            await handleLoginSuccess(user: user)
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    /// 用户名登录（通过查询 profiles 表）
    private func signInWithUsername(username: String, password: String) async throws {
        #if canImport(Supabase)
        // 查询 profiles 表，找到匹配的用户名
        do {
            let profiles: [User] = try await supabase.client
                .from("profiles")
                .select()
                .eq("nickname", value: username)
                .execute()
                .value
            
            guard let profile = profiles.first else {
                errorMessage = "用户名不存在"
                throw AuthError.loginFailed("用户名不存在")
            }
            
            // 使用找到的邮箱或手机号登录
            if let email = profile.email {
                try await signInWithEmail(email: email, password: password)
            } else if let phone = profile.phone {
                try await signInWithPhone(phone: phone, password: password)
            } else {
                errorMessage = "该账号未绑定邮箱或手机号"
                throw AuthError.loginFailed("该账号未绑定邮箱或手机号")
            }
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    // MARK: - OAuth 登录
    
    /// Apple 登录（使用 Supabase OAuth）
    func signInWithApple() async throws {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        #if canImport(Supabase)
        // 使用 Supabase OAuth 流程
        do {
            _ = try await supabase.client.auth.signInWithOAuth(
                provider: .apple
            )
            // OAuth 登录会通过 deep link 回调处理
            // 实际的用户创建和关联逻辑在 AppStateManager 的 OAuth 回调中处理
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    /// Google 登录（使用原生 Google Sign-In SDK）
    func signInWithGoogle() async throws {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        #if canImport(Supabase)
        do {
            // 1. 获取当前窗口的 rootViewController
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootViewController = windowScene.windows.first?.rootViewController else {
                throw AuthError.loginFailed("无法获取当前视图")
            }
            
            // 2. 配置 Google Sign-In Client ID
            let clientID = "753126607938-hqq869ph56ja0e0cpnstea79et5aop25.apps.googleusercontent.com"
            let config = GIDConfiguration(clientID: clientID)
            GIDSignIn.sharedInstance.configuration = config
            
            // 3. 执行原生 Google 登录
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            
            // 4. 获取 ID Token
            guard let idToken = result.user.idToken?.tokenString else {
                throw AuthError.loginFailed("无法获取 Google ID Token")
            }
            
            // 5. 使用 ID Token 登录 Supabase
            let session = try await supabase.client.auth.signInWithIdToken(
                credentials: .init(provider: .google, idToken: idToken)
            )
            
            print("✅ Google 原生登录成功: \(session.user.email ?? "无邮箱")")
            
            // 6. 获取或创建用户资料
            var nameComponents: PersonNameComponents?
            if let name = result.user.profile?.name {
                nameComponents = PersonNameComponents()
                nameComponents?.givenName = name
            }
            
            let user = try await supabase.fetchOrCreateUserWithOAuth(
                from: session.user,
                email: result.user.profile?.email,
                fullName: nameComponents,
                avatarUrl: result.user.profile?.imageURL(withDimension: 200)?.absoluteString
            )
            
            // 7. 更新认证状态并通知 AppStateManager 切换界面
            await MainActor.run {
                authService.currentUser = user
                authService.isAuthenticated = true
                AppStateManager.shared.setAuthenticated(user: user)
            }
            
        } catch let error as GIDSignInError where error.code == .canceled {
            // 用户取消登录，不显示错误
            print("ℹ️ 用户取消了 Google 登录")
        } catch {
            print("❌ Google 登录失败: \(error.localizedDescription)")
            errorMessage = "Google 登录失败: \(error.localizedDescription)"
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    /// Facebook 登录（使用 Supabase OAuth）
    func signInWithFacebook() async throws {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        #if canImport(Supabase)
        do {
            // 指定回调为 App 的 URL Scheme，登录完成后会回到 App 并由 onOpenURL 处理
            let redirectTo = URL(string: "uniprep://auth/callback")!
            _ = try await supabase.client.auth.signInWithOAuth(provider: .facebook, redirectTo: redirectTo)
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    // MARK: - 手机验证码登录（SMS OTP）
    
    /// 发送手机验证码
    func sendSMSCode() async throws {
        guard isValidPhone(phone) else {
            errorMessage = "请输入正确的手机号"
            throw AuthError.sendCodeFailed("请输入正确的手机号")
        }
        
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        #if canImport(Supabase)
        do {
            try await supabase.client.auth.signInWithOTP(
                phone: phone
            )
            startCountdown()
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    /// 验证手机验证码
    func verifySMSCode() async throws {
        guard !code.isEmpty else {
            errorMessage = "请输入验证码"
            throw AuthError.loginFailed("请输入验证码")
        }
        
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        #if canImport(Supabase)
        do {
            let session = try await supabase.client.auth.verifyOTP(
                phone: phone,
                token: code,
                type: .sms
            )
            let user = try await supabase.fetchOrCreateUser(from: session.user)
            await handleLoginSuccess(user: user)
        } catch {
            errorMessage = getFriendlyErrorMessage(error)
            throw error
        }
        #else
        throw AuthError.notImplemented
        #endif
    }
    
    // MARK: - 辅助方法
    
    /// 处理登录成功
    private func handleLoginSuccess(user: User) async {
        // 更新 AuthService 状态
        authService.currentUser = user
        authService.isAuthenticated = true
        
        // 更新 AppStateManager，触发根视图切换
        appStateManager.setAuthenticated(user: user)
        
        // 清除错误信息
        errorMessage = nil
        
        #if canImport(Supabase)
        // 登录成功后同步 linked_emails，之后即可用「关联邮箱 + 主账号密码」登录
        syncLinkedEmailsAfterLogin()
        #endif
    }
    
    /// 从当前 Auth 用户身份同步 linked_emails 到 profiles（不阻塞 UI）
    /// 与 AccountLinkView 一致：从 identityData 提取邮箱（兼容 [String: Any] 与 Codable/AnyJSON）
    private func syncLinkedEmailsAfterLogin() {
        Task {
            do {
                guard let authUser = try await supabase.getCurrentUser() else { return }
                var emails: [String] = []
                if let main = authUser.email { emails.append(main) }
                for identity in authUser.identities ?? [] {
                    guard let email = emailFromIdentity(identity, fallbackUserEmail: authUser.email),
                          !emails.contains(where: { $0.lowercased() == email.lowercased() }) else { continue }
                    emails.append(email)
                }
                // 统一转小写再写入，便于 resolve_login_email 大小写不敏感匹配
                let normalized = emails.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                try? await supabase.updateLinkedEmails(normalized)
            } catch { }
        }
    }
    
    /// 从 identity 提取邮箱（与 AccountLinkView 逻辑一致，兼容无 email 属性及 AnyJSON 的 SDK）
    private func emailFromIdentity(_ identity: Auth.UserIdentity, fallbackUserEmail: String?) -> String? {
        #if canImport(Supabase)
        // 1. [String: Any] 或 [String: String]（部分 SDK 为纯字符串字典）
        if let data = identity.identityData as? [String: Any],
           let email = data["email"] as? String {
            return email
        }
        if let data = identity.identityData as? [String: String],
           let email = data["email"] {
            return email
        }
        // 2. Codable 编码后解码
        if let data = identity.identityData,
           let encoded = try? JSONEncoder().encode(data) {
            struct Payload: Decodable { let email: String? }
            if let payload = try? JSONDecoder().decode(Payload.self, from: encoded),
               let email = payload.email {
                return email
            }
        }
        let providerKey = String(describing: identity.provider)
        if (providerKey == "email" || providerKey == "phone"), let email = fallbackUserEmail {
            return email
        }
        #endif
        return nil
    }
    
    /// 验证邮箱格式
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    /// 验证手机号格式（简单验证，可根据需要调整）
    private func isValidPhone(_ phone: String) -> Bool {
        // 简单验证：11位数字（中国手机号）
        let phoneRegex = "^1[3-9]\\d{9}$"
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", phoneRegex)
        return phonePredicate.evaluate(with: phone)
    }

    /// 注册密码规则：至少 8 位，包含字母和数字
    private func isPasswordValid(_ password: String) -> Bool {
        guard password.count >= 8 else { return false }
        guard password.contains(where: { $0.isLetter }) else { return false }
        guard password.contains(where: { $0.isNumber }) else { return false }
        return true
    }
    
    /// 获取友好的错误提示
    func getFriendlyErrorMessage(_ error: Error) -> String {
        if let authError = error as? AuthError {
            return authError.localizedDescription
        }
        if let supabaseError = error as? SupabaseAuthError {
            return supabaseError.localizedDescription
        }
        
        let errorMsg = error.localizedDescription.lowercased()
        if errorMsg.contains("invalid login credentials") || errorMsg.contains("user not found") {
            return "账号或密码错误"
        }
        if errorMsg.contains("network") || errorMsg.contains("connection") {
            return "网络连接失败，请检查网络"
        }
        if errorMsg.contains("email") && errorMsg.contains("verification") {
            return "请查收验证邮件并点击链接完成注册"
        }
        
        return error.localizedDescription
    }
    
    /// 开始倒计时
    private func startCountdown() {
        countdown = 60
        countdownTask?.cancel()
        countdownTask = Task { [weak self] in
            guard let self = self else { return }
            while !Task.isCancelled && self.countdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                self.countdown -= 1
            }
        }
    }
    
}
