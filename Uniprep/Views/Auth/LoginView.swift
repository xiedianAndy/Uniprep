//
//  LoginView.swift
//  Uniprep
//
//  Created by Auto on 2026/1/13.
//

import SwiftUI
import AuthenticationServices

/// 登录视图 - 全功能版本（支持 5 种登录方式）
struct LoginView: View {
    @EnvironmentObject var appStateManager: AppStateManager
    @StateObject private var viewModel = AuthViewModel()
    
    @State private var loginMethod: LoginMethod = .password
    @State private var agreedToTerms = false
    @State private var showAgreementAlert = false
    /// 弹窗里点「同意并登录」后，在弹窗关闭后再执行（避免在弹窗上下文中执行闭包导致崩溃）
    @State private var pendingLoginKind: PendingLoginKind?
    @State private var performLoginAfterAlertDismissed = false
    
    enum LoginMethod {
        case password  // 账号/密码/邮箱登录
        case sms       // 手机验证码登录
    }
    
    enum PendingLoginKind {
        case identifierPassword
        case smsSendCode
        case smsVerify
        case oauthApple
        case oauthGoogle
        case oauthFacebook
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Logo 和标题
                headerSection
                
                // 登录卡片
                VStack(spacing: 24) {
                    // 登录方式切换
                    Picker("登录方式", selection: $loginMethod) {
                        Text("账号密码").tag(LoginMethod.password)
                        Text("验证码").tag(LoginMethod.sms)
                    }
                    .pickerStyle(.segmented)
                    
                    // 账号/密码登录表单
                    if loginMethod == .password {
                        passwordLoginForm
                    }
                    
                    // 手机验证码登录表单
                    if loginMethod == .sms {
                        smsLoginForm
                    }
                    
                    // 用户协议（移到其他登录方式上方）
                    userAgreementView
                    
                    // 分割线：其他登录方式
                    if loginMethod == .password {
                        dividerWithText("其他登录方式")
                        
                        // OAuth 登录按钮组
                        oauthButtonsView
                    }
                    
                    // 注册链接
                    NavigationLink(destination: RegisterView()) {
                        HStack {
                            Text("还没有账号？")
                                .foregroundColor(.secondary)
                            Text("立即注册")
                                .foregroundColor(.blue)
                                .fontWeight(.medium)
                        }
                        .font(.subheadline)
                    }
                }
                .padding(24)
                .background(Color(.systemBackground))
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .background(
            LinearGradient(
                colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .alert("错误", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("确定", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "未知错误")
        }
        .alert("验证邮件已发送", isPresented: $viewModel.showEmailVerificationAlert) {
            Button("确定", role: .cancel) {}
        } message: {
            Text("请查收验证邮件并点击链接完成注册，然后返回登录。")
        }
        .alert("需要同意隐私协议", isPresented: $showAgreementAlert) {
            Button("取消", role: .cancel) {
                pendingLoginKind = nil
            }
            Button("同意并登录") {
                agreedToTerms = true
                // 不在此处执行闭包，改为弹窗关闭后再执行，避免崩溃
                performLoginAfterAlertDismissed = true
            }
        } message: {
            Text("登录前需要阅读并同意《用户协议》和《隐私政策》")
        }
        .onChange(of: showAgreementAlert) { _, isShowing in
            if !isShowing && performLoginAfterAlertDismissed, let kind = pendingLoginKind {
                performLoginAfterAlertDismissed = false
                pendingLoginKind = nil
                runPendingLogin(kind: kind)
            }
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 64))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Text("欢迎来到 Uniprep")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.primary)
            
            Text("智能备考规划，助你高效学习")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 60)
        .padding(.bottom, 40)
    }
    
    // MARK: - Password Login Form
    
    private var passwordLoginForm: some View {
        VStack(spacing: 16) {
            // 账号输入（支持邮箱、用户名、手机号）
            VStack(alignment: .leading, spacing: 4) {
                Text("账号")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("请输入邮箱、用户名或手机号", text: $viewModel.identifier)
                    .keyboardType(.default)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .textFieldStyle(.roundedBorder)
            }
            
            // 密码输入
            VStack(alignment: .leading, spacing: 4) {
                Text("密码")
                    .font(.caption)
                    .foregroundColor(.secondary)
                SecureField("请输入密码（至少6位）", text: $viewModel.password)
                    .textContentType(.password)
                    .textFieldStyle(.roundedBorder)
            }
            
            // 登录按钮
            Button(action: {
                checkAgreementAndLogin(kind: .identifierPassword) {
                    try await viewModel.signInWithIdentifier()
                    await MainActor.run {
                        if viewModel.errorMessage?.contains("密码") == true ||
                            viewModel.errorMessage?.contains("账号或密码") == true {
                            viewModel.password = ""
                        }
                    }
                }
            }) {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text(viewModel.isLoading ? "登录中..." : "登录")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isLoading || viewModel.identifier.isEmpty || viewModel.password.count < 6)
            
        }
    }
    
    // MARK: - SMS Login Form
    
    private var smsLoginForm: some View {
        VStack(spacing: 16) {
            Text("使用手机号验证码登录")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 手机号输入
            TextField("请输入手机号", text: $viewModel.phone)
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
                .textFieldStyle(.roundedBorder)
            
            // 验证码输入
            HStack(spacing: 12) {
                TextField("请输入验证码", text: $viewModel.code)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                
                Button(action: {
                    checkAgreementAndLogin(kind: .smsSendCode) {
                        try await viewModel.sendSMSCode()
                    }
                }) {
                    Text(viewModel.countdown > 0 ? "\(viewModel.countdown)秒" : "发送验证码")
                        .font(.subheadline)
                        .frame(width: 100)
                }
                .disabled(viewModel.countdown > 0 || viewModel.phone.isEmpty || viewModel.isLoading)
                .buttonStyle(.bordered)
            }
            
            // 登录按钮
            Button(action: {
                checkAgreementAndLogin(kind: .smsVerify) {
                    try await viewModel.verifySMSCode()
                }
            }) {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text(viewModel.isLoading ? "登录中..." : "登录")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isLoading || viewModel.phone.isEmpty || viewModel.code.isEmpty)
        }
    }
    
    // MARK: - OAuth Buttons
    
    private var oauthButtonsView: some View {
        VStack(spacing: 12) {
            // Apple 登录
            Button(action: {
                checkAgreementAndLogin(kind: .oauthApple) {
                    try await viewModel.signInWithApple()
                }
            }) {
                HStack {
                    Image(systemName: "apple.logo")
                    Text("Sign in with Apple")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.black)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(viewModel.isLoading)
            
            // Google 登录
            Button(action: {
                checkAgreementAndLogin(kind: .oauthGoogle) {
                    try await viewModel.signInWithGoogle()
                }
            }) {
                HStack {
                    Image(systemName: "globe")
                    Text("使用 Google 登录")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color(.systemBackground))
                .foregroundColor(.primary)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
            }
            .disabled(viewModel.isLoading)
            
            // Facebook 登录
            Button(action: {
                checkAgreementAndLogin(kind: .oauthFacebook) {
                    try await viewModel.signInWithFacebook()
                }
            }) {
                HStack {
                    Text("f")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                    Text("使用 Facebook 登录")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color(red: 0.26, green: 0.40, blue: 0.70))
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(viewModel.isLoading)
        }
    }
    
    // MARK: - User Agreement
    
    private var userAgreementView: some View {
        HStack(alignment: .top, spacing: 8) {
            Button(action: {
                agreedToTerms.toggle()
            }) {
                Image(systemName: agreedToTerms ? "checkmark.square.fill" : "square")
                    .foregroundColor(agreedToTerms ? .blue : .gray)
            }
            
            Text("我已阅读并同意《用户协议》和《隐私政策》")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
        .padding(.top, 8)
    }
    
    // MARK: - Helper Methods
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    private func dividerWithText(_ text: String) -> some View {
        HStack {
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(height: 1)
            Text(text)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(height: 1)
        }
        .padding(.vertical, 8)
    }
    
    /// 检查隐私协议并执行登录（已勾选则直接执行，未勾选则弹窗，弹窗关闭后再执行对应类型登录，避免崩溃）
    private func checkAgreementAndLogin(kind: PendingLoginKind, action: @escaping () async throws -> Void) {
        if agreedToTerms {
            Task { @MainActor in
                do {
                    try await action()
                } catch {
                    // 错误已在 viewModel 中处理
                }
            }
        } else {
            pendingLoginKind = kind
            showAgreementAlert = true
        }
    }
    
    /// 弹窗关闭后根据类型执行登录（在视图上下文中执行，不执行存储的闭包）
    private func runPendingLogin(kind: PendingLoginKind) {
        Task { @MainActor in
            do {
                switch kind {
                case .identifierPassword:
                    try await viewModel.signInWithIdentifier()
                    if viewModel.errorMessage?.contains("密码") == true ||
                        viewModel.errorMessage?.contains("账号或密码") == true {
                        viewModel.password = ""
                    }
                case .smsSendCode:
                    try await viewModel.sendSMSCode()
                case .smsVerify:
                    try await viewModel.verifySMSCode()
                case .oauthApple:
                    try await viewModel.signInWithApple()
                case .oauthGoogle:
                    try await viewModel.signInWithGoogle()
                case .oauthFacebook:
                    try await viewModel.signInWithFacebook()
                }
            } catch {
                // 错误已在 viewModel 中处理
            }
        }
    }
}

#Preview {
    NavigationView {
        LoginView()
            .environmentObject(AppStateManager.shared)
    }
}
