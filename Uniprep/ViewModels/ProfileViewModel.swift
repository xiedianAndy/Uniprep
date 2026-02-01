//
//  ProfileViewModel.swift
//  Uniprep
//
//  Created by Auto on 2026/1/14.
//

import Foundation
import Combine
import SwiftUI
import PhotosUI
import UIKit

#if canImport(Supabase)
import Supabase
#endif

/// 用户资料视图模型
@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var user: User
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showSuccessToast = false
    @Published var toastMessage = ""
    
    private let supabase = SupabaseManager.shared
    private let authService = AuthService.shared
    
    init(user: User) {
        self.user = user
    }
    
    // MARK: - 头像上传
    
    /// 压缩图片数据
    private func compressImage(_ imageData: Data, maxSizeKB: Int = 500) -> Data? {
        guard let uiImage = UIImage(data: imageData) else { return nil }
        
        var compression: CGFloat = 0.8
        var imageData = uiImage.jpegData(compressionQuality: compression)
        
        // 如果图片太大，逐步降低质量
        while let data = imageData, data.count > maxSizeKB * 1024, compression > 0.1 {
            compression -= 0.1
            imageData = uiImage.jpegData(compressionQuality: compression)
        }
        
        // 如果还是太大，缩小尺寸
        if let data = imageData, data.count > maxSizeKB * 1024 {
            let maxDimension: CGFloat = 800
            let size = uiImage.size
            let ratio = min(maxDimension / size.width, maxDimension / size.height)
            
            if ratio < 1.0 {
                let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
                UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
                uiImage.draw(in: CGRect(origin: .zero, size: newSize))
                let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
                UIGraphicsEndImageContext()
                
                if let resized = resizedImage {
                    imageData = resized.jpegData(compressionQuality: 0.8)
                }
            }
        }
        
        return imageData
    }
    
    /// 上传头像到 Supabase Storage
    func uploadAvatar(_ imageData: Data) async throws -> String {
        isLoading = true
        defer { isLoading = false }
        
        #if canImport(Supabase)
        // 压缩图片（最大 500KB）
        guard let compressedData = compressImage(imageData, maxSizeKB: 500) else {
            throw ProfileError.uploadFailed("图片处理失败")
        }
        
        // 必须使用当前认证用户的 ID，与 auth.uid() 完全一致才能通过 Storage RLS
        guard let authUser = try? await supabase.getCurrentUser() else {
            throw ProfileError.uploadFailed("未登录，请先登录")
        }
        
        print("📤 开始上传头像，大小: \(compressedData.count / 1024) KB")
        
        // 路径格式：{auth.uid}/{uuid}.jpg，第一级目录必须是 auth.uid()::text
        // 注意：PostgreSQL 的 auth.uid()::text 返回小写 UUID，Swift 的 uuidString 返回大写
        // 必须转为小写才能匹配 RLS 策略
        let fileName = "\(authUser.id.uuidString.lowercased())/\(UUID().uuidString.lowercased()).jpg"
        
        do {
            // 上传到 Supabase Storage（使用 upsert 覆盖旧头像）
            try await supabase.client.storage
                .from("avatars")
                .upload(fileName, data: compressedData, options: FileOptions(
                    contentType: "image/jpeg",
                    upsert: true
                ))
            
            print("✅ 头像文件上传成功")
            
            // 获取公开 URL
            let url = try supabase.client.storage
                .from("avatars")
                .getPublicURL(path: fileName)
            
            print("✅ 头像 URL: \(url.absoluteString)")
            return url.absoluteString
        } catch {
            print("❌ 头像上传失败: \(error.localizedDescription)")
            let errorMsg = error.localizedDescription
            throw ProfileError.uploadFailed(errorMsg)
        }
        #else
        throw ProfileError.sdkNotInstalled
        #endif
    }
    
    // MARK: - 更新用户资料
    
    /// 更新用户资料
    func updateProfile() async throws {
        isLoading = true
        defer { isLoading = false }
        
        do {
            #if canImport(Supabase)
            print("📝 开始更新用户资料...")
            print("   - 昵称: \(user.nickname ?? "未设置")")
            print("   - 生日: \(user.birthday?.description ?? "未设置")")
            print("   - 性别: \(user.gender?.displayName ?? "未设置")")
            print("   - 头像: \(user.avatarUrl ?? "未设置")")
            
            // 更新 updatedAt 时间戳
            user.updatedAt = Date()
            
            // 更新到 Supabase profiles 表（或 users 表）
            let updatedUser = try await supabase.updateUserProfile(user)
            
            print("✅ 用户资料已更新到数据库")
            
            // 更新本地状态
            self.user = updatedUser
            
            // 更新 AuthService 中的用户信息（确保全局同步）
            await MainActor.run {
                authService.currentUser = updatedUser
            }
            
            // 显示成功提示
            toastMessage = "资料已保存"
            showSuccessToast = true
            
            // 3秒后自动隐藏提示
            Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                await MainActor.run {
                    showSuccessToast = false
                }
            }
            
            print("✅ 用户资料更新完成，已同步到全局状态")
            #else
            throw ProfileError.sdkNotInstalled
            #endif
        } catch {
            let errorMsg = "更新失败: \(error.localizedDescription)"
            print("❌ \(errorMsg)")
            errorMessage = errorMsg
            throw error
        }
    }
    
    /// 更新头像
    func updateAvatar(_ imageData: Data) async throws {
        let avatarUrl = try await uploadAvatar(imageData)
        user.avatarUrl = avatarUrl
        try await updateProfile()
    }
    
    /// 更新昵称
    func updateNickname(_ nickname: String) async throws {
        user.nickname = nickname.isEmpty ? nil : nickname
        try await updateProfile()
    }
    
    /// 更新生日
    func updateBirthday(_ birthday: Date?) async throws {
        user.birthday = birthday
        try await updateProfile()
    }
    
    /// 更新性别
    func updateGender(_ gender: Gender?) async throws {
        user.gender = gender
        try await updateProfile()
    }
}

// MARK: - Profile 错误类型

enum ProfileError: LocalizedError {
    case sdkNotInstalled
    case uploadFailed(String)
    case updateFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .sdkNotInstalled:
            return "未安装 Supabase SDK"
        case .uploadFailed(let message):
            return "上传失败: \(message)"
        case .updateFailed(let message):
            return "更新失败: \(message)"
        }
    }
}
