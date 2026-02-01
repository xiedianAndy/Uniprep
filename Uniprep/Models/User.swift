//
//  User.swift
//  Uniprep
//
//  Created by Auto on 2026/1/13.
//

import Foundation

/// 认证提供商类型
enum AuthProvider: String, Codable {
    case apple = "apple"
    case google = "google"
    case facebook = "facebook"
    case wechat = "wechat"
    case qq = "qq"
    case email = "email"
    case phone = "phone"
}

/// 性别枚举
enum Gender: String, Codable, CaseIterable {
    case male = "男"
    case female = "女"
    case other = "其他"
    case preferNotToSay = "保密"
    
    var displayName: String {
        return rawValue
    }
}

/// 用户模型
struct User: Codable, Identifiable {
    var id: String
    var email: String?
    var phone: String?
    var nickname: String?
    var avatarUrl: String?
    var emailVerified: Bool
    var phoneVerified: Bool
    var birthday: Date?  // 生日（用于计算年龄）
    var gender: Gender?   // 性别
    var createdAt: Date
    var updatedAt: Date
    
    /// 显示名称（优先使用昵称）
    var displayName: String {
        return nickname ?? email ?? phone ?? "用户"
    }
    
    /// 计算年龄
    var age: Int? {
        guard let birthday = birthday else { return nil }
        let calendar = Calendar.current
        let now = Date()
        let ageComponents = calendar.dateComponents([.year], from: birthday, to: now)
        return ageComponents.year
    }
    
    /// 年龄显示文本
    var ageText: String {
        if let age = age {
            return "\(age) 岁"
        }
        return "未设置"
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case email
        case phone
        case nickname
        case avatarUrl = "avatar_url"
        case emailVerified = "email_verified"
        case phoneVerified = "phone_verified"
        case birthday
        case gender
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

/// 登录凭据
struct LoginCredentials: Codable {
    var identifier: String  // 邮箱或手机号
    var password: String
}

/// 注册数据
struct RegisterData: Codable {
    var email: String?
    var phone: String?
    var password: String
    var nickname: String?
}

/// 验证码请求
struct VerificationCodeRequest: Codable {
    var contact: String  // 手机号或邮箱
    var type: CodeType
    
    enum CodeType: String, Codable {
        case phoneLogin = "phone_login"
        case emailLogin = "email_login"
    }
}

/// 验证码登录请求
struct CodeLoginRequest: Codable {
    var phone: String
    var code: String
}

/// 认证响应
struct AuthResponse: Codable {
    var success: Bool
    var message: String?
    var user: User?
    var token: String?
}

/// OAuth 登录结果
struct OAuthLoginResult {
    var provider: AuthProvider
    var success: Bool
    var user: User?
    var token: String?
    var error: Error?
}
