//
//  AccountMergeView.swift
//  Uniprep
//
//  账号合并功能 - 将两个独立账号的数据合并到一个账号
//

import SwiftUI
import Combine
#if canImport(Supabase)
import Supabase
#endif

/// 账号合并视图
struct AccountMergeView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var viewModel = AccountMergeViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var showOTPShake = false
    @FocusState private var otpFocused: Bool
    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 说明
                introSection
                
                // 步骤指示器
                stepsIndicator
                
                // 当前步骤内容
                currentStepContent
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("合并账号")
        .navigationBarTitleDisplayMode(.inline)
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("确定", role: .cancel) {
                if viewModel.mergeCompleted {
                    dismiss()
                }
            }
        } message: {
            Text(viewModel.alertMessage)
        }
        .onReceive(countdownTimer) { _ in
            viewModel.tickResendCountdown()
        }
        .onChange(of: viewModel.errorMessage) { _, newValue in
            if newValue != nil, viewModel.codeSent {
                showOTPShake = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showOTPShake = false
                }
            }
        }
        .onChange(of: viewModel.codeSent) { _, sent in
            if sent { otpFocused = true }
        }
        .onChange(of: viewModel.verificationCode) { _, code in
            if code.count == 6, viewModel.codeSent, !viewModel.isLoading {
                Task { await viewModel.verifyCode() }
            }
        }
    }
    
    // MARK: - 说明区域
    
    private var introSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "arrow.triangle.merge")
                    .font(.title2)
                    .foregroundColor(.blue)
                Text("账号合并")
                    .font(.title3)
                    .fontWeight(.bold)
            }
            
            Text("如果你不小心用不同方式创建了多个账号，可以使用此功能将数据合并到当前账号。")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 警告
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                Text("合并后，另一个账号将被删除，此操作不可撤销。")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
            .padding(12)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(8)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
    
    // MARK: - 步骤指示器
    
    private var stepsIndicator: some View {
        HStack(spacing: 0) {
            stepCircle(0)
            stepConnector(completed: 0 < viewModel.currentStep)
            stepCircle(1)
            stepConnector(completed: 1 < viewModel.currentStep)
            stepCircle(2)
        }
        .padding(.vertical, 16)
    }
    
    private func stepCircle(_ index: Int) -> some View {
        let isActive = index <= viewModel.currentStep
        return ZStack {
            Circle()
                .fill(isActive ? Color.blue : Color.gray.opacity(0.25))
                .frame(width: 32, height: 32)
            Text("\(index + 1)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(isActive ? .white : .gray)
        }
    }
    
    private func stepConnector(completed: Bool) -> some View {
        Rectangle()
            .fill(completed ? Color.blue : Color.gray.opacity(0.25))
            .frame(height: 3)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
    }
    
    // MARK: - 当前步骤内容
    
    @ViewBuilder
    private var currentStepContent: some View {
        switch viewModel.currentStep {
        case 0:
            step1LoginOtherAccount
        case 1:
            step2ConfirmMerge
        case 2:
            step3Merging
        default:
            EmptyView()
        }
    }
    
    // MARK: - 步骤 1: 登录另一个账号
    
    private var step1LoginOtherAccount: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("步骤 1: 验证另一个账号")
                .font(.headline)
            
            Text("请输入你想要合并的另一个账号的邮箱，我们会发送验证码确认你拥有该账号。")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 当前账号信息
            HStack {
                Image(systemName: "person.circle.fill")
                    .foregroundColor(.blue)
                VStack(alignment: .leading) {
                    Text("当前账号")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(authService.currentUser?.email ?? authService.currentUser?.displayName ?? "未知")
                        .font(.subheadline)
                }
                Spacer()
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
            .padding()
            .background(Color.green.opacity(0.1))
            .cornerRadius(8)
            
            // 另一个账号邮箱输入
            VStack(alignment: .leading, spacing: 12) {
                Text("要合并的账号邮箱")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                TextField("输入邮箱地址", text: $viewModel.otherEmail)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .autocapitalization(.none)
                    .disabled(viewModel.codeSent)
                
                // 验证码区域（发送后显示）
                if viewModel.codeSent {
                    VStack(spacing: 12) {
                        Text("验证码已发送至 \(viewModel.otherEmail)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        
                        OTPBoxesView(
                            code: $viewModel.verificationCode,
                            isFocused: Binding(
                                get: { otpFocused },
                                set: { otpFocused = $0 }
                            ),
                            showShake: $showOTPShake
                        )
                        .padding(.vertical, 8)
                        
                        // 重新发送验证码（60 秒倒计时后可点击）
                        Button {
                            Task { await viewModel.resendVerificationCode() }
                        } label: {
                            Text(viewModel.resendCountdown > 0
                                 ? "\(viewModel.resendCountdown) 秒后可重新发送"
                                 : "重新发送验证码")
                                .font(.subheadline)
                                .foregroundColor(viewModel.resendCountdown > 0 ? .secondary : .blue)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                        }
                        .disabled(viewModel.resendCountdown > 0)
                        
                        Button {
                            Task { await viewModel.verifyCode() }
                        } label: {
                            HStack {
                                if viewModel.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text("验证并继续")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .disabled(viewModel.verificationCode.count != 6 || viewModel.isLoading)
                    }
                }
            }
            
            // 发送验证码按钮（未发送时显示）
            if !viewModel.codeSent {
                Button {
                    Task { await viewModel.sendVerificationCode() }
                } label: {
                    HStack {
                        if viewModel.isLoading {
                            ProgressView()
                                .tint(.white)
                        }
                        Text("发送验证码")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(viewModel.otherEmail.isEmpty || viewModel.isLoading)
            }
            
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
    
    // MARK: - 步骤 2: 确认合并
    
    private var step2ConfirmMerge: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("步骤 2: 确认合并")
                .font(.headline)
            
            Text("以下数据将从另一个账号迁移到当前账号：")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 数据预览
            VStack(spacing: 12) {
                dataRow(icon: "doc.text.fill", title: "考试计划", count: viewModel.otherAccountData.planCount)
                dataRow(icon: "checkmark.circle.fill", title: "打卡记录", count: viewModel.otherAccountData.checkInCount)
                dataRow(icon: "brain.head.profile", title: "专注记录", count: viewModel.otherAccountData.focusSessionCount)
            }
            .padding()
            .background(Color(.tertiarySystemGroupedBackground))
            .cornerRadius(8)
            
            // 合并方向示意
            HStack {
                VStack {
                    Image(systemName: "person.circle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text(viewModel.otherEmail)
                        .font(.caption)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                
                Image(systemName: "arrow.right.circle.fill")
                    .font(.title)
                    .foregroundColor(.blue)
                
                VStack {
                    Image(systemName: "person.circle.fill")
                        .font(.largeTitle)
                        .foregroundColor(.green)
                    Text(authService.currentUser?.email ?? "当前账号")
                        .font(.caption)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
            .padding()
            
            // 确认按钮
            Button {
                Task { await viewModel.performMerge() }
            } label: {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .tint(.white)
                    }
                    Text("确认合并")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(viewModel.isLoading)
            
            Button("返回上一步") {
                viewModel.currentStep = 0
                viewModel.codeSent = false
                viewModel.verificationCode = ""
            }
            .frame(maxWidth: .infinity)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
    
    private func dataRow(icon: String, title: String, count: Int) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            Text(title)
            Spacer()
            Text("\(count) 条")
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - 步骤 3: 合并中
    
    private var step3Merging: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("正在合并账号...")
                .font(.headline)
            
            Text("请勿关闭应用")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

// MARK: - ViewModel

@MainActor
class AccountMergeViewModel: ObservableObject {
    @Published var currentStep = 0
    @Published var otherEmail = ""
    @Published var verificationCode = ""
    @Published var codeSent = false
    @Published var isLoading = false
    @Published var resendCountdown = 0  // 重发倒计时（秒）
    @Published var errorMessage: String?
    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    @Published var mergeCompleted = false
    
    @Published var otherAccountData = OtherAccountData()
    @Published var mergedAccountHadGoogle = false  // 被合并账号是否有 Google 身份
    
    private var otherUserId: String?
    private let supabase = SupabaseManager.shared
    
    struct OtherAccountData {
        var planCount = 0
        var checkInCount = 0
        var focusSessionCount = 0
    }
    
    /// 重发倒计时 tick
    func tickResendCountdown() {
        guard codeSent, resendCountdown > 0 else { return }
        resendCountdown -= 1
    }
    
    /// 重新发送验证码（跳过 profiles 检查，直接发 OTP）
    func resendVerificationCode() async {
        guard resendCountdown <= 0, !otherEmail.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        #if canImport(Supabase)
        do {
            try await supabase.client.auth.signInWithOTP(email: otherEmail)
            resendCountdown = 60
        } catch {
            errorMessage = "重发失败: \(error.localizedDescription)"
        }
        isLoading = false
        #endif
    }
    
    // 发送验证码到另一个账号
    func sendVerificationCode() async {
        guard !otherEmail.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        
        #if canImport(Supabase)
        do {
            // 检查邮箱是否存在
            let users: [ProfileCheckResponse] = try await supabase.client
                .from("profiles")
                .select("id, email")
                .eq("email", value: otherEmail)
                .execute()
                .value
            
            guard let user = users.first else {
                errorMessage = "未找到该邮箱对应的账号"
                isLoading = false
                return
            }
            
            otherUserId = user.id
            
            // 发送 OTP 验证码
            try await supabase.client.auth.signInWithOTP(email: otherEmail)
            
            codeSent = true
            resendCountdown = 60
            isLoading = false
            
        } catch {
            errorMessage = "发送验证码失败: \(error.localizedDescription)"
            isLoading = false
        }
        #endif
    }
    
    // 验证验证码（6 位数，需在 Supabase 将 Magic Link 模板改为 {{ .Token }}）
    func verifyCode() async {
        guard !verificationCode.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        
        #if canImport(Supabase)
        do {
            // 1. 保存当前登录会话（验证 OTP 会切换为另一个账号）
            let currentSession = try? await supabase.client.auth.session
            
            // 2. 验证 6 位 OTP（type: .magiclink 对应 Magic Link 模板发的验证码）
            _ = try await supabase.verifyOTP(
                email: otherEmail,
                token: verificationCode,
                type: .magiclink
            )
            
            // 3. 验证成功后，当前已是「另一个账号」登录态，检测并记录其身份
            let otherSession = try? await supabase.client.auth.session
            if otherUserId == nil {
                otherUserId = otherSession?.user.id.uuidString.lowercased()
            }
            // 检测被合并账号是否有 Google 身份（合并后可自动绑定）
            let identities = otherSession?.user.identities ?? []
            mergedAccountHadGoogle = identities.contains { $0.provider == "google" }
            
            // 4. 恢复原账号会话（setSession 会触发 authStateChange，AuthService 自动更新）
            if let session = currentSession {
                try await supabase.client.auth.setSession(
                    accessToken: session.accessToken,
                    refreshToken: session.refreshToken
                )
            }
            
            // 5. 获取要合并的数据统计
            await fetchOtherAccountData()
            
            // 6. 进入确认步骤
            currentStep = 1
            isLoading = false
            
        } catch {
            errorMessage = "验证码错误或已过期，请重试"
            isLoading = false
        }
        #endif
    }
    
    // 获取另一个账号的数据
    private func fetchOtherAccountData() async {
        guard otherUserId != nil else { return }
        
        #if canImport(Supabase)
        // 这里简化处理，实际应该查询各个表的数据量
        // 由于我们使用本地存储，这里只是示意
        otherAccountData = OtherAccountData(
            planCount: 0,  // 需要从数据库查询
            checkInCount: 0,
            focusSessionCount: 0
        )
        #endif
    }
    
    // 执行合并
    func performMerge() async {
        guard let sourceUserId = otherUserId else { return }
        
        isLoading = true
        currentStep = 2
        
        #if canImport(Supabase)
        do {
            let targetUserId = AuthService.shared.currentUser?.id ?? ""
            
            // 1-3. 迁移业务数据（表不存在时跳过）
            for (table, _) in [
                ("exam_plans", "考试计划"),
                ("check_ins", "打卡记录"),
                ("focus_sessions", "专注记录")
            ] {
                do {
                    try await supabase.client
                        .from(table)
                        .update(["user_id": targetUserId])
                        .eq("user_id", value: sourceUserId)
                        .execute()
                } catch {
                    // 表不存在或权限不足时跳过
                    print("⚠️ 迁移 \(table) 跳过: \(error.localizedDescription)")
                }
            }
            
            // 4. 删除源账号的 profile
            try await supabase.client
                .from("profiles")
                .delete()
                .eq("id", value: sourceUserId)
                .execute()
            
            // 5. 转移 Google 身份并删除源用户（若有 Google 则自动绑定，同时清理 auth.users）
            do {
                _ = try await supabase.transferGoogleIdentityOnMerge(
                    sourceUserId: sourceUserId.lowercased(),
                    targetUserId: targetUserId.lowercased()
                )
            } catch {
                // 迁移未执行或权限不足时跳过，源用户仍会保留在 auth.users
                print("⚠️ 身份转移跳过: \(error.localizedDescription)")
            }
            
            // 6. 刷新当前用户会话以显示新绑定的 Google
            if mergedAccountHadGoogle {
                _ = try? await supabase.client.auth.refreshSession()
            }
            
            mergeCompleted = true
            alertTitle = "合并成功"
            alertMessage = mergedAccountHadGoogle
                ? "账号已合并，Google 已自动绑定到当前账号"
                : "账号数据已成功合并到当前账号"
            showAlert = true
            
        } catch {
            alertTitle = "合并失败"
            alertMessage = error.localizedDescription
            showAlert = true
            currentStep = 1
        }
        
        isLoading = false
        #endif
    }
}

// 用于检查邮箱是否存在的响应结构
private struct ProfileCheckResponse: Decodable {
    let id: String
    let email: String?
}

#Preview {
    NavigationView {
        AccountMergeView()
            .environmentObject(AuthService.shared)
    }
}
