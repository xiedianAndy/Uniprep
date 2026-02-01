//
//  AuthService.swift
//  Uniprep
//
//  Created by Auto on 2026/1/13.
//

import Foundation
import Combine
import AuthenticationServices
//import UIKit
#if canImport(Supabase)
import Supabase
#endif

/// 认证服务
/// 处理所有登录方式：Apple、Google、Facebook、微信、QQ、邮箱、手机号
@MainActor
final class AuthService: NSObject, ObservableObject {
    static let shared = AuthService()
    
    override private init() {
        super.init()
        // 设置 Supabase 认证状态监听（如果已安装 Supabase SDK）
        setupAuthStateListener()
        // 检查是否已登录
        checkAuthenticationStatus()
    }
    
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showEmailVerificationAlert = false
    
    private let apiClient = APIClient.shared
    private let supabase = SupabaseManager.shared
    private var authStateToken: ObservationToken?
    
    // MARK: - Supabase 认证状态监听
    
    private func setupAuthStateListener() {
#if canImport(Supabase)
        authStateToken = supabase.onAuthStateChange { [weak self] event, session in
            Task { @MainActor in
                guard let self = self else { return }
                
                switch event {
                case .signedIn:
                    if let session = session {
                        await self.handleSignedIn(session: session)
                    }
                case .signedOut:
                    self.handleSignedOut()
                case .tokenRefreshed:
                    print("Token 已刷新")
                case .userUpdated:
                    await self.loadCurrentUserFromSupabase()
                default:
                    break
                }
            }
        }
#else
        authStateToken = nil
#endif
    }
    
#if canImport(Supabase)
    private func handleSignedIn(session: Session) async {
        do {
            // 从 Supabase Auth 用户获取应用用户
            let user = try await supabase.fetchOrCreateUser(from: session.user)
            self.currentUser = user
            self.isAuthenticated = true
            self.errorMessage = nil
        } catch {
            self.errorMessage = "获取用户信息失败: \(error.localizedDescription)"
        }
    }
#endif
    
    private func handleSignedOut() {
        self.currentUser = nil
        self.isAuthenticated = false
        self.errorMessage = nil
    }
    
    // MARK: - 认证状态检查
    
    /// 检查认证状态
    private func checkAuthenticationStatus() {
        Task {
            do {
                #if canImport(Supabase)
                // 首先检查 Supabase 会话
                if let session = try await supabase.getCurrentSession() {
                    await handleSignedIn(session: session)
                    return
                }
                #endif
                
                // 如果没有 Supabase 会话，检查旧的 API Token
                if apiClient.hasAuthToken() {
                    await loadCurrentUser()
                }
            } catch {
                // 会话无效，清除状态
                await logout()
            }
        }
    }
    
    /// 加载当前用户信息（从 Supabase）
    func loadCurrentUserFromSupabase() async {
#if canImport(Supabase)
        isLoading = true
        defer { isLoading = false }
        
        do {
            guard let authUser = try await supabase.getCurrentUser() else {
                await logout()
                return
            }
            
            let user = try await supabase.fetchOrCreateUser(from: authUser)
            self.currentUser = user
            self.isAuthenticated = true
        } catch {
            await logout()
        }
#else
        // Supabase SDK 未安装时不执行
        return
#endif
    }
    
    /// 加载当前用户信息（从 API）
    func loadCurrentUser() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response: GenericResponse<User> = try await apiClient.get(
                APIEndpoints.userProfile(),
                responseType: GenericResponse<User>.self
            )
            
            if let user = response.data {
                self.currentUser = user
                self.isAuthenticated = true
            } else {
                // 如果没有用户信息，清除 Token
                await logout()
            }
        } catch {
            // 加载失败，清除认证状态
            await logout()
        }
    }
    
    // MARK: - Supabase 邮箱登录
    
    /// 使用 Supabase 邮箱密码登录
    func signInWithEmailSupabase(email: String, password: String) async throws {
        print("🔵 开始邮箱登录: \(email)")
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
            print("🔵 邮箱登录结束，isLoading = false")
        }
        
        do {
            let user = try await supabase.signInWithEmail(email: email, password: password)
            print("✅ 登录成功，用户: \(user.displayName)")
            
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
                self.errorMessage = nil
                print("✅ 状态已更新: isAuthenticated = \(self.isAuthenticated)")
            }
        } catch SupabaseAuthError.emailVerificationRequired {
            print("⚠️ 需要邮箱验证")
            // 新用户需要邮箱验证
            await MainActor.run {
                self.showEmailVerificationAlert = true
            }
            throw SupabaseAuthError.emailVerificationRequired
        } catch {
            print("❌ 登录失败: \(error.localizedDescription)")
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
            throw error
        }
    }
    
    // MARK: - Supabase 邮箱 OTP 注册
    
    /// 发送邮箱 OTP 验证码（用于注册）
    func sendRegistrationOTP(email: String) async throws {
        print("📧 发送注册验证码到: \(email)")
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            try await supabase.sendEmailOTP(email: email)
            print("✅ 验证码已发送")
        } catch {
            print("❌ 发送验证码失败: \(error.localizedDescription)")
            let registerError = convertToRegisterError(error)
            await MainActor.run {
                self.errorMessage = registerError.localizedDescription
            }
            throw registerError
        }
    }
    
    /// 验证邮箱 OTP 并完成注册
    func verifyRegistrationOTP(email: String, token: String, nickname: String? = nil) async throws {
        print("🔐 验证注册验证码: \(email)")
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            // 验证 OTP（使用 signup 类型）
            let user = try await supabase.verifyOTP(email: email, token: token, type: .signup)
            print("✅ 注册成功，用户: \(user.displayName)")
            
            // 如果提供了昵称，更新用户资料
            if let nickname = nickname, !nickname.isEmpty {
                var updatedUser = user
                updatedUser.nickname = nickname
                // 更新 profiles 表
                do {
                    let finalUser = try await supabase.updateUserProfile(updatedUser)
                    await MainActor.run {
                        self.currentUser = finalUser
                        self.isAuthenticated = true
                        self.errorMessage = nil
                    }
                } catch {
                    // 昵称更新失败不影响注册成功
                    print("⚠️ 昵称更新失败: \(error.localizedDescription)")
                    await MainActor.run {
                        self.currentUser = user
                        self.isAuthenticated = true
                        self.errorMessage = nil
                    }
                }
            } else {
                await MainActor.run {
                    self.currentUser = user
                    self.isAuthenticated = true
                    self.errorMessage = nil
                }
            }
        } catch {
            print("❌ 验证码验证失败: \(error.localizedDescription)")
            let registerError = convertToRegisterError(error)
            await MainActor.run {
                self.errorMessage = registerError.localizedDescription
            }
            throw registerError
        }
    }
    
    // MARK: - Supabase 邮箱密码注册（保留，用于兼容）
    
    /// 使用 Supabase 邮箱密码注册
    /// 注册成功后，如果开启邮箱验证，会抛出 emailVerificationRequired 错误
    func signUpWithEmailSupabase(email: String, password: String, nickname: String? = nil) async throws {
        print("🟢 开始邮箱注册: \(email)")
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
            print("🟢 邮箱注册结束，isLoading = false")
        }
        
        do {
            let user = try await supabase.signUpWithEmail(email: email, password: password)
            print("✅ 注册成功，用户: \(user.displayName)")
            
            // 如果提供了昵称，更新用户资料
            if let nickname = nickname, !nickname.isEmpty {
                var updatedUser = user
                updatedUser.nickname = nickname
                // 更新 profiles 表
                do {
                    let finalUser = try await supabase.updateUserProfile(updatedUser)
                    await MainActor.run {
                        self.currentUser = finalUser
                        self.isAuthenticated = true
                        self.errorMessage = nil
                    }
                } catch {
                    // 昵称更新失败不影响注册成功（用户已创建，只是昵称未更新）
                    print("⚠️ 昵称更新失败: \(error.localizedDescription)")
                    // 仍然使用原始用户信息完成注册流程
                    await MainActor.run {
                        self.currentUser = user
                        self.isAuthenticated = true
                        self.errorMessage = nil
                    }
                }
            } else {
                await MainActor.run {
                    self.currentUser = user
                    self.isAuthenticated = true
                    self.errorMessage = nil
                }
            }
        } catch SupabaseAuthError.emailVerificationRequired {
            print("⚠️ 需要邮箱验证")
            // 注册成功但需要邮箱验证
            await MainActor.run {
                self.showEmailVerificationAlert = true
            }
            throw SupabaseAuthError.emailVerificationRequired
        } catch {
            print("❌ 注册失败: \(error.localizedDescription)")
            // 将错误转换为注册语义的错误提示
            let registerError = convertToRegisterError(error)
            await MainActor.run {
                self.errorMessage = registerError.localizedDescription
            }
            throw registerError
        }
    }
    
    /// 将通用错误转换为注册语义的错误
    private func convertToRegisterError(_ error: Error) -> Error {
        // 如果已经是 SupabaseAuthError，直接返回
        if let supabaseError = error as? SupabaseAuthError {
            return supabaseError
        }
        
        let errorMsg = error.localizedDescription.lowercased()
        let errorString = String(describing: error).lowercased()
        
        // 检查是否是数据库错误
        if errorMsg.contains("database error") || 
           errorMsg.contains("saving new user") ||
           errorMsg.contains("insert") && errorMsg.contains("profiles") {
            return SupabaseAuthError.databaseError(error.localizedDescription)
        }
        
        // 检查是否是权限错误
        if errorMsg.contains("permission") || 
           errorMsg.contains("policy") ||
           errorMsg.contains("row-level security") {
            return SupabaseAuthError.databasePermissionDenied
        }
        
        // 检查是否是邮箱已存在的错误（Supabase 可能返回多种格式的错误）
        if errorMsg.contains("user already registered") || 
           errorMsg.contains("email already exists") ||
           errorMsg.contains("already registered") ||
           errorMsg.contains("user already exists") ||
           errorString.contains("already") {
            return SupabaseAuthError.userAlreadyExists
        }
        
        // 检查是否是邮箱格式错误
        if errorMsg.contains("invalid email") || 
           errorMsg.contains("email format") ||
           errorMsg.contains("malformed") {
            return SupabaseAuthError.invalidEmailFormat
        }
        
        // 检查是否是密码强度错误
        if errorMsg.contains("password") && 
           (errorMsg.contains("weak") || 
            errorMsg.contains("too short") ||
            errorMsg.contains("minimum length")) {
            return SupabaseAuthError.weakPassword
        }
        
        // 网络错误
        if errorMsg.contains("network") || 
           errorMsg.contains("connection") ||
           errorMsg.contains("timeout") {
            return SupabaseAuthError.networkError
        }
        
        // 其他错误包装为 unknown
        return SupabaseAuthError.unknown(error)
    }
    
    /// 验证 OTP 码
    func verifyOTP(email: String, token: String) async throws {
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        do {
            let user = try await supabase.verifyOTP(email: email, token: token)
            self.currentUser = user
            self.isAuthenticated = true
            self.errorMessage = nil
        } catch {
            self.errorMessage = "验证码错误: \(error.localizedDescription)"
            throw error
        }
    }
    
    // MARK: - Apple Sign In
    
    /// Apple ID 登录
    func signInWithApple() async throws {
        isLoading = true
        defer { isLoading = false }
        
        // 创建 Apple ID 授权请求
        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        
        // 创建授权控制器
        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        
        // 执行授权
        authorizationController.performRequests()
        
        // 注意：实际的登录逻辑在 ASAuthorizationControllerDelegate 中处理
    }
    
    // MARK: - Google Sign In
    
    /// Google 登录
    func signInWithGoogle() async throws {
        // TODO: 集成 Google Sign In SDK
        // 需要添加 GoogleSignIn 依赖
        // 这里先通过 WebView 方式实现
        
        isLoading = true
        defer { isLoading = false }
        
        // 使用 SFSafariViewController 打开 OAuth 页面（实际实现需要在 View 层处理）
        // let oauthURL = "\(AppConstants.apiBaseURL)/api/auth/signin/google"
        throw AuthError.notImplemented
    }
    
    // MARK: - Facebook Sign In
    
    /// Facebook 登录
    func signInWithFacebook() async throws {
        // TODO: 集成 Facebook SDK
        isLoading = true
        defer { isLoading = false }
        
        throw AuthError.notImplemented
    }
    
    // MARK: - 微信登录
    
    /// 微信登录
    func signInWithWeChat() async throws {
        // TODO: 集成微信 SDK
        isLoading = true
        defer { isLoading = false }
        
        throw AuthError.notImplemented
    }
    
    // MARK: - QQ 登录
    
    /// QQ 登录
    func signInWithQQ() async throws {
        // TODO: 集成 QQ SDK
        isLoading = true
        defer { isLoading = false }
        
        throw AuthError.notImplemented
    }
    
    // MARK: - 邮箱/手机号密码登录
    
    /// 邮箱或手机号密码登录
    func signInWithPassword(identifier: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let credentials = LoginCredentials(identifier: identifier, password: password)
            let response: GenericResponse<AuthResponse> = try await apiClient.post(
                "/api/auth/signin",
                body: credentials,
                responseType: GenericResponse<AuthResponse>.self
            )
            
            guard let authData = response.data else {
                throw AuthError.loginFailed(response.message ?? "登录失败")
            }
            
            if authData.success, let user = authData.user, let token = authData.token {
                // 保存 Token
                apiClient.setAuthToken(token)
                
                // 更新状态
                self.currentUser = user
                self.isAuthenticated = true
                self.errorMessage = nil
            } else {
                throw AuthError.loginFailed(authData.message ?? response.message ?? "登录失败")
            }
        } catch let error as APIError {
            self.errorMessage = error.localizedDescription
            throw AuthError.apiError(error)
        } catch {
            self.errorMessage = error.localizedDescription
            throw AuthError.unknown(error)
        }
    }
    
    // MARK: - 验证码登录
    
    /// 发送验证码
    func sendVerificationCode(contact: String, type: VerificationCodeRequest.CodeType) async throws {
        do {
            let request = VerificationCodeRequest(contact: contact, type: type)
            let response: GenericResponse<EmptyResponse> = try await apiClient.post(
                APIEndpoints.authSendCode,
                body: request,
                responseType: GenericResponse<EmptyResponse>.self
            )
            
            if !response.success {
                throw AuthError.sendCodeFailed(response.message ?? "发送验证码失败")
            }
        } catch let error as APIError {
            throw AuthError.apiError(error)
        } catch let error as AuthError {
            throw error
        } catch {
            throw AuthError.unknown(error)
        }
    }
    
    /// 验证码登录
    func signInWithCode(phone: String, code: String) async throws {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let request = CodeLoginRequest(phone: phone, code: code)
            let response: GenericResponse<AuthResponse> = try await apiClient.post(
                "/api/auth/signin/code",
                body: request,
                responseType: GenericResponse<AuthResponse>.self
            )
            
            guard let authData = response.data else {
                throw AuthError.loginFailed(response.message ?? "登录失败")
            }
            
            if authData.success, let user = authData.user, let token = authData.token {
                // 保存 Token
                apiClient.setAuthToken(token)
                
                // 更新状态
                self.currentUser = user
                self.isAuthenticated = true
                self.errorMessage = nil
            } else {
                throw AuthError.loginFailed(authData.message ?? response.message ?? "登录失败")
            }
        } catch let error as APIError {
            self.errorMessage = error.localizedDescription
            throw AuthError.apiError(error)
        } catch {
            self.errorMessage = error.localizedDescription
            throw AuthError.unknown(error)
        }
    }
    
    // MARK: - 注册
    
    /// 用户注册
    func register(_ data: RegisterData) async throws {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let response: GenericResponse<AuthResponse> = try await apiClient.post(
                APIEndpoints.authRegister,
                body: data,
                responseType: GenericResponse<AuthResponse>.self
            )
            
            guard let authData = response.data else {
                throw AuthError.registerFailed(response.message ?? "注册失败")
            }
            
            if authData.success, let user = authData.user, let token = authData.token {
                // 保存 Token
                apiClient.setAuthToken(token)
                
                // 更新状态
                self.currentUser = user
                self.isAuthenticated = true
                self.errorMessage = nil
            } else {
                throw AuthError.registerFailed(authData.message ?? response.message ?? "注册失败")
            }
        } catch let error as APIError {
            self.errorMessage = error.localizedDescription
            throw AuthError.apiError(error)
        } catch {
            self.errorMessage = error.localizedDescription
            throw AuthError.unknown(error)
        }
    }
    
    // MARK: - 登出
    
    /// 登出
    func logout() async {
        print("🔴 开始执行登出...")
        
        #if canImport(Supabase)
        // Supabase 登出
        do {
            try await supabase.signOut()
            print("✅ Supabase 登出成功")
        } catch {
            print("⚠️ Supabase 登出失败: \(error.localizedDescription)")
        }
        #endif
        
        // 清除 API Token
        apiClient.clearAuthToken()
        print("✅ API Token 已清除")
        
        // 在主线程上更新状态
        await MainActor.run {
            // 清除用户信息
            self.currentUser = nil
            self.isAuthenticated = false
            self.errorMessage = nil
            print("✅ 认证状态已清除，isAuthenticated = \(self.isAuthenticated)")
        }
        
        // 清除本地数据
        UserDefaults.standard.removeObject(forKey: AppConstants.StorageKeys.currentUser)
        print("✅ 本地数据已清除")
        print("🔴 登出完成")
    }
}

// MARK: - Apple Sign In Delegate

extension AuthService: ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let identityToken = appleIDCredential.identityToken,
              let identityTokenString = String(data: identityToken, encoding: .utf8) else {
            Task { @MainActor in
                self.errorMessage = "Apple 登录失败"
            }
            return
        }
        
        // 发送到后端验证
        Task {
            await handleAppleSignIn(
                identityToken: identityTokenString,
                userID: appleIDCredential.user,
                email: appleIDCredential.email,
                fullName: appleIDCredential.fullName
            )
        }
    }
    
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        Task { @MainActor in
            self.isLoading = false
            self.errorMessage = "Apple 登录失败: \(error.localizedDescription)"
        }
    }
    
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        
        // 优先返回 keyWindow
        if let keyWindow = scenes
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow }) {
            return keyWindow
        }

        // 其次返回第一个可用的 window
        if let window = scenes.flatMap({ $0.windows }).first {
            return window
        }

        // fallback: 使用 windowScene 创建新窗口（iOS 26+ 要求）
        if let windowScene = scenes.first {
            return UIWindow(windowScene: windowScene)
        }
        
        // 兜底：理论上不会发生，App 启动时一定有 scene
        fatalError("No window scene available for Apple Sign In presentation")
    }
    
    /// 处理 Apple Sign In 结果
    private func handleAppleSignIn(
        identityToken: String,
        userID: String,
        email: String?,
        fullName: PersonNameComponents?
    ) async {
        // 发送 identityToken 到后端验证
        // 后端需要验证 JWT Token 并创建/登录用户
        
        do {
            // 构建请求体 - 使用 Dictionary 而非自定义类型，避免 PersonNameComponents 的 Codable 问题
            var requestBody: [String: String] = [
                "identity_token": identityToken,
                "user_id": userID
            ]
            
            if let email = email {
                requestBody["email"] = email
            }
            
            if let fullName = fullName {
                let name = [fullName.givenName, fullName.familyName]
                    .compactMap { $0 }
                    .joined(separator: " ")
                if !name.isEmpty {
                    requestBody["full_name"] = name
                }
            }
            
            // 调用后端的 Apple Sign In 验证接口
            let response: GenericResponse<AuthResponse> = try await apiClient.post(
                "/api/auth/signin/apple",
                body: requestBody,
                responseType: GenericResponse<AuthResponse>.self
            )
            
            if let authData = response.data, authData.success,
               let user = authData.user, let token = authData.token {
                apiClient.setAuthToken(token)
                self.currentUser = user
                self.isAuthenticated = true
                self.isLoading = false
                self.errorMessage = nil
            } else {
                throw AuthError.loginFailed(response.message ?? "Apple 登录失败")
            }
        } catch {
            self.isLoading = false
            self.errorMessage = "Apple 登录失败: \(error.localizedDescription)"
        }
    }
}


// MARK: - 认证错误类型

enum AuthError: LocalizedError {
    case notImplemented
    case loginFailed(String)
    case registerFailed(String)
    case sendCodeFailed(String)
    case apiError(APIError)
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .notImplemented:
            return "此登录方式暂未实现"
        case .loginFailed(let message):
            return "登录失败: \(message)"
        case .registerFailed(let message):
            return "注册失败: \(message)"
        case .sendCodeFailed(let message):
            return "发送验证码失败: \(message)"
        case .apiError(let error):
            return error.localizedDescription
        case .unknown(let error):
            return error.localizedDescription
        }
    }
}
