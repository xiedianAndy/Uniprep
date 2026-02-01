//
//  APIClient.swift
//  Uniprep
//
//  Created by Auto on 2026/1/13.
//

import Foundation

/// API 客户端
/// 封装所有网络请求，统一处理认证、错误等
final class APIClient {
    static let shared = APIClient()
    
    private let baseURL: String
    private var authToken: String?
    private let session: URLSession
    
    private init() {
        self.baseURL = AppConstants.apiBaseURL
        self.session = URLSession.shared
        // 从 Keychain 加载 Token
        loadAuthToken()
    }
    
    // MARK: - 认证 Token 管理
    
    /// 设置认证 Token
    func setAuthToken(_ token: String) {
        self.authToken = token
        // 保存到 Keychain
        try? KeychainHelper.shared.save(token, forKey: AppConstants.StorageKeys.authToken)
    }
    
    /// 清除认证 Token
    func clearAuthToken() {
        self.authToken = nil
        KeychainHelper.shared.delete(forKey: AppConstants.StorageKeys.authToken)
    }
    
    /// 从 Keychain 加载 Token
    private func loadAuthToken() {
        self.authToken = try? KeychainHelper.shared.read(forKey: AppConstants.StorageKeys.authToken)
    }
    
    /// 检查是否有认证 Token
    func hasAuthToken() -> Bool {
        return authToken != nil
    }
    
    // MARK: - 通用请求方法
    
    /// 发送 GET 请求
    func get<T: Decodable>(
        _ endpoint: String,
        responseType: T.Type
    ) async throws -> T {
        return try await request(method: "GET", endpoint: endpoint, body: Optional<EmptyBody>.none, responseType: responseType)
    }
    
    /// 用于 GET/DELETE 请求的空 body 类型
    private struct EmptyBody: Encodable {}
    
    /// 发送 POST 请求
    func post<T: Decodable, B: Encodable>(
        _ endpoint: String,
        body: B?,
        responseType: T.Type
    ) async throws -> T {
        return try await request(method: "POST", endpoint: endpoint, body: body, responseType: responseType)
    }
    
    /// 发送 PUT 请求
    func put<T: Decodable, B: Encodable>(
        _ endpoint: String,
        body: B?,
        responseType: T.Type
    ) async throws -> T {
        return try await request(method: "PUT", endpoint: endpoint, body: body, responseType: responseType)
    }
    
    /// 发送 DELETE 请求
    func delete(_ endpoint: String) async throws {
        let _: EmptyResponse = try await request(method: "DELETE", endpoint: endpoint, body: Optional<EmptyBody>.none, responseType: EmptyResponse.self)
    }
    
    // MARK: - 私有请求方法
    
    private func request<T: Decodable, B: Encodable>(
        method: String,
        endpoint: String,
        body: B?,
        responseType: T.Type
    ) async throws -> T {
        // 构建 URL
        guard let url = URL(string: baseURL + endpoint) else {
            throw APIError.invalidURL
        }
        
        // 创建请求
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // 添加认证 Token
        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        // 添加请求体
        if let body = body {
            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                throw APIError.encodingFailed(error)
            }
        }
        
        // 发送请求
        do {
            let (data, response) = try await session.data(for: request)
            
            // 检查 HTTP 状态码
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            
            // 处理错误状态码
            if !(200...299).contains(httpResponse.statusCode) {
                // 尝试解析错误信息
                if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                    throw APIError.serverError(errorResponse.message ?? "服务器错误", httpResponse.statusCode)
                }
                
                // Token 过期，清除 Token
                if httpResponse.statusCode == 401 {
                    clearAuthToken()
                    throw APIError.unauthorized
                }
                
                throw APIError.httpError(httpResponse.statusCode)
            }
            
            // 解析响应数据
            // 处理空响应
            if data.isEmpty {
                if T.self == EmptyResponse.self {
                    return EmptyResponse() as! T
                }
                throw APIError.decodingFailed(NSError(domain: "APIClient", code: -1, userInfo: [NSLocalizedDescriptionKey: "空响应"]))
            }
            
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            do {
                // 直接解析为目标类型
                return try decoder.decode(T.self, from: data)
            } catch {
                // 如果失败，尝试解析为通用响应格式
                if let genericResponse = try? decoder.decode(GenericResponse<T>.self, from: data),
                   let responseData = genericResponse.data {
                    return responseData
                }
                
                throw APIError.decodingFailed(error)
            }
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(error)
        }
    }
}

// MARK: - 响应模型

/// 空响应（用于 DELETE 请求）
struct EmptyResponse: Codable {}

/// 通用 API 响应格式
struct GenericResponse<T: Decodable>: Decodable {
    var success: Bool
    var message: String?
    var data: T?
}

/// 错误响应
struct ErrorResponse: Decodable {
    var success: Bool
    var message: String?
}

// MARK: - API 错误类型

enum APIError: LocalizedError {
    case invalidURL
    case encodingFailed(Error)
    case decodingFailed(Error)
    case networkError(Error)
    case invalidResponse
    case httpError(Int)
    case serverError(String, Int)
    case unauthorized
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的 URL"
        case .encodingFailed(let error):
            return "编码失败: \(error.localizedDescription)"
        case .decodingFailed(let error):
            return "解码失败: \(error.localizedDescription)"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .invalidResponse:
            return "无效的响应"
        case .httpError(let code):
            return "HTTP 错误: \(code)"
        case .serverError(let message, let code):
            return "服务器错误 (\(code)): \(message)"
        case .unauthorized:
            return "未授权，请重新登录"
        }
    }
}
