//
//  AIAssistantView.swift
//  Uniprep
//
//  AI 助手对话框视图 - 符合 DesignSystem 的科技感 UI
//

import SwiftUI
import UIKit

/// AI 助手对话框视图
struct AIAssistantView: View {
    @ObservedObject var viewModel: AIViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isInputFocused: Bool
    @State private var inputHeight: CGFloat = 44
    @AppStorage("ai_mode") private var aiModeRawValue: String = AIMode.chat.rawValue
    @EnvironmentObject private var themeManager: ThemeManager
    
    private var currentMode: AIMode {
        AIMode(rawValue: aiModeRawValue) ?? .chat
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // 背景渐变 + 极细网格纹理
                DesignSystem.Colors.chatBackgroundGradient
                    .ignoresSafeArea()
                    .overlay(themeManager.selectedStyle.previewGradient.opacity(0.08))
                MeshGridBackground()
                    .ignoresSafeArea()
                Color.white.opacity(0.02)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if viewModel.editingMessageId != nil {
                        editingBanner
                    }
                    
                    // 对话历史区域
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: DesignSystem.Spacing.md) {
                                // 欢迎消息
                                if viewModel.conversationHistory.isEmpty {
                                    welcomeMessage
                                }
                                
                                // 对话消息
                                ForEach(viewModel.conversationHistory) { message in
                                    MessageBubble(
                                        message: message,
                                        onAddTasks: { tasks in
                                            viewModel.addTasksToPlan(tasks)
                                        },
                                        onCopy: {
                                            UIPasteboard.general.string = message.content
                                        },
                                        onRegenerate: {
                                            Task { await viewModel.regenerateMessage(message.id, mode: currentMode) }
                                        },
                                        onDelete: {
                                            viewModel.deleteMessage(message.id)
                                        },
                                        onEdit: {
                                            viewModel.startEditingMessage(message.id)
                                            isInputFocused = true
                                        },
                                        onTyping: {
                                            withAnimation(DesignSystem.Animations.standard) {
                                                proxy.scrollTo(message.id, anchor: .bottom)
                                            }
                                        }
                                    )
                                    .id(message.id)
                                }
                                
                                // 加载指示器
                                if viewModel.isLoading {
                                    HStack {
                                        ProgressView()
                                            .tint(DesignSystem.Colors.electricBlue)
                                        Text("AI 正在思考...")
                                            .font(DesignSystem.Typography.caption())
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                }
                            }
                            .padding(DesignSystem.Spacing.md)
                        }
                        // 避免 UIKit 键盘输入视图在“交互式收起”过程中触发内部约束冲突（Simulator 更常见）
                        .scrollDismissesKeyboard(.immediately)
                        .onChange(of: viewModel.conversationHistory.count) { _, _ in
                            // 自动滚动到底部
                            if let lastMessage = viewModel.conversationHistory.last {
                                withAnimation(DesignSystem.Animations.standard) {
                                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                                }
                            }
                        }
                        .onChange(of: viewModel.isLoading) { _, _ in
                            if let lastMessage = viewModel.conversationHistory.last {
                                withAnimation(DesignSystem.Animations.standard) {
                                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                                }
                            }
                        }
                    }
                    
                    Divider()
                        .background(DesignSystem.Colors.borderGlow)
                    
                    // 输入区域
                    inputArea
                }
            }
            .navigationTitle("AI 学习助手")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    modeMenu
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("清除") {
                        viewModel.clearConversation()
                    }
                    .foregroundColor(DesignSystem.Colors.electricBlue)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") {
                        isInputFocused = false
                    }
                }
            }
            .alert("错误", isPresented: $viewModel.showError) {
                Button("确定", role: .cancel) {
                    viewModel.showError = false
                }
            } message: {
                Text(viewModel.errorMessage ?? "未知错误")
            }
        }
    }
    
    // MARK: - Subviews
    
    /// 欢迎消息
    private var welcomeMessage: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(DesignSystem.Colors.primaryGradient)
            
            Text("你好！我是你的 AI 学习助手")
                .font(DesignSystem.Typography.title2())
                .foregroundColor(.primary)
            
            Text("告诉我你的学习目标，我会为你制定个性化的学习计划")
                .font(DesignSystem.Typography.body())
                .foregroundColor(.secondary)
                .lineSpacing(4)
                .multilineTextAlignment(.center)
            
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("💡 示例：")
                    .font(DesignSystem.Typography.caption(weight: .semibold))
                    .foregroundColor(.secondary)
                
                Text("• 我想在 30 天内掌握 SwiftUI")
                    .font(DesignSystem.Typography.caption())
                    .foregroundColor(.secondary)
                
                Text("• 准备 3 个月后参加 IELTS 考试，目标 7.5 分")
                    .font(DesignSystem.Typography.caption())
                    .foregroundColor(.secondary)
                
                Text("• 如何在 60 天内从零基础到通过 TOEFL 100 分")
                    .font(DesignSystem.Typography.caption())
                    .foregroundColor(.secondary)
            }
            .padding()
            .glassCard()
        }
        .padding(DesignSystem.Spacing.lg)
    }

    /// 编辑提示条
    private var editingBanner: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            Image(systemName: "pencil.circle.fill")
                .foregroundStyle(DesignSystem.Colors.primaryGradient)
            Text("编辑消息后将重新生成该条后的所有对话")
                .font(DesignSystem.Typography.caption())
                .foregroundColor(.secondary)
            Spacer()
            Button("取消") {
                viewModel.cancelEditing()
            }
            .font(DesignSystem.Typography.caption(weight: .semibold))
            .foregroundColor(DesignSystem.Colors.electricBlue)
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                .stroke(DesignSystem.Colors.borderGlow, lineWidth: 0.5)
        )
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.top, DesignSystem.Spacing.sm)
    }
    
    /// 输入区域
    private var inputArea: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ZStack(alignment: .topLeading) {
                if viewModel.userInput.isEmpty {
                    Text("输入你的学习目标...")
                        .font(DesignSystem.Typography.body())
                        .foregroundColor(.secondary)
                        .padding(.horizontal, DesignSystem.Spacing.md)
                        .padding(.vertical, DesignSystem.Spacing.sm)
                }

                TextEditor(text: $viewModel.userInput)
                    .font(DesignSystem.Typography.body())
                    .lineSpacing(4)
                    .focused($isInputFocused)
                    .frame(height: min(max(inputHeight, 44), 140))
                    .background(Color.clear)
                    .scrollDisabled(true)
                    .keyboardType(.default)
                    .autocorrectionDisabled(false)
                    .disabled(viewModel.isLoading)
                    .padding(.horizontal, DesignSystem.Spacing.md - 4)
                    .padding(.vertical, DesignSystem.Spacing.sm - 2)
            }
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                            .stroke(
                                isInputFocused ? DesignSystem.Colors.electricBlue.opacity(0.6) : DesignSystem.Colors.borderGlow,
                                lineWidth: 0.8
                            )
                    )
            )
            .overlay(
                Text(viewModel.userInput + " ")
                    .font(DesignSystem.Typography.body())
                    .lineSpacing(4)
                    .padding(.horizontal, DesignSystem.Spacing.md - 4)
                    .padding(.vertical, DesignSystem.Spacing.sm - 2)
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .preference(key: InputHeightKey.self, value: proxy.size.height)
                        }
                    )
                    .hidden()
            )
            .onPreferenceChange(InputHeightKey.self) { height in
                inputHeight = height
            }
            
            Button(action: {
                Task {
                    await viewModel.sendMessage(mode: currentMode)
                }
            }) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(
                        viewModel.userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading
                        ? AnyShapeStyle(Color.gray)
                            : AnyShapeStyle(themeManager.selectedStyle.previewGradient)
                    )
            }
            .disabled(viewModel.userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
        }
        .padding(DesignSystem.Spacing.md)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Mode UI

extension AIAssistantView {
    private var modeMenu: some View {
        Menu {
            Button {
                aiModeRawValue = AIMode.chat.rawValue
            } label: {
                Label("聊天", systemImage: currentMode == .chat ? "checkmark.circle.fill" : "circle")
            }
            Button {
                aiModeRawValue = AIMode.structured.rawValue
            } label: {
                Label("结构化", systemImage: currentMode == .structured ? "checkmark.circle.fill" : "circle")
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: currentMode == .structured ? "slider.horizontal.3" : "message.fill")
                Text(currentMode == .structured ? "结构化" : "聊天")
            }
            .font(DesignSystem.Typography.caption(weight: .semibold))
            .foregroundColor(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule()
                            .stroke(DesignSystem.Colors.borderGlow, lineWidth: 0.6)
                    )
            )
        }
    }
}

// MARK: - Input Height Preference

private struct InputHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 44
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Model UI

extension AIAssistantView {
    // DeepSeek-only: 移除模型切换相关 UI
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ConversationMessage
    let onAddTasks: ([AITask]) -> Void
    let onCopy: () -> Void
    let onRegenerate: () -> Void
    let onDelete: () -> Void
    let onEdit: () -> Void
    let onTyping: () -> Void
    
    var body: some View {
        HStack(alignment: .bottom) {
            if message.role == .user {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: DesignSystem.Spacing.sm) {
                // 消息内容 + 编辑入口
                HStack(alignment: .top, spacing: 6) {
                    if message.role == .user {
                        Spacer(minLength: 0)
                    }
                    
                    messageContent
                        .contextMenu {
                            Button("复制文本") { onCopy() }
                            if message.role == .assistant {
                                Button("重新生成") { onRegenerate() }
                            }
                            Button("删除", role: .destructive) { onDelete() }
                        }
                    
                    if message.role == .user {
                        Button(action: onEdit) {
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(DesignSystem.Colors.electricBlue.opacity(0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                // AI 生成的任务列表
                if !message.tasks.isEmpty {
                    TaskListView(
                        tasks: message.tasks,
                        onAddToPlan: {
                            onAddTasks(message.tasks)
                        }
                    )
                }
                
                // 时间戳
                Text(message.timestamp, style: .time)
                    .font(DesignSystem.Typography.caption())
                    .foregroundColor(.secondary)
            }
            
            if message.role == .assistant {
                Spacer(minLength: 60)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
    }

    private var messageContent: some View {
        Group {
            if message.role == .assistant && message.isTyping {
                TypewriterText(text: message.content, onTextChange: onTyping)
                    .foregroundColor(.primary)
            } else {
                Text(message.content)
                    .foregroundColor(message.role == .user ? .white : .primary)
                    .lineSpacing(4)
            }
        }
        .font(DesignSystem.Typography.body())
        .padding(DesignSystem.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                .fill(message.role == .user ? AnyShapeStyle(DesignSystem.Colors.userBubbleGradient) : AnyShapeStyle(.ultraThinMaterial))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                .stroke(message.role == .assistant ? DesignSystem.Colors.aiBubbleBorder : Color.clear, lineWidth: 0.5)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Task List View

struct TaskListView: View {
    let tasks: [AITask]
    let onAddToPlan: () -> Void
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack {
                Text("📋 推荐任务")
                    .font(DesignSystem.Typography.caption(weight: .semibold))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(action: onAddToPlan) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 12))
                        Text("添加到计划")
                            .font(DesignSystem.Typography.caption(weight: .medium))
                    }
                    .foregroundColor(DesignSystem.Colors.electricBlue)
                    .padding(.horizontal, DesignSystem.Spacing.sm)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(DesignSystem.Colors.electricBlue.opacity(0.1))
                    )
                }
            }
            
            ForEach(tasks) { task in
                HStack(alignment: .top, spacing: DesignSystem.Spacing.sm) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 6))
                        .foregroundColor(DesignSystem.Colors.electricBlue)
                        .padding(.top, 6)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.title)
                            .font(DesignSystem.Typography.body(weight: .medium))
                        
                        Text("耗时 \(task.duration)")
                            .font(DesignSystem.Typography.caption())
                            .foregroundStyle(themeManager.selectedStyle.previewGradient)
                    }
                }
                .padding(DesignSystem.Spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.small)
                        .fill(Color(.systemGray6))
                )
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                .fill(Color(.systemBackground).opacity(0.5))
        )
    }
    
}

// MARK: - Typewriter Text

struct TypewriterText: View {
    let text: String
    let onTextChange: () -> Void
    
    @State private var displayedText: String = ""
    @State private var hasAnimated = false
    
    var body: some View {
        Text(displayedText)
            .lineSpacing(4)
            .onAppear {
                startTyping()
            }
            .onChange(of: text) { _, _ in
                hasAnimated = false
                displayedText = ""
                startTyping()
            }
    }
    
    private func startTyping() {
        guard !hasAnimated else {
            displayedText = text
            return
        }
        hasAnimated = true
        Task {
            for char in text {
                displayedText.append(char)
                onTextChange()
                try? await Task.sleep(nanoseconds: 18_000_000)
            }
        }
    }
}

#Preview {
    AIAssistantView(viewModel: AIViewModel())
}
