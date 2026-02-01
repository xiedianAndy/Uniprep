//
//  AIService.swift
//  Uniprep
//
//  AI 服务 - 调用 Supabase Edge Function 与 DeepSeek API 交互
//

import Foundation

#if canImport(Supabase)
import Supabase
#endif

/// AI 服务错误类型
enum AIServiceError: LocalizedError {
    case sdkNotInstalled
    case invalidResponse
    case networkError(Error)
    case apiError(String)
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .sdkNotInstalled:
            return "Supabase SDK 未安装"
        case .invalidResponse:
            return "AI 服务返回了无效的响应"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .apiError(let message):
            return "AI 服务错误: \(message)"
        case .unknown(let error):
            return "未知错误: \(error.localizedDescription)"
        }
    }
}

/// AI 服务响应模型（与 Edge Function 返回结构对齐）
struct AIResponse: Codable {
    let reply: String
    let tasks: [AITask]
}

/// DeepSeek AI 模式
enum AIMode: String, Codable {
    case chat
    case structured
}

/// AI 生成的任务（与 Edge Function 返回结构对齐）
struct AITask: Codable, Identifiable {
    let id: UUID
    let title: String
    let duration: String
    
    init(id: UUID = UUID(), title: String, duration: String) {
        self.id = id
        self.title = title
        self.duration = duration
    }
}

/// AI 服务请求模型
struct AIRequest: Codable {
    let userGoal: String
    /// 默认不传即为 chat；只有需要结构化结果时才传 structured
    let mode: AIMode?
    let currentPlan: CurrentPlanContext?
    
    struct CurrentPlanContext: Codable {
        let examName: String?
        let examDate: String?
        let currentScore: Double?
        let targetScore: Double?
        let dailyHours: Double?
        let daysRemaining: Int?
        let hasTakenExam: Bool?
        let vocabEstimate: String?
        let selfAssessment: String?
    }
}

/// AI 服务单例
@MainActor
final class AIService {
    static let shared = AIService()
    
    private init() {}
    
    /// 调用 AI 助手生成个性化建议
    /// - Parameters:
    ///   - userGoal: 用户目标（如："我想在 30 天内掌握 SwiftUI"）
    ///   - currentPlan: 当前计划上下文（可选）
    /// - Returns: AI 响应，包含建议、任务列表和计划摘要
    func generateSuggestion(
        userGoal: String,
        mode: AIMode = .chat,
        currentPlan: AIRequest.CurrentPlanContext? = nil
    ) async throws -> AIResponse {
        // 构建请求体
        let request = AIRequest(
            userGoal: userGoal,
            mode: mode == .chat ? nil : mode,
            currentPlan: currentPlan
        )
        
        do {
            // 直接调用 Edge Function，避免 SDK 解析格式错误
            let responseData = try await callEdgeFunctionRaw(body: request)
            
            // 全量接收：将 Data 完整转换为字符串
            let fullResponse = String(data: responseData, encoding: .utf8) ?? ""
            
            // 如果转换失败或为空，返回提示
            guard !fullResponse.isEmpty else {
                return AIResponse(reply: "AI 返回了空内容，请稍后重试。", tasks: [])
            }
            
            // 解析：全量显示 + 智能识别 ---TASKS--- 标记块
            return parseResponse(from: fullResponse)
        } catch {
            // 处理网络错误（只有真正的网络错误才抛错）
            let errorMsg = error.localizedDescription
            if errorMsg.contains("function") || errorMsg.contains("edge") || errorMsg.contains("404") {
                throw AIServiceError.apiError("Edge Function 调用失败: \(errorMsg)")
            }
            
            // 其他网络错误
            throw AIServiceError.networkError(error)
        }
    }
    
    /// 将 AI 建议转化为 ExamPlan（如果用户选择创建计划）
    /// - Parameters:
    ///   - aiResponse: AI 响应
    ///   - userGoal: 用户目标
    /// - Returns: 可选的 ExamPlan（如果 AI 返回了足够的计划信息）
    func convertToExamPlan(
        from aiResponse: AIResponse,
        userGoal: String
    ) -> ExamPlan? {
        // 当前 Edge Function 不返回 planSummary，暂不支持自动创建计划
        return nil
    }

    // MARK: - Parsing
    
    /// 全量接收 + 直接显示 + 智能识别任务（零容错）
    /// - Parameter fullResponse: 完整的响应字符串
    /// - Returns: AIResponse，reply 使用完整文本，tasks 可选
    private func parseResponse(from fullResponse: String) -> AIResponse {
        let trimmed = fullResponse.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 只有完全为空才算无效
        guard !trimmed.isEmpty else {
            return AIResponse(reply: "AI 返回了空内容，请稍后重试。", tasks: [])
        }
        
        var replyText = stripTasksBlock(from: trimmed)
        var tasks: [AITask] = []
        
        // 1) 如果整体是 JSON（structured 模式），优先读取 reply/tasks 字段
        if let jsonData = trimmed.data(using: .utf8),
           let jsonObject = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
           let reply = jsonObject["reply"] as? String {
            replyText = reply.trimmingCharacters(in: .whitespacesAndNewlines)
            if let tasksArray = jsonObject["tasks"] as? [[String: Any]] {
                tasks = parseTasksFromJSON(tasksArray)
            }
        } else if let jsonData = trimmed.data(using: .utf8),
                  let jsonObject = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
                  let tasksArray = jsonObject["tasks"] as? [[String: Any]] {
            // 兼容：若只有 tasks 字段也能解析
            tasks = parseTasksFromJSON(tasksArray)
        }
        
        // 2) 如果是 DeepSeek 原始响应，尝试从 content 里提取任务
        if tasks.isEmpty,
           let jsonData = trimmed.data(using: .utf8),
           let jsonObject = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
           let choices = jsonObject["choices"] as? [[String: Any]],
           let firstChoice = choices.first,
           let message = firstChoice["message"] as? [String: Any],
           let content = message["content"] as? String {
            tasks = extractTasksFromText(content)
        }
        
        // 3) 纯文本中提取 ---TASKS--- 标记块
        if tasks.isEmpty {
            tasks = extractTasksFromText(trimmed)
        }
        
        return AIResponse(reply: replyText, tasks: tasks)
    }
    
    /// 从 JSON 数组解析任务列表
    private func parseTasksFromJSON(_ tasksArray: [[String: Any]]) -> [AITask] {
        var tasks: [AITask] = []
        for taskDict in tasksArray {
            guard let title = taskDict["title"] as? String, !title.isEmpty else { continue }
            let duration = taskDict["duration"] as? String ?? taskDict["estimatedHours"] as? String ?? "未知"
            tasks.append(AITask(title: title, duration: duration))
        }
        return tasks
    }
    
    /// 从文本中智能识别 ---TASKS--- 标记块的任务
    private func extractTasksFromText(_ text: String) -> [AITask] {
        // 匹配 ---TASKS--- 标记块（支持多种格式）
        let patterns = [
            #"---TASKS---\s*([\s\S]*?)(?=\n---|$)"#,  // ---TASKS--- 后跟内容，直到下一个 --- 或结尾
            #"\[TASKS:\s*([^\]]+)\]"#,  // 兼容旧格式 [TASKS: ...]
        ]
        
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
                continue
            }
            
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            guard let match = regex.firstMatch(in: text, options: [], range: range),
                  let tasksRange = Range(match.range(at: 1), in: text) else {
                continue
            }
            
            let tasksText = String(text[tasksRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !tasksText.isEmpty else { continue }
            
            // 优先尝试解析为 JSON 数组
            if let tasksData = tasksText.data(using: .utf8),
               let tasksArray = try? JSONSerialization.jsonObject(with: tasksData) as? [[String: Any]] {
                return parseTasksFromJSON(tasksArray)
            }
            
            // 如果不是 JSON，尝试按行解析（每行一个任务）
            let lines = tasksText.components(separatedBy: .newlines)
            var tasks: [AITask] = []
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty && !trimmed.hasPrefix("{") && !trimmed.hasPrefix("[") {
                    // 尝试匹配 "任务名 - 耗时" 格式
                    if let taskMatch = try? NSRegularExpression(pattern: #"(.+?)\s*[-–—]\s*(.+)"#, options: []),
                       let match = taskMatch.firstMatch(in: trimmed, options: [], range: NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)),
                       let titleRange = Range(match.range(at: 1), in: trimmed),
                       let durationRange = Range(match.range(at: 2), in: trimmed) {
                        let title = String(trimmed[titleRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                        let duration = String(trimmed[durationRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                        tasks.append(AITask(title: title, duration: duration))
                    } else {
                        // 没有分隔符，整行作为任务名
                        tasks.append(AITask(title: trimmed, duration: "未知"))
                    }
                }
            }
            
            if !tasks.isEmpty {
                return tasks
            }
        }
        
        return []
    }
    
    // MARK: - Helpers

    /// 移除 ---TASKS--- 标记块，避免在气泡中显示任务 JSON
    private func stripTasksBlock(from text: String) -> String {
        let patterns = [
            #"---TASKS---\s*[\s\S]*?(?=\n---|$)"#,  // ---TASKS--- 标记块
            #"\[TASKS:\s*[^\]]+\]"#,  // 兼容旧格式
        ]
        
        var result = text
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
                continue
            }
            let range = NSRange(result.startIndex..<result.endIndex, in: result)
            result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: "")
        }
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Edge Function Raw Call

    private func callEdgeFunctionRaw<B: Encodable>(body: B) async throws -> Data {
        guard let url = URL(string: "\(SupabaseConfig.url)/functions/v1/chat-with-ai") else {
            throw AIServiceError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            let errorText = String(data: data, encoding: .utf8) ?? "未知错误"
            throw AIServiceError.apiError("Edge Function 错误 (\(httpResponse.statusCode)): \(errorText)")
        }
        
        return data
    }
}

// MARK: - DeepSeek Raw Response Model (Fallback)

private struct DeepSeekResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}
