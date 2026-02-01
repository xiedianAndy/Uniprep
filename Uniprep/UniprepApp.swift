//
//  UniprepApp.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import GoogleSignIn
#if canImport(Supabase)
import Supabase
#endif

@main
struct UniprepApp: App {
    @StateObject private var appStateManager = AppStateManager.shared
    @StateObject private var authService = AuthService.shared
    @StateObject private var themeManager = ThemeManager.shared
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appStateManager)
                .environmentObject(authService)
                .environmentObject(themeManager)
                .task {
                    // 应用启动时检查认证状态
                    await appStateManager.checkInitialAuthStatus()
                }
                .onOpenURL { url in
                    // Google Sign-In 回调
                    if url.scheme?.hasPrefix("com.google") == true {
                        GIDSignIn.sharedInstance.handle(url)
                        return
                    }
                    // Facebook / OAuth 回调（Supabase）
                    #if canImport(Supabase)
                    if url.scheme == "uniprep" {
                        Task {
                            _ = SupabaseManager.shared.client.auth.handle(url)
                        }
                    }
                    #endif
                }
        }
    }
}

/// 根视图 - 根据认证状态显示不同界面
struct RootView: View {
    @EnvironmentObject var appStateManager: AppStateManager
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var themeManager: ThemeManager
    @State private var showSplash = true
    
    var body: some View {
        ZStack {
            // 主要内容
            Group {
                switch appStateManager.loginStatus {
                case .loading:
                    // 加载中：显示简单的加载视图（被 Splash 覆盖）
                    Color.clear
                    
                case .authenticated:
                    // 已登录：显示新的主导航界面
                    MainTabView()
                        .environmentObject(appStateManager)
                        .environmentObject(authService)
                        .transition(.opacity)
                        .onAppear {
                            print("📱 显示主界面 MainTabView")
                        }
                    
                case .unauthenticated:
                    // 未登录：显示登录页
                    NavigationStack {
                        LoginView()
                            .environmentObject(appStateManager)
                            .environmentObject(authService)
                    }
                    .transition(.opacity)
                    .onAppear {
                        print("📱 显示登录页 LoginView")
                    }
                }
            }
            .animation(.easeInOut(duration: 0.25), value: appStateManager.loginStatus)
            
            // 启动动画（覆盖在最上层）
            if showSplash {
                SplashView {
                    // 动画完成后隐藏
                    withAnimation(.easeOut(duration: 0.5)) {
                        showSplash = false
                    }
                }
                .transition(.opacity)
                .zIndex(999)
            }
        }
        .preferredColorScheme(themeManager.preferredColorScheme)
    }
}
