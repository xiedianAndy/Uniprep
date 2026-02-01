//
//  AccountLinkView.swift
//  Uniprep

import SwiftUI
#if canImport(Supabase)
import Supabase
#endif

/// 账号关联视图
struct AccountLinkView: View {
    @EnvironmentObject var authService: AuthService
    @State private var isLinkingGoogle = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var linkedProviders: Set<String> = []
    @State private var providerEmails: [String: String] = [:] // provider -> email
    
    private let supabase = SupabaseManager.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 说明文字
                Text("将其他登录方式关联到当前账号，之后可以用任意已关联的方式登录。")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 8)
                
                // Google 关联
                LinkProviderRow(
                    icon: "g.circle.fill",
                    iconColor: .red,
                    title: "Google",
                    isLinked: linkedProviders.contains("google"),
                    linkedEmail: providerEmails["google"],
                    isLoading: isLinkingGoogle
                ) {
                    await linkGoogle()
                }
                
                // Apple 关联（占位）
                LinkProviderRow(
                    icon: "apple.logo",
                    iconColor: .primary,
                    title: "Apple",
                    isLinked: linkedProviders.contains("apple"),
                    linkedEmail: providerEmails["apple"],
                    isLoading: false
                ) {
                    showComingSoon("Apple")
                }
                
                // Facebook 关联（占位）
                LinkProviderRow(
                    icon: "f.circle.fill",
                    iconColor: .blue,
                    title: "Facebook",
                    isLinked: linkedProviders.contains("facebook"),
                    linkedEmail: providerEmails["facebook"],
                    isLoading: false
                ) {
                    showComingSoon("Facebook")
                }
                
                // 分隔线
                Divider()
                    .padding(.vertical, 8)
                
                // 账号合并入口
                NavigationLink {
                    AccountMergeView()
                        .environmentObject(authService)
                } label: {
                    HStack(spacing: 16) {
                        Image(systemName: "arrow.triangle.merge")
                            .font(.system(size: 28))
                            .foregroundColor(.purple)
                            .frame(width: 40)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("合并其他账号")
                                .font(.body)
                                .foregroundColor(.primary)
                            Text("将另一个账号的数据迁移到当前账号")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                }
                
                Spacer(minLength: 40)
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("账号关联")
        .navigationBarTitleDisplayMode(.inline)
        .alert(alertTitle, isPresented: $showAlert) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
        .task {
            await loadLinkedProviders()
        }
    }
    
    // MARK: - 加载已关联的登录方式
    
    private func loadLinkedProviders() async {
        #if canImport(Supabase)
        do {
            if let user = try await supabase.getCurrentUser() {
                // 从 user.identities 获取已关联的 provider 和 email
                let providers = user.identities?.compactMap { $0.provider } ?? []
                var emails: [String: String] = [:]
                
                // 提取每个 identity 的邮箱（Google / Facebook / Apple 等）
                // 部分 SDK 版本 UserIdentity 无 email 属性，从 identityData 中取
                for identity in user.identities ?? [] {
                    let providerKey = String(describing: identity.provider)
                    let email = emailFrom(identity: identity, fallbackUserEmail: user.email)
                    if let email = email {
                        emails[providerKey] = email
                    }
                }
                
                await MainActor.run {
                    linkedProviders = Set(providers)
                    providerEmails = emails
                }
                
                // 同步 linked_emails 到 profiles，支持「关联邮箱 + 主账号密码」登录（小写存储便于匹配）
                let emailList = Array(emails.values).map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                try? await supabase.updateLinkedEmails(emailList)
            }
        } catch {
            print("❌ 获取已关联账号失败: \(error)")
        }
        #endif
    }
    
    // MARK: - 关联 Google（Web OAuth 流程）
    // 注意：Supabase Swift SDK 的 linkIdentity 目前只支持 OAuth Web 流程
    // 会打开浏览器进行授权，授权后自动返回 App
    
    private func linkGoogle() async {
        isLinkingGoogle = true
        defer { isLinkingGoogle = false }
        
        #if canImport(Supabase)
        do {
            // 使用 Supabase OAuth 流程关联 Google（会打开浏览器）
            try await supabase.client.auth.linkIdentity(provider: .google)
            
            // 刷新已关联列表
            await loadLinkedProviders()
            
            await MainActor.run {
                alertTitle = "关联成功"
                alertMessage = "已成功关联 Google 账号"
                showAlert = true
            }
            
        } catch {
            print("❌ Google 关联失败: \(error)")
            await MainActor.run {
                alertTitle = "关联失败"
                alertMessage = error.localizedDescription
                showAlert = true
            }
        }
        #endif
    }
    
    private func showComingSoon(_ provider: String) {
        alertTitle = "敬请期待"
        alertMessage = "\(provider) 关联功能即将上线"
        showAlert = true
    }
    
    /// 从 identity 提取邮箱（兼容无 email 属性的 SDK 版本，从 identityData 取）
    private func emailFrom(identity: Auth.UserIdentity, fallbackUserEmail: String?) -> String? {
        #if canImport(Supabase)
        // 1. 若 identityData 可转为 [String: Any]，直接取 email
        if let data = identity.identityData as? [String: Any],
           let email = data["email"] as? String {
            return email
        }
        // 2. 若 identityData 为 Codable，编码后解码取 email
        if let data = identity.identityData,
           let encoded = try? JSONEncoder().encode(data) {
            struct Payload: Decodable { let email: String? }
            if let payload = try? JSONDecoder().decode(Payload.self, from: encoded),
               let email = payload.email {
                return email
            }
        }
        // 3. 主账号的 email/phone 身份用 user.email
        let providerKey = String(describing: identity.provider)
        if (providerKey == "email" || providerKey == "phone"), let email = fallbackUserEmail {
            return email
        }
        #endif
        return nil
    }
}

/// 关联选项行
struct LinkProviderRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let isLinked: Bool
    let linkedEmail: String? // 已关联账号的邮箱
    let isLoading: Bool
    let action: () async -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(iconColor)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body)
                
                // 显示已关联账号的邮箱
                if isLinked, let email = linkedEmail {
                    Text(email)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if isLoading {
                ProgressView()
            } else if isLinked {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("已关联")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else {
                Button {
                    Task { await action() }
                } label: {
                    Text("关联")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

#Preview {
    NavigationView { 
        AccountLinkView()
            .environmentObject(AuthService.shared)
    }
}
