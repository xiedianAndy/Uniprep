//
//  CheckInView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

/// 打卡视图
struct CheckInView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: ExamPlanViewModel
    
    @State private var studyHours = ""
    @State private var notes = ""
    @State private var showValidationError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("今日学习")) {
                    HStack {
                        Text("学习时长")
                        Spacer()
                        TextField("0.0", text: $studyHours)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("小时")
                    }
                }
                
                Section(header: Text("学习笔记（选填）")) {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                }
                
                Section {
                    Button(action: validateAndCheckIn) {
                        HStack {
                            Spacer()
                            Text("完成打卡")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("今日打卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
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
            completedTasks: [],
            notes: notes,
            mood: nil
        )
        
        viewModel.saveCheckIn(checkIn)
        dismiss()
    }
}

#Preview {
    CheckInView(viewModel: ExamPlanViewModel())
}
