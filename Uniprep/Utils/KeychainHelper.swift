//
//  KeychainHelper.swift
//  Uniprep
//
//  Created by Auto on 2026/1/13.
//

import Foundation
import Security

/// Keychain 辅助工具类
/// 用于安全存储 JWT Token 等敏感信息
final class KeychainHelper {
    static let shared = KeychainHelper()
    
    private init() {}
    
    /// 保存字符串到 Keychain
    func save(_ value: String, forKey key: String) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        // 删除旧值（如果存在）
        delete(forKey: key)
        
        // 创建查询字典
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.keychainService,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        // 保存到 Keychain
        let status = SecItemAdd(query as CFDictionary, nil)
        
        if status != errSecSuccess {
            throw KeychainError.saveFailed(status)
        }
    }
    
    /// 从 Keychain 读取字符串
    func read(forKey key: String) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.keychainService,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecItemNotFound {
            return nil
        }
        
        if status != errSecSuccess {
            throw KeychainError.readFailed(status)
        }
        
        guard let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        
        return string
    }
    
    /// 从 Keychain 删除
    func delete(forKey key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.keychainService,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
    
    /// 删除所有 Keychain 数据
    func deleteAll() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.keychainService
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}

/// Keychain 错误类型
enum KeychainError: LocalizedError {
    case invalidData
    case saveFailed(OSStatus)
    case readFailed(OSStatus)
    
    var errorDescription: String? {
        switch self {
        case .invalidData:
            return "无效的数据格式"
        case .saveFailed(let status):
            return "保存失败，错误代码: \(status)"
        case .readFailed(let status):
            return "读取失败，错误代码: \(status)"
        }
    }
}
