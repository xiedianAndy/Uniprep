//
//  Constants.swift
//  Uniprep
//
//  Created by Auto on 2026/1/13.
//

import Foundation

// MARK: - Supabase 配置
/// ⚠️ 重要：请在此处填入您的 Supabase 项目配置
/// 这些值可以在 Supabase Dashboard > Settings > API 中找到
enum SupabaseConfig {
    /// Supabase 项目 URL
    /// 格式：https://your-project-id.supabase.co
    static let url = "https://jzwbilbjbksfsayukkzu.supabase.co"
    
    /// Supabase 匿名密钥 (anon key)
    /// 这是公开的密钥，可以安全地在客户端使用
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp6d2JpbGJqYmtzZnNheXVra3p1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjgzNTg5MDEsImV4cCI6MjA4MzkzNDkwMX0.SJp-UZ4lWvMahQ9KZIUnAwLscIE55BUDk8vr_ykvWOk"
}

/// 应用常量
enum AppConstants {
    /// API 基础 URL（Supabase URL）
    static var apiBaseURL: String {
        return SupabaseConfig.url
    }
    
    /// 存储 Key
    enum StorageKeys {
        static let authToken = "auth_token"
        static let currentUser = "current_user"
        static let examPlan = "examPlan_v2"
        static let studySchedule = "studySchedule_v2"
        static let checkInHistory = "checkInHistory_v2"
    }
    
    /// Keychain Service
    static let keychainService = "com.uniprep.app"
    
    /// Deep Link Scheme
    static let deepLinkScheme = "uniprep"
}

/// API 端点
enum APIEndpoints {
    // 认证相关
    static let authRegister = "/api/auth/register"
    static let authSendCode = "/api/auth/send-code"
    static let authLinkAccount = "/api/auth/link-account"
    
    // 用户相关
    static func userProfile(userId: String? = nil) -> String {
        if let userId = userId {
            return "/api/user/profile/\(userId)"
        }
        return "/api/user/profile"
    }
    
    // 计划相关
    static let plans = "/api/plans"
    static func plan(id: String) -> String {
        return "/api/plans/\(id)"
    }
    static func planScores(planId: String) -> String {
        return "/api/plans/\(planId)/scores"
    }
    static func planSchedule(planId: String) -> String {
        return "/api/plans/\(planId)/schedule"
    }
    
    // 打卡相关
    static let checkIns = "/api/check-ins"
    static func checkIn(id: String) -> String {
        return "/api/check-ins/\(id)"
    }
    
    // 设置相关
    static let settings = "/api/settings"
}
