//
//  MultiStepPlanView.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import SwiftUI
import Combine

/// 多步骤创建计划视图
struct MultiStepPlanView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: ExamPlanViewModel
    
    @State private var currentStep = 1
    @State private var selectedCategory: ExamCategory?
    @State private var selectedExams: Set<ExamSubject> = []
    @State private var scoreSettings: [String: ExamPlan.ScoreSetting] = [:]
    @State private var studyLevel: StudyLevel = .intermediate
    @State private var examDate = Date().addingTimeInterval(86400 * 60) // 默认60天后
    @State private var dailyHours: Double = 3.0
    
    @State private var showValidationError = false
    @State private var errorMessage = ""
    
    private let totalSteps = 5
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // 进度指示器
                ProgressBar(current: currentStep, total: totalSteps)
                    .padding()
                
                // 步骤内容
                ScrollView {
                    VStack(spacing: 20) {
                        switch currentStep {
                        case 1:
                            CategorySelectionView(selectedCategory: $selectedCategory)
                        case 2:
                            SubjectSelectionView(
                                category: selectedCategory ?? .englishProficiency,
                                selectedExams: $selectedExams
                            )
                        case 3:
                            ScoreSettingsView(
                                selectedExams: Array(selectedExams),
                                scoreSettings: $scoreSettings
                            )
                        case 4:
                            BackgroundAnalysisView(studyLevel: $studyLevel)
                        case 5:
                            TimeScheduleView(
                                examDate: $examDate,
                                dailyHours: $dailyHours
                            )
                        default:
                            EmptyView()
                        }
                    }
                    .padding()
                }
                
                // 底部按钮
                HStack(spacing: 16) {
                    if currentStep > 1 {
                        Button(action: { currentStep -= 1 }) {
                            Text("上一步")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }
                    }
                    
                    Button(action: handleNextStep) {
                        Text(currentStep == totalSteps ? "创建计划" : "下一步")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(canProceed ? Color.blue : Color.gray.opacity(0.3))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(!canProceed)
                }
                .padding()
            }
            .navigationTitle("创建学习计划")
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
    
    /// 判断当前步骤是否可继续
    private var canProceed: Bool {
        switch currentStep {
        case 1: return selectedCategory != nil
        case 2: return !selectedExams.isEmpty
        case 3: return validateScoreSettings()
        case 4: return true
        case 5: return examDate > Date() && dailyHours > 0
        default: return false
        }
    }
    
    /// 验证分数设置
    private func validateScoreSettings() -> Bool {
        for exam in selectedExams {
            guard let setting = scoreSettings[exam.id] else { return false }
            if setting.targetScore <= setting.effectiveCurrentScore(for: exam) { return false }
        }
        return true
    }
    
    /// 处理下一步
    private func handleNextStep() {
        if currentStep < totalSteps {
            withAnimation {
                currentStep += 1
            }
        } else {
            createPlan()
        }
    }
    
    /// 创建计划
    private func createPlan() {
        // 最终验证
        guard !selectedExams.isEmpty else {
            errorMessage = "请至少选择一个考试科目"
            showValidationError = true
            return
        }
        
        guard examDate > Date() else {
            errorMessage = "考试日期不能是过去的时间"
            showValidationError = true
            return
        }
        
        // 创建计划
        let plan = ExamPlan(
            selectedExams: Array(selectedExams),
            examDate: examDate,
            scoreSettings: scoreSettings,
            studyLevel: studyLevel,
            dailyAvailableHours: dailyHours
        )
        
        viewModel.savePlan(plan)
        dismiss()
    }
}

// MARK: - Step 1: 考试分类选择

struct CategorySelectionView: View {
    @Binding var selectedCategory: ExamCategory?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("选择考试分类")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("请选择你要备考的考试类型")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(ExamCategory.allCases, id: \.self) { category in
                    CategoryCard(
                        category: category,
                        isSelected: selectedCategory == category,
                        action: { selectedCategory = category }
                    )
                }
            }
        }
    }
}

struct CategoryCard: View {
    let category: ExamCategory
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: category.icon)
                    .font(.system(size: 32))
                    .foregroundColor(isSelected ? .white : .blue)
                
                Text(category.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? .white : .primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .padding()
            .background(isSelected ? Color.blue : Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
    }
}

// MARK: - Step 2: 科目选择

struct SubjectSelectionView: View {
    let category: ExamCategory
    @Binding var selectedExams: Set<ExamSubject>
    
    private var availableExams: [ExamSubject] {
        ExamDatabase.getExams(for: category)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("选择具体科目")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("可以选择多个科目同时备考")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            if !selectedExams.isEmpty {
                HStack {
                    Text("已选择 \(selectedExams.count) 门")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                    Spacer()
                    Button("清空") {
                        selectedExams.removeAll()
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }
            
            ForEach(availableExams) { exam in
                SubjectRow(
                    exam: exam,
                    isSelected: selectedExams.contains(exam),
                    action: {
                        if selectedExams.contains(exam) {
                            selectedExams.remove(exam)
                        } else {
                            selectedExams.insert(exam)
                        }
                    }
                )
            }
        }
    }
}

struct SubjectRow: View {
    let exam: ExamSubject
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exam.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("分数范围: \(exam.formatScore(exam.minScore)) - \(exam.formatScore(exam.maxScore)) \(exam.unit)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
    }
}

// MARK: - Step 3: 分数设置

struct ScoreSettingsView: View {
    let selectedExams: [ExamSubject]
    @Binding var scoreSettings: [String: ExamPlan.ScoreSetting]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("设置目标分数")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("为每个科目设定当前分数和目标分数")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            ForEach(selectedExams) { exam in
                ScoreSettingCard(
                    exam: exam,
                    setting: Binding(
                        get: {
                            scoreSettings[exam.id] ?? ExamPlan.ScoreSetting(
                                currentScore: exam.minScore,
                                targetScore: exam.maxScore
                            )
                        },
                        set: { scoreSettings[exam.id] = $0 }
                    )
                )
            }
        }
    }
}

struct ScoreSettingCard: View {
    let exam: ExamSubject
    @Binding var setting: ExamPlan.ScoreSetting
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(exam.name)
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 12) {
                Toggle("尚未参加过考试", isOn: Binding(
                    get: { !setting.hasTakenExam },
                    set: { setting.hasTakenExam = !$0 }
                ))
                .toggleStyle(SwitchToggleStyle(tint: .blue))

                if !setting.hasTakenExam {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("词汇量粗估")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Picker("词汇量", selection: Binding(
                            get: { setting.vocabEstimate ?? .vocab4000 },
                            set: { setting.vocabEstimate = $0 }
                        )) {
                            ForEach(VocabEstimate.allCases, id: \.self) { item in
                                Text(item.rawValue).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("自我评估")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Picker("自我评估", selection: Binding(
                            get: { setting.selfAssessment ?? .newbie },
                            set: { setting.selfAssessment = $0 }
                        )) {
                            ForEach(SelfAssessmentLevel.allCases, id: \.self) { item in
                                Text(item.rawValue).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                // 当前分数
                if setting.hasTakenExam {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("当前分数")
                                .font(.subheadline)
                            Spacer()
                            Text("\(exam.formatScore(setting.currentScore)) \(exam.unit)")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                        }
                        
                        Slider(
                            value: $setting.currentScore,
                            in: exam.minScore...exam.maxScore,
                            step: exam.scoreStep
                        )
                        .accentColor(.blue)
                    }
                } else {
                    HStack {
                        Text("当前分数")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("未参加")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                    }
                }
                
                Divider()
                
                // 目标分数
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("目标分数")
                            .font(.subheadline)
                        Spacer()
                        Text("\(exam.formatScore(setting.targetScore)) \(exam.unit)")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                    }
                    
                    Slider(
                        value: $setting.targetScore,
                        in: exam.minScore...exam.maxScore,
                        step: exam.scoreStep
                    )
                    .accentColor(.orange)
                }
                
                // 分差显示
                let effectiveCurrent = setting.effectiveCurrentScore(for: exam)
                if setting.targetScore > effectiveCurrent {
                    HStack {
                        Image(systemName: "arrow.up.circle.fill")
                            .foregroundColor(.green)
                        Text("需提高 \(exam.formatScore(setting.targetScore - effectiveCurrent)) \(exam.unit)")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    }
                    .padding(.vertical, 4)
                } else if setting.targetScore <= effectiveCurrent {
                    Text("⚠️ 目标分数必须高于当前分数")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
    }
}

// MARK: - Step 4: 背景分析

struct BackgroundAnalysisView: View {
    @Binding var studyLevel: StudyLevel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("评估你的基础")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("根据你的基础水平，我们会调整学习计划的强度")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            ForEach(StudyLevel.allCases, id: \.self) { level in
                LevelCard(
                    level: level,
                    isSelected: studyLevel == level,
                    action: { studyLevel = level }
                )
            }
        }
    }
}

struct LevelCard: View {
    let level: StudyLevel
    let isSelected: Bool
    let action: () -> Void
    
    private var description: String {
        switch level {
        case .beginner: return "从零开始，需要系统性学习"
        case .intermediate: return "有基础知识，需要提升和巩固"
        case .advanced: return "基础扎实，冲刺高分"
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text(level.rawValue)
                        .font(.headline)
                        .foregroundColor(isSelected ? .white : .primary)
                    
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .white : .gray)
            }
            .padding()
            .background(isSelected ? Color.blue : Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        }
    }
}

// MARK: - Step 5: 时间规划

struct TimeScheduleView: View {
    @Binding var examDate: Date
    @Binding var dailyHours: Double
    
    private var daysRemaining: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let examDay = calendar.startOfDay(for: examDate)
        let components = calendar.dateComponents([.day], from: today, to: examDay)
        return max(0, components.day ?? 0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("时间规划")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("设置考试日期和每日可投入的学习时间")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 考试日期
            VStack(alignment: .leading, spacing: 12) {
                Label("考试日期", systemImage: "calendar")
                    .font(.headline)
                
                DatePicker(
                    "",
                    selection: $examDate,
                    in: Date()...,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                
                if daysRemaining > 0 {
                    HStack {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.blue)
                        Text("还有 \(daysRemaining) 天")
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                }
            }
            
            Divider()
            
            // 每日学习时长
            VStack(alignment: .leading, spacing: 12) {
                Label("每日可投入时间", systemImage: "timer")
                    .font(.headline)
                
                VStack(spacing: 8) {
                    HStack {
                        Text(String(format: "%.1f 小时/天", dailyHours))
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                        Spacer()
                    }
                    
                    Slider(value: $dailyHours, in: 0.5...12, step: 0.5)
                        .accentColor(.orange)
                    
                    HStack {
                        Text("0.5h")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("12h")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
                
                // 总学习时长预估
                if daysRemaining > 0 {
                    HStack {
                        Image(systemName: "sum")
                            .foregroundColor(.green)
                        Text("预计总学时: \(String(format: "%.0f", dailyHours * Double(daysRemaining))) 小时")
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(12)
                }
            }
        }
    }
}

// MARK: - 进度条

struct ProgressBar: View {
    let current: Int
    let total: Int
    
    var progress: Double {
        Double(current) / Double(total)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("步骤 \(current) / \(total)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                        .cornerRadius(4)
                    
                    Rectangle()
                        .fill(Color.blue)
                        .frame(width: geometry.size.width * progress, height: 8)
                        .cornerRadius(4)
                        .animation(.spring(), value: progress)
                }
            }
            .frame(height: 8)
        }
    }
}

#Preview {
    MultiStepPlanView(viewModel: ExamPlanViewModel())
}
