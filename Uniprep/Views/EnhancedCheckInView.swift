//
//  EnhancedCheckInView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

/// 增强版打卡视图（支持任务选择和心情记录）
struct EnhancedCheckInView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: ExamPlanViewModel
    
    @State private var studyHours = ""
    @State private var selectedTasks: Set<String> = []
    @State private var notes = ""
    @State private var selectedMood: DailyCheckIn.StudyMood? = nil
    @State private var showValidationError = false
    @State private var errorMessage = ""
    
    private var todayTasks: [String] {
        viewModel.getTodayTasks()
    }
    
    var body: some View {
        NavigationView {
            Form {
                // 学习时长
                Section(header: Text("学习时长")) {
                    HStack {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.blue)
                        
                        TextField("0.0", text: $studyHours)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        
                        Text("小时")
                            .foregroundColor(.secondary)
                    }
                    
                    // 快捷选择按钮
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach([0.5, 1.0, 1.5, 2.0, 3.0, 4.0], id: \.self) { hours in
                                QuickHourButton(hours: hours) {
                                    studyHours = String(format: "%.1f", hours)
                                }
                            }
                        }
                    }
                }
                
                // 完成的任务
                if !todayTasks.isEmpty {
                    Section(header: Text("完成的任务")) {
                        ForEach(todayTasks, id: \.self) { task in
                            TaskCheckRow(
                                task: task,
                                isSelected: selectedTasks.contains(task),
                                action: {
                                    if selectedTasks.contains(task) {
                                        selectedTasks.remove(task)
                                    } else {
                                        selectedTasks.insert(task)
                                    }
                                }
                            )
                        }
                    }
                }
                
                // 学习状态
                Section(header: Text("今日状态")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach([
                                DailyCheckIn.StudyMood.great,
                                .good,
                                .normal,
                                .tired
                            ], id: \.self) { mood in
                                MoodButton(
                                    mood: mood,
                                    isSelected: selectedMood == mood,
                                    action: { selectedMood = mood }
                                )
                            }
                        }
                    }
                }
                
                // 学习笔记
                Section(header: Text("学习笔记（选填）")) {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                }
                
                // 提交按钮
                Section {
                    Button(action: validateAndCheckIn) {
                        HStack {
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                            Text("完成打卡")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("今日打卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
            .alert("输入错误", isPresented: $showValidationError) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func validateAndCheckIn() {
        guard let hours = Double(studyHours), hours > 0 else {
            errorMessage = "请输入有效的学习时长"
            showValidationError = true
            return
        }
        
        guard let plan = viewModel.currentPlan else {
            errorMessage = "找不到学习计划"
            showValidationError = true
            return
        }
        
        let checkIn = DailyCheckIn(
            planId: plan.id,
            date: Date(),
            studyHours: hours,
            completedTasks: Array(selectedTasks),
            notes: notes,
            mood: selectedMood
        )
        
        viewModel.saveCheckIn(checkIn)
        dismiss()
    }
}

// MARK: - 快速小时选择按钮

struct QuickHourButton: View {
    let hours: Double
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(String(format: "%.1fh", hours))
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.blue)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
        }
    }
}

// MARK: - 任务选择行

struct TaskCheckRow: View {
    let task: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundColor(isSelected ? .green : .gray)
                
                Text(task)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                
                Spacer()
            }
        }
    }
}

// MARK: - 心情按钮

struct MoodButton: View {
    let mood: DailyCheckIn.StudyMood
    let isSelected: Bool
    let action: () -> Void
    
    private var moodEmoji: String {
        switch mood {
        case .great: return "😄"
        case .good: return "🙂"
        case .normal: return "😐"
        case .tired: return "😴"
        }
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(moodEmoji)
                    .font(.system(size: 32))
                
                Text(mood.rawValue)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundColor(isSelected ? .white : .primary)
            }
            .frame(width: 80, height: 80)
            .background(isSelected ? Color.blue : Color.gray.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
    }
}

#Preview {
    EnhancedCheckInView(viewModel: ExamPlanViewModel())
}
