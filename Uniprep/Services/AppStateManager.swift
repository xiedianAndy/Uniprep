//
//  AppStateManager.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//

import Foundation
import Combine

#if canImport(Supabase)
import Supabase
#endif

/// 认证状态枚举
enum AuthStatus {
    case loading        // 加载中（检查登录状态）
    case authenticated  // 已登录
    case unauthenticated // 未登录
}

/// 全局应用状态管理器
/// 负责管理应用的认证状态和根视图切换
@MainActor
final class AppStateManager: ObservableObject {
    static let shared = AppStateManager()
    
    /// 当前认证状态
    @Published var loginStatus: AuthStatus = .loading
    
    /// 当前用户
    @Published private(set) var currentUser: User?
    
    private let authService = AuthService.shared
    
    private init() {
        // 单一真相：RootView 只看 loginStatus
    }
    
    // MARK: - 初始化检查
    
    /// 应用启动时检查认证状态
    func checkInitialAuthStatus() async {
        print("🚀 AppStateManager: 检查初始认证状态...")
        loginStatus = .loading
        
        #if canImport(Supabase)
        // 使用 Supabase 检查会话
        do {
            let supabase = SupabaseManager.shared
            if let session = try await supabase.getCurrentSession() {
                print("✅ 找到有效的 Supabase 会话")
                // 获取用户信息
                let user = try await supabase.fetchOrCreateUser(from: session.user)
                updateAuthStatus(authenticated: true, user: user)
            } else {
                print("ℹ️ 没有有效的 Supabase 会话")
                updateAuthStatus(authenticated: false, user: nil)
            }
        } catch {
            print("⚠️ 检查 Supabase 会话失败: \(error.localizedDescription)")
            updateAuthStatus(authenticated: false, user: nil)
        }
        #else
        // 检查 API Token
        if APIClient.shared.hasAuthToken() {
            print("ℹ️ 找到 API Token，尝试加载用户信息...")
            await authService.loadCurrentUser()
            // 旧 API 流程：如果能拿到用户，就设为已登录，否则未登录
            if let user = authService.currentUser {
                updateAuthStatus(authenticated: true, user: user)
            } else {
                updateAuthStatus(authenticated: false, user: nil)
            }
        } else {
            print("ℹ️ 没有找到认证信息")
            updateAuthStatus(authenticated: false, user: nil)
        }
        #endif
    }
    
    // MARK: - 状态更新
    
    /// 更新认证状态
    private func updateAuthStatus(authenticated: Bool, user: User?) {
        currentUser = user
        loginStatus = authenticated ? .authenticated : .unauthenticated
        print("🔄 AppStateManager: 状态更新为 \(authenticated ? "已登录" : "未登录")")
    }
    
    /// 设置已登录状态
    func setAuthenticated(user: User) {
        print("✅ AppStateManager: 设置为已登录状态")
        currentUser = user
        loginStatus = .authenticated
    }
    
    /// 设置未登录状态
    func setUnauthenticated() {
        print("🔴 AppStateManager: 设置为未登录状态")
        currentUser = nil
        loginStatus = .unauthenticated
    }
    
    // MARK: - 公开方法
    
    /// 退出登录
    func logout() async {
        print("🔴 AppStateManager: 开始退出登录...")
        await authService.logout()
        // 关键：立即切换根视图
        setUnauthenticated()
    }
}
