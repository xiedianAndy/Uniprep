//
//  AIViewModel.swift
//  Uniprep
//
//  AI 助手视图模型 - 管理 AI 对话状态和业务逻辑
//

import Foundation
import Combine
import SwiftUI

@MainActor
final class AIViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published var userInput: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var aiResponse: AIResponse?
    @Published var showError: Bool = false
    @Published var conversationHistory: [ConversationMessage] = []
    @Published var editingMessageId: UUID?
    
    // MARK: - Dependencies
    
    private let aiService = AIService.shared
    private let examPlanViewModel: ExamPlanViewModel?
    
    // MARK: - Initialization
    
    init(examPlanViewModel: ExamPlanViewModel? = nil) {
        self.examPlanViewModel = examPlanViewModel
    }
    
    // MARK: - Public Methods
    
    /// 发送用户目标给 AI，获取建议
    func sendMessage(mode: AIMode = .chat) async {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        userInput = ""

        if let editingId = editingMessageId {
            await sendEditedMessage(messageId: editingId, newContent: trimmed, mode: mode)
        } else {
            appendUserMessage(trimmed)
            await requestAI(for: trimmed, mode: mode)
        }
    }
    
    /// 将 AI 生成的任务添加到当前计划
    func addTasksToPlan(_ tasks: [AITask]) {
        guard let viewModel = examPlanViewModel,
              var schedule = viewModel.currentSchedule else {
            errorMessage = "请先创建一个学习计划"
            showError = true
            return
        }
        
        // 获取当前阶段
        guard let currentPhase = viewModel.getCurrentPhase() else {
            errorMessage = "无法确定当前学习阶段"
            showError = true
            return
        }
        
        // 将 AI 任务转化为字符串任务描述，添加到当前阶段的 dailyTasks
        let taskDescriptions = tasks.map { task in
            "\(task.title)（耗时 \(task.duration)）"
        }
        
        // 更新 schedule 中的当前阶段任务
        var updatedPhases = schedule.phases
        if let phaseIndex = updatedPhases.firstIndex(where: { $0.id == currentPhase.id }) {
            var updatedTasks = updatedPhases[phaseIndex].dailyTasks
            updatedTasks.append(contentsOf: taskDescriptions)
            updatedPhases[phaseIndex].dailyTasks = updatedTasks
            
            // 更新 schedule
            schedule.phases = updatedPhases
            viewModel.currentSchedule = schedule
            
            // 保存到本地
            if let encoded = try? JSONEncoder().encode(schedule) {
                UserDefaults.standard.set(encoded, forKey: AppConstants.StorageKeys.studySchedule)
            }
            
            // 显示成功消息
            errorMessage = nil
            showError = false
        }
    }
    
    /// 根据 AI 建议创建新的学习计划（当前不支持自动创建）
    func createPlanFromSuggestion() {
        errorMessage = "当前 AI 只返回回复与任务列表，尚不支持自动创建计划。请手动创建计划后再添加任务。"
        showError = true
    }
    
    /// 清除对话历史
    func clearConversation() {
        conversationHistory.removeAll()
        aiResponse = nil
        errorMessage = nil
    }

    /// 删除指定消息
    func deleteMessage(_ messageId: UUID) {
        conversationHistory.removeAll { $0.id == messageId }
    }

    /// 重新生成（仅限 AI 消息）
    func regenerateMessage(_ messageId: UUID, mode: AIMode = .chat) async {
        guard let index = conversationHistory.firstIndex(where: { $0.id == messageId }) else { return }
        guard conversationHistory[index].role == .assistant else { return }

        // 找到该 AI 消息之前最近的用户消息
        guard let userIndex = conversationHistory[..<index].lastIndex(where: { $0.role == .user }) else { return }
        let userMessage = conversationHistory[userIndex].content

        // 删除该 AI 消息及其后的消息，保留用户消息
        conversationHistory = Array(conversationHistory.prefix(userIndex + 1))
        await requestAI(for: userMessage, mode: mode)
    }

    /// 开始编辑用户消息
    func startEditingMessage(_ messageId: UUID) {
        guard let message = conversationHistory.first(where: { $0.id == messageId && $0.role == .user }) else { return }
        editingMessageId = messageId
        userInput = message.content
    }

    /// 取消编辑
    func cancelEditing() {
        editingMessageId = nil
        userInput = ""
    }
    
    // MARK: - Private Methods
    
    /// 构建当前计划上下文
    private func buildCurrentPlanContext() -> AIRequest.CurrentPlanContext? {
        guard let plan = examPlanViewModel?.currentPlan else {
            return nil
        }
        
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        // 获取第一个考试的分数设定（如果有）
        var currentScore: Double?
        var targetScore: Double?
        var hasTakenExam: Bool?
        var vocabEstimate: String?
        var selfAssessment: String?
        
        if let firstExam = plan.selectedExams.first,
           let scoreSetting = plan.scoreSettings[firstExam.id] {
            currentScore = scoreSetting.hasTakenExam ? scoreSetting.currentScore : nil
            targetScore = scoreSetting.targetScore
            hasTakenExam = scoreSetting.hasTakenExam
            vocabEstimate = scoreSetting.vocabEstimate?.rawValue
            selfAssessment = scoreSetting.selfAssessment?.rawValue
        }
        
        return AIRequest.CurrentPlanContext(
            examName: plan.displayName,
            examDate: dateFormatter.string(from: plan.examDate),
            currentScore: currentScore,
            targetScore: targetScore,
            dailyHours: plan.dailyAvailableHours,
            daysRemaining: plan.daysRemaining,
            hasTakenExam: hasTakenExam,
            vocabEstimate: vocabEstimate,
            selfAssessment: selfAssessment
        )
    }

    /// 追加用户消息
    private func appendUserMessage(_ content: String) {
        conversationHistory.append(
            ConversationMessage(
                role: .user,
                content: content,
                timestamp: Date(),
                tasks: [],
                isTyping: false
            )
        )
    }

    /// 发送编辑后的消息，并删除其后的对话
    private func sendEditedMessage(messageId: UUID, newContent: String, mode: AIMode) async {
        guard let index = conversationHistory.firstIndex(where: { $0.id == messageId }) else { return }
        var updated = conversationHistory[index]
        updated.content = newContent
        conversationHistory[index] = updated

        // 删除该消息之后的所有对话
        conversationHistory = Array(conversationHistory.prefix(index + 1))
        editingMessageId = nil

        await requestAI(for: newContent, mode: mode)
    }

    /// 调用 AI 服务并追加 AI 消息
    private func requestAI(for userMessage: String, mode: AIMode) async {
        isLoading = true
        errorMessage = nil
        defer {
            isLoading = false
        }

        do {
            let currentPlanContext = buildCurrentPlanContext()
            let response = try await aiService.generateSuggestion(
                userGoal: userMessage,
                mode: mode,
                currentPlan: currentPlanContext
            )
            aiResponse = response
            conversationHistory.append(
                ConversationMessage(
                    role: .assistant,
                    content: response.reply,
                    timestamp: Date(),
                    tasks: response.tasks,
                    isTyping: true
                )
            )
        } catch {
            let errorMsg = (error as? AIServiceError)?.localizedDescription ?? error.localizedDescription
            errorMessage = errorMsg
            showError = true
            conversationHistory.append(
                ConversationMessage(
                    role: .assistant,
                    content: "抱歉，我遇到了一些问题：\(errorMsg)",
                    timestamp: Date(),
                    tasks: [],
                    isTyping: false
                )
            )
        }
    }
}

// MARK: - Conversation Message Model

struct ConversationMessage: Identifiable {
    let id = UUID()
    let role: MessageRole
    var content: String
    let timestamp: Date
    var tasks: [AITask]
    var isTyping: Bool
    
    enum MessageRole {
        case user
        case assistant
    }
}
