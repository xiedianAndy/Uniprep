//
//  EnhancedDashboardView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

/// 增强版仪表盘（支持多考试和三阶段）
struct EnhancedDashboardView: View {
    @ObservedObject var viewModel: ExamPlanViewModel
    @EnvironmentObject private var themeManager: ThemeManager
    @State private var showAIAssistant = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // AI 助手入口卡片（始终显示）
                AIAssistantCard {
                    showAIAssistant = true
                }
                
                if let plan = viewModel.currentPlan {
                    // 考试倒计时卡片
                    EnhancedCountdownCard(plan: plan)
                    
                    // 三阶段进度
                    if let schedule = viewModel.currentSchedule {
                        ThreePhaseProgressView(
                            schedule: schedule,
                            getCurrentPhase: viewModel.getCurrentPhase(),
                            getPhaseProgress: viewModel.getPhaseProgress
                        )
                    }
                    
                    // 今日任务
                    TodayTasksCard(viewModel: viewModel)
                    
                    // 学习统计
                    StudyStatsCard(
                        totalHours: viewModel.totalStudyHours(),
                        completionRate: viewModel.completionRate(),
                        recommendedHours: plan.dailyStudyHours
                    )
                    
                    // 打卡历史
                    CheckInHistorySection(checkIns: viewModel.getCheckInsForCurrentPlan())
                    
                } else {
                    EmptyStateView()
                }
            }
            .padding(.vertical)
        }
        .background(themeManager.selectedStyle.previewGradient.opacity(0.04))
        .sheet(isPresented: $showAIAssistant) {
            AIAssistantView(viewModel: AIViewModel(examPlanViewModel: viewModel))
        }
    }
}

// MARK: - 增强版倒计时卡片

struct EnhancedCountdownCard: View {
    let plan: ExamPlan
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        VStack(spacing: 16) {
            // 考试信息
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(plan.displayName)
                        .font(.title3)
                        .fontWeight(.bold)
                    
                    Text("考试日期: \(formattedDate(plan.examDate))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // 倒计时数字
                VStack(spacing: 4) {
                    Text("\(plan.daysRemaining)")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(themeManager.selectedStyle.previewGradient)
                    Text("天")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Divider()
            
            // 考试科目列表
            VStack(alignment: .leading, spacing: 8) {
                Text("备考科目 (\(plan.selectedExams.count))")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                
                FlowLayout(spacing: 8) {
                    ForEach(plan.selectedExams) { exam in
                        ExamTag(exam: exam, setting: plan.scoreSettings[exam.id])
                    }
                }
            }
            
            Divider()
            
            // 学习水平和时间
            HStack(spacing: 20) {
                InfoPill(
                    icon: "person.fill",
                    label: plan.studyLevel.rawValue,
                    color: .purple
                )
                
                InfoPill(
                    icon: "clock.fill",
                    label: "\(String(format: "%.1f", plan.dailyAvailableHours))h/天",
                    color: .orange
                )
            }
        }
        .padding()
        .background(
            Color(.systemBackground)
                .overlay(themeManager.selectedStyle.previewGradient.opacity(0.05))
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .padding(.horizontal)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年MM月dd日"
        return formatter.string(from: date)
    }
}

struct ExamTag: View {
    let exam: ExamSubject
    let setting: ExamPlan.ScoreSetting?
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        HStack(spacing: 4) {
            Text(exam.name)
                .font(.caption)
                .fontWeight(.medium)
            
            if let setting = setting {
                if setting.hasTakenExam {
                Text("\(exam.formatScore(setting.currentScore))→\(exam.formatScore(setting.targetScore))")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                            .background(themeManager.selectedStyle.previewGradient)
                        .cornerRadius(4)
                } else {
                    Text("未参加")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                            .background(themeManager.selectedStyle.previewGradient)
                    .cornerRadius(4)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.blue.opacity(0.1))
        .cornerRadius(8)
    }
}

struct InfoPill: View {
    let icon: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundColor(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color.opacity(0.15))
        .cornerRadius(8)
    }
}

// MARK: - 三阶段进度视图

struct ThreePhaseProgressView: View {
    let schedule: StudySchedule
    let getCurrentPhase: StudySchedule.PhaseSchedule?
    let getPhaseProgress: (StudySchedule.PhaseSchedule) -> Double
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("学习阶段")
                .font(.headline)
                .padding(.horizontal)
            
            ForEach(schedule.phases) { phase in
                PhaseCard(
                    phase: phase,
                    progress: getPhaseProgress(phase),
                    isCurrent: getCurrentPhase?.id == phase.id
                )
            }
        }
        .padding(.vertical)
        .background(
            Color(.systemBackground)
                .overlay(themeManager.selectedStyle.previewGradient.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .padding(.horizontal)
    }
}

struct PhaseCard: View {
    let phase: StudySchedule.PhaseSchedule
    let progress: Double
    let isCurrent: Bool
    @EnvironmentObject private var themeManager: ThemeManager
    
    private var phaseColor: Color {
        switch phase.phase {
        case .foundation: return .blue
        case .breakthrough: return .orange
        case .sprint: return .red
        }
    }
    
    private var statusText: String {
        if progress >= 1.0 {
            return "已完成"
        } else if isCurrent {
            return "进行中"
        } else {
            return "未开始"
        }
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // 标题行
            HStack {
                Image(systemName: phase.phase.icon)
                    .font(.title3)
                    .foregroundColor(phaseColor)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(phase.phase.rawValue)
                        .font(.headline)
                    
                    Text("\(formattedDate(phase.startDate)) - \(formattedDate(phase.endDate))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // 状态标签
                Text(statusText)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(isCurrent ? .white : phaseColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(isCurrent ? phaseColor : phaseColor.opacity(0.2))
                    .cornerRadius(8)
            }
            
            // 进度条
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(phaseColor.opacity(0.2))
                        .frame(height: 8)
                        .cornerRadius(4)
                    
                    Rectangle()
                        .fill(phaseColor)
                        .frame(width: geometry.size.width * progress, height: 8)
                        .cornerRadius(4)
                }
            }
            .frame(height: 8)
            
            // 任务说明
            if isCurrent {
                VStack(alignment: .leading, spacing: 4) {
                    Text("本阶段任务:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    
                    ForEach(phase.dailyTasks.prefix(3), id: \.self) { task in
                        HStack(spacing: 6) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 4))
                                .foregroundColor(.secondary)
                            Text(task)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(
            (isCurrent ? phaseColor.opacity(0.05) : Color(.systemBackground))
                .overlay(themeManager.selectedStyle.previewGradient.opacity(isCurrent ? 0.06 : 0.03))
        )
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isCurrent
                    ? AnyShapeStyle(phaseColor)
                    : AnyShapeStyle(themeManager.selectedStyle.previewGradient.opacity(0.2)),
                    lineWidth: 1.5
                )
        )
        .padding(.horizontal)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd"
        return formatter.string(from: date)
    }
}

// MARK: - 今日任务卡片

struct TodayTasksCard: View {
    @ObservedObject var viewModel: ExamPlanViewModel
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        let tasks = viewModel.getTodayTasks()
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("今日任务", systemImage: "list.bullet.clipboard")
                    .font(.headline)
                
                Spacer()
                
                Text("\(Int(viewModel.todayTaskCompletionRate() * 100))%")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(themeManager.selectedStyle.previewGradient)
            }
            
            if tasks.isEmpty {
                Text("暂无任务")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            } else {
                ForEach(Array(tasks.enumerated()), id: \.offset) { index, task in
                    TaskCheckboxRow(
                        task: task,
                        isCompleted: viewModel.isTaskCompleted(task),
                        onToggle: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                viewModel.toggleTaskCompletion(task)
                            }
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                        }
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .padding()
        .background(
            Color(.systemBackground)
                .overlay(themeManager.selectedStyle.previewGradient.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .padding(.horizontal)
    }
}

// MARK: - 学习统计卡片

struct StudyStatsCard: View {
    let totalHours: Double
    let completionRate: Double
    let recommendedHours: Double
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("学习统计")
                .font(.headline)
            
            // 进度环
            HStack(spacing: 30) {
                // 完成率
                CircularProgressView(
                    progress: completionRate,
                    label: "完成率",
                    value: String(format: "%.0f%%", completionRate * 100)
                )
                
                // 学习时长
                VStack(alignment: .leading, spacing: 12) {
                    StatRow(
                        icon: "clock.fill",
                        label: "累计学时",
                        value: String(format: "%.1f h", totalHours),
                        color: .green
                    )
                    
                    StatRow(
                        icon: "target",
                        label: "每日建议",
                        value: String(format: "%.1f h", recommendedHours),
                        color: .orange
                    )
                }
            }
        }
        .padding()
        .background(
            Color(.systemBackground)
                .overlay(themeManager.selectedStyle.previewGradient.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.selectedStyle.previewGradient.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .padding(.horizontal)
    }
}

struct CircularProgressView: View {
    let progress: Double
    let label: String
    let value: String
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 10)
                    .frame(width: 80, height: 80)
                
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(themeManager.selectedStyle.previewGradient, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(themeManager.selectedStyle.previewGradient)
            }
            
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct StatRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(color)
            }
        }
    }
}

// MARK: - 快速打卡按钮

struct QuickCheckInButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                Text("今日打卡")
                    .fontWeight(.semibold)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [Color.blue, Color.blue.opacity(0.8)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .foregroundColor(.white)
            .cornerRadius(16)
            .shadow(color: .blue.opacity(0.3), radius: 10, y: 5)
        }
        .padding(.horizontal)
    }
}

// MARK: - 任务复选框行组件

struct TaskCheckboxRow: View {
    let task: String
    let isCompleted: Bool
    let onToggle: () -> Void
    @EnvironmentObject private var themeManager: ThemeManager
    
    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            checkboxButton
            taskTextView
            Spacer()
            if isCompleted {
                completionIndicator
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(backgroundView)
        .overlay(overlayBorder)
    }
    
    private var checkboxButton: some View {
        Button(action: onToggle) {
            ZStack {
                Circle()
                    .fill(checkboxFillStyle)
                    .frame(width: 32, height: 32)
                
                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Circle()
                        .stroke(Color.secondary.opacity(0.5), lineWidth: 2)
                        .frame(width: 32, height: 32)
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isCompleted)
        }
        .buttonStyle(.plain)
    }
    
    private var taskTextView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(task)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(isCompleted ? .secondary : .primary)
                .strikethrough(isCompleted, color: .secondary)
            
            if isCompleted {
                Text("已完成")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .transition(.opacity)
            }
        }
    }
    
    private var completionIndicator: some View {
        Image(systemName: "sparkles")
            .font(.caption)
            .foregroundStyle(themeManager.selectedStyle.previewGradient)
            .transition(.scale.combined(with: .opacity))
    }
    
    private var checkboxFillStyle: AnyShapeStyle {
        isCompleted ? 
            AnyShapeStyle(themeManager.selectedStyle.previewGradient) : 
            AnyShapeStyle(Color(.systemGray5))
    }
    
    private var backgroundView: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(isCompleted ? 
                  Color(.systemGray6).opacity(0.5) : 
                  Color(.systemBackground))
    }
    
    private var overlayBorder: some View {
        RoundedRectangle(cornerRadius: 12)
            .stroke(borderStyle, lineWidth: 1.5)
    }
    
    private var borderStyle: AnyShapeStyle {
        isCompleted ? 
            AnyShapeStyle(themeManager.selectedStyle.previewGradient.opacity(0.3)) : 
            AnyShapeStyle(Color.clear)
    }
}

// MARK: - 打卡历史区块

struct CheckInHistorySection: View {
    let checkIns: [DailyCheckIn]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("打卡历史")
                    .font(.headline)
                
                Spacer()
                
                Text("最近 \(min(checkIns.count, 5)) 条")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            if checkIns.isEmpty {
                Text("暂无打卡记录，开始你的第一次打卡吧！")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                ForEach(checkIns.prefix(5)) { checkIn in
                    EnhancedCheckInRow(checkIn: checkIn)
                }
            }
        }
        .padding(.vertical)
    }
}

struct EnhancedCheckInRow: View {
    let checkIn: DailyCheckIn
    
    var body: some View {
        HStack(spacing: 12) {
            // 日期圆圈
            VStack(spacing: 2) {
                Text(dayOfMonth(checkIn.date))
                    .font(.headline)
                    .fontWeight(.bold)
                Text(monthString(checkIn.date))
                    .font(.caption2)
            }
            .foregroundColor(.white)
            .frame(width: 50, height: 50)
            .background(Color.green)
            .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(weekdayString(checkIn.date))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    if let mood = checkIn.mood {
                        Text(mood.rawValue)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                }
                
                if !checkIn.notes.isEmpty {
                    Text(checkIn.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                if !checkIn.completedTasks.isEmpty {
                    Text("完成 \(checkIn.completedTasks.count) 项任务")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
            
            Spacer()
            
            // 学习时长
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.1f", checkIn.studyHours))
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                Text("小时")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        .padding(.horizontal)
    }
    
    private func dayOfMonth(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd"
        return formatter.string(from: date)
    }
    
    private func monthString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        return formatter.string(from: date)
    }
    
    private func weekdayString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
}

// MARK: - Flow Layout (标签流式布局)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.frames[index].minX,
                                     y: bounds.minY + result.frames[index].minY),
                         proposal: .unspecified)
        }
    }
    
    struct FlowResult {
        var frames: [CGRect] = []
        var size: CGSize = .zero
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if currentX + size.width > maxWidth && currentX > 0 {
                    currentX = 0
                    currentY += lineHeight + spacing
                    lineHeight = 0
                }
                
                frames.append(CGRect(origin: CGPoint(x: currentX, y: currentY), size: size))
                currentX += size.width + spacing
                lineHeight = max(lineHeight, size.height)
            }
            
            self.size = CGSize(width: maxWidth, height: currentY + lineHeight)
        }
    }
}

#Preview {
    EnhancedDashboardView(viewModel: ExamPlanViewModel())
}
