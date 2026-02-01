//
//  DashboardView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

/// 主仪表盘视图
struct DashboardView: View {
    @ObservedObject var viewModel: ExamPlanViewModel
    @State private var showCheckInSheet = false
    @State private var showAIAssistant = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // AI 助手入口卡片（始终显示）
                AIAssistantCard {
                    showAIAssistant = true
                }
                
                if let plan = viewModel.currentPlan {
                    // 倒计时卡片
                    CountdownCard(plan: plan)
                    
                    // 进度统计
                    ProgressStatsView(
                        totalHours: viewModel.totalStudyHours(),
                        completionRate: viewModel.completionRate(),
                        targetHours: plan.dailyStudyHours * Double(plan.daysRemaining)
                    )
                    
                    // 每日建议
                    DailyGoalCard(
                        dailyHours: plan.dailyStudyHours,
                        hasTodayCheckIn: viewModel.hasTodayCheckIn()
                    )
                    
                    // 快速打卡按钮
                    if !viewModel.hasTodayCheckIn() {
                        Button(action: { showCheckInSheet = true }) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title2)
                                Text("今日打卡")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }
                    
                    // 打卡历史
                    CheckInHistoryView(checkIns: viewModel.getCheckInsForCurrentPlan())
                    
                } else {
                    EmptyStateView()
                }
            }
            .padding(.vertical)
        }
        .sheet(isPresented: $showCheckInSheet) {
            CheckInView(viewModel: viewModel)
        }
        .sheet(isPresented: $showAIAssistant) {
            AIAssistantView(viewModel: AIViewModel(examPlanViewModel: viewModel))
        }
    }
}

/// 倒计时卡片
struct CountdownCard: View {
    let plan: ExamPlan
    
    var body: some View {
        VStack(spacing: 12) {
            Text(plan.displayName)
                .font(.title2)
                .fontWeight(.bold)
            
            HStack(spacing: 40) {
                VStack {
                    Text("\(plan.daysRemaining)")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.blue)
                    Text("剩余天数")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                VStack {
                    Text(String(format: "%.0f%%", plan.totalScoreGap * 100))
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.orange)
                    Text("目标差距")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Text("考试日期: \(formattedDate(plan.examDate))")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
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

/// 进度统计视图
struct ProgressStatsView: View {
    let totalHours: Double
    let completionRate: Double
    let targetHours: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("学习进度")
                .font(.headline)
            
            // 进度条
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("完成率")
                        .font(.subheadline)
                    Spacer()
                    Text(String(format: "%.1f%%", completionRate * 100))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 8)
                            .cornerRadius(4)
                        
                        Rectangle()
                            .fill(Color.blue)
                            .frame(width: geometry.size.width * completionRate, height: 8)
                            .cornerRadius(4)
                    }
                }
                .frame(height: 8)
            }
            
            Divider()
            
            HStack {
                StatItem(title: "已学习", value: String(format: "%.1f 小时", totalHours), color: .green)
                Spacer()
                StatItem(title: "目标", value: String(format: "%.1f 小时", targetHours), color: .blue)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .padding(.horizontal)
    }
}

struct StatItem: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.headline)
                .foregroundColor(color)
        }
    }
}

/// 每日目标卡片
struct DailyGoalCard: View {
    let dailyHours: Double
    let hasTodayCheckIn: Bool
    
    var body: some View {
        HStack {
            Image(systemName: hasTodayCheckIn ? "checkmark.seal.fill" : "clock.fill")
                .font(.title)
                .foregroundColor(hasTodayCheckIn ? .green : .orange)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("今日建议学习时长")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(String(format: "%.1f 小时", dailyHours))
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            
            Spacer()
            
            if hasTodayCheckIn {
                Text("已完成")
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.green.opacity(0.2))
                    .foregroundColor(.green)
                    .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .padding(.horizontal)
    }
}

/// 打卡历史视图
struct CheckInHistoryView: View {
    let checkIns: [DailyCheckIn]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("打卡历史")
                .font(.headline)
                .padding(.horizontal)
            
            if checkIns.isEmpty {
                Text("暂无打卡记录")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                ForEach(checkIns.prefix(5)) { checkIn in
                    CheckInRow(checkIn: checkIn)
                }
            }
        }
        .padding(.vertical)
    }
}

struct CheckInRow: View {
    let checkIn: DailyCheckIn
    
    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(checkIn.dateString)
                    .font(.subheadline)
                    .fontWeight(.medium)
                if !checkIn.notes.isEmpty {
                    Text(checkIn.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            Text(String(format: "%.1fh", checkIn.studyHours))
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

/// AI 助手入口卡片
struct AIAssistantCard: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: DesignSystem.Spacing.md) {
                // 图标
                ZStack {
                    Circle()
                        .fill(DesignSystem.Colors.primaryGradient)
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: "sparkles")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                // 文字内容
                VStack(alignment: .leading, spacing: 4) {
                    Text("AI 学习助手")
                        .font(DesignSystem.Typography.title3(weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text("告诉我你的目标，我来为你制定学习计划")
                        .font(DesignSystem.Typography.caption())
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(DesignSystem.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.large)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.large)
                            .stroke(
                                LinearGradient(
                                    colors: [DesignSystem.Colors.electricBlue.opacity(0.3), DesignSystem.Colors.mint.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            .shadow(
                color: DesignSystem.Shadow.medium.color,
                radius: DesignSystem.Shadow.medium.radius,
                x: DesignSystem.Shadow.medium.x,
                y: DesignSystem.Shadow.medium.y
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, DesignSystem.Spacing.md)
    }
}

/// 空状态视图
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 80))
                .foregroundColor(.gray)
            
            Text("还没有学习计划")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("点击右上角 + 创建你的第一个备考计划")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    DashboardView(viewModel: ExamPlanViewModel())
}
