//
//  RegisterView.swift
//  Uniprep
//
//  Email OTP 注册（验证码）+ 设置密码 + 写入姓名
//

import SwiftUI
import Combine

/// 注册视图（两步：发送验证码 -> 姓名 + 验证码 + 密码）
struct RegisterView: View {
    @StateObject private var viewModel = AuthViewModel()
    // 这里不要用 private，避免在某些 SwiftUI/Preview 组合场景下触发“private 不可访问”的编译报错
    @ObservedObject var authService = AuthService.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showError = false
    @State private var showPassword = false
    @State private var showShake = false

    /// 倒计时：Timer.publish 驱动，避免 Task while-sleep 导致输入卡顿/计时停住
    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// 焦点与倒计时解耦（关键：不让 FocusState 跟随 countdown 频繁重绘抖动）
    @FocusState private var focusedField: Field?
    private enum Field { case email, name, otp, password }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header

                VStack(spacing: 18) {
                    if viewModel.registrationStep == .enterEmail {
                        sendCodeStep
                    } else {
                        verifyStep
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
        .navigationBarTitleDisplayMode(.inline)
        .alert("错误", isPresented: $showError) {
            Button("确定", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "未知错误")
        }
        .onReceive(countdownTimer) { _ in
            viewModel.tickRegistrationCountdown()
        }
        .onChange(of: viewModel.registrationOTP) { _, _ in
            // 自动提交：验证码满 6 位瞬间触发
            Task {
                await viewModel.verifyRegistrationOTPIfNeeded()

                // 如果失败：震动 + 清空（不依赖倒计时，彻底解耦）
                if viewModel.errorMessage != nil,
                   viewModel.registrationOTP.count == 6,
                   !viewModel.isRegistrationVerifying {
                    triggerOTPErrorFeedbackAndReset()
                }
            }
        }
        .onChange(of: authService.isAuthenticated) { _, authed in
            if authed { dismiss() }
        }
    }

    private var header: some View {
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

            Text("创建 Uniprep 账号")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.primary)

            Text(viewModel.registrationStep == .enterEmail ? "开始您的智能备考之旅" : "请输入验证码并设置密码")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
        .padding(.bottom, 30)
    }

    // MARK: - Step 1: 发送验证码

    private var sendCodeStep: some View {
        VStack(spacing: 16) {
            inputRow(
                icon: "envelope.fill",
                placeholder: "请输入邮箱",
                text: $viewModel.registrationEmail,
                keyboard: .emailAddress,
                contentType: .emailAddress,
                autocap: .never,
                field: .email
            )

            Button {
                Task {
                    do {
                        try await viewModel.sendEmailOTPForRegistration()
                        await MainActor.run {
                            focusedField = .otp
                        }
                    } catch {
                        await MainActor.run { showError = true }
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isRegistrationSending {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.9)
                    }
                    Text(viewModel.isRegistrationSending ? "发送中..." : "发送验证码")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isRegistrationSending || viewModel.registrationEmail.isEmpty)
        }
        .onAppear { focusedField = .email }
    }

    // MARK: - Step 2: 姓名 + 验证码 + 密码

    private var verifyStep: some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text("验证码已发送至")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(viewModel.registrationEmail)
                    .font(.headline)
                    .foregroundColor(.primary)
            }

            // 第一排：姓名/昵称
            inputRow(
                icon: "person.fill",
                placeholder: "请输入姓名/昵称",
                text: $viewModel.registrationName,
                keyboard: .default,
                contentType: nil,
                autocap: .words,
                field: .name
            )

            // 中间排：验证码 + 重发按钮
            VStack(spacing: 10) {
                OTPBoxes(
                    code: $viewModel.registrationOTP,
                    isFocused: Binding(
                        get: { focusedField == .otp },
                        set: { focusedField = $0 ? .otp : nil }
                    ),
                    showShake: $showShake
                )

                Button {
                    Task {
                        do {
                            try await viewModel.sendEmailOTPForRegistration()
                            await MainActor.run { focusedField = .otp }
                        } catch {
                            await MainActor.run { showError = true }
                        }
                    }
                } label: {
                    Text(viewModel.registrationCountdown > 0 ? "\(viewModel.registrationCountdown) 秒后可重发" : "重新发送验证码")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.isRegistrationSending || viewModel.registrationCountdown > 0)
            }

            // 最后一排：设置密码（必须保留）
            passwordRow

            if viewModel.isRegistrationVerifying {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("正在验证...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("验证码输入满 6 位将自动验证")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .onAppear { focusedField = .otp }
    }

    private var passwordRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .foregroundColor(.secondary)
                .frame(width: 20)

            Group {
                if showPassword {
                    TextField("设置登录密码（至少 8 位，含字母+数字）", text: $viewModel.registrationPassword)
                } else {
                    SecureField("设置登录密码（至少 8 位，含字母+数字）", text: $viewModel.registrationPassword)
                }
            }
            .keyboardType(.asciiCapable)
            .textContentType(.newPassword)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focusedField, equals: .password)

            Button(action: { showPassword.toggle() }) {
                Image(systemName: showPassword ? "eye.slash" : "eye")
                    .foregroundColor(.gray)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(focusedField == .password ? Color.blue.opacity(0.6) : Color.blue.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    private func inputRow(
        icon: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType,
        contentType: UITextContentType?,
        autocap: TextInputAutocapitalization?,
        field: Field
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)

            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .textContentType(contentType)
                .textInputAutocapitalization(autocap)
                .autocorrectionDisabled()
                .focused($focusedField, equals: field)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(focusedField == field ? Color.blue.opacity(0.6) : Color.blue.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    private func triggerOTPErrorFeedbackAndReset() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)

        withAnimation(.default) { showShake = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            showShake = false
            viewModel.registrationOTP = ""
            focusedField = .otp
            showError = true
        }
    }
}

// MARK: - OTP 输入（单输入框 + 6格渲染）

private struct OTPBoxes: View {
    @Binding var code: String
    @Binding var isFocused: Bool
    @Binding var showShake: Bool

    private let length = 6
    @FocusState private var internalFocused: Bool

    var body: some View {
        ZStack {
            // 真正接收输入的隐藏输入框（支持 oneTimeCode 自动填充）
            TextField("", text: Binding(
                get: { code },
                set: { newValue in
                    let filtered = newValue.filter { $0.isNumber }.prefix(length)
                    code = String(filtered)
                }
            ))
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .focused($internalFocused)
            .opacity(0.01)
            .frame(height: 1)

            HStack(spacing: 12) {
                ForEach(0..<length, id: \.self) { idx in
                    let char = idx < code.count ? String(code[code.index(code.startIndex, offsetBy: idx)]) : ""
                    OTPBox(
                        text: char,
                        isActive: isFocused && idx == min(code.count, length - 1),
                        showShake: showShake
                    )
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            isFocused = true
            internalFocused = true
        }
        .onAppear {
            internalFocused = isFocused
        }
        .onChange(of: isFocused) { _, newValue in
            if internalFocused != newValue {
                internalFocused = newValue
            }
        }
        .onChange(of: internalFocused) { _, newValue in
            if isFocused != newValue {
                isFocused = newValue
            }
        }
    }
}

private struct OTPBox: View {
    let text: String
    let isActive: Bool
    let showShake: Bool

    @State private var shakeOffset: CGFloat = 0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
                .frame(width: 48, height: 58)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isActive ? Color.blue : (showShake ? Color.red.opacity(0.55) : Color.clear), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)

            Text(text)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.primary)
        }
        .offset(x: shakeOffset)
        .onChange(of: showShake) { _, shake in
            guard shake else { return }
            withAnimation(.default.repeatCount(3, autoreverses: true).speed(2)) {
                shakeOffset = -8
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                shakeOffset = 0
            }
        }
    }
}

#Preview {
    NavigationView {
        RegisterView()
    }
}

