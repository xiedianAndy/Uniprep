//
//  CreatePlanView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

/// 创建/编辑考试计划视图
struct CreatePlanView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: ExamPlanViewModel
    
    @State private var examName = ""
    @State private var examDate = Date().addingTimeInterval(86400 * 30) // 默认30天后
    @State private var currentScore = ""
    @State private var targetScore = ""
    @State private var showValidationError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("考试信息")) {
                    TextField("考试名称（如：托福考试）", text: $examName)
                    
                    DatePicker("考试日期",
                             selection: $examDate,
                             in: Date()...,
                             displayedComponents: .date)
                }
                
                Section(header: Text("分数设定")) {
                    HStack {
                        Text("当前分数")
                        Spacer()
                        TextField("0", text: $currentScore)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }
                    
                    HStack {
                        Text("目标分数")
                        Spacer()
                        TextField("0", text: $targetScore)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                    }
                }
                
                Section {
                    Button(action: validateAndSave) {
                        HStack {
                            Spacer()
                            Text("创建计划")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("创建学习计划")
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
    
    /// 校验并保存
    private func validateAndSave() {
        // 校验考试名称
        guard !examName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "请输入考试名称"
            showValidationError = true
            return
        }
        
        // 校验分数输入
        guard let current = Double(currentScore), let target = Double(targetScore) else {
            errorMessage = "请输入有效的分数"
            showValidationError = true
            return
        }
        
        // 校验目标分数不能低于当前分数
        guard target > current else {
            errorMessage = "目标分数必须高于当前分数"
            showValidationError = true
            return
        }
        
        // 校验考试日期不能是过去
        guard examDate > Date() else {
            errorMessage = "考试日期不能是过去的时间"
            showValidationError = true
            return
        }
        
        // 创建一个默认的考试科目（用于简化创建）
        let defaultExam = ExamSubject(
            id: "custom_exam",
            name: examName,
            category: .other,
            minScore: 0,
            maxScore: max(current, target) * 1.5,
            scoreStep: 1,
            unit: "分"
        )
        
        let scoreSetting = ExamPlan.ScoreSetting(
            currentScore: current,
            targetScore: target
        )
        
        // 创建并保存计划
        let plan = ExamPlan(
            selectedExams: [defaultExam],
            examDate: examDate,
            scoreSettings: [defaultExam.id: scoreSetting],
            studyLevel: .intermediate,
            dailyAvailableHours: 3.0
        )
        
        viewModel.savePlan(plan)
        dismiss()
    }
}

#Preview {
    CreatePlanView(viewModel: ExamPlanViewModel())
}
