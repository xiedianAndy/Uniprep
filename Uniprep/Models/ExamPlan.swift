//
//  ExamPlan.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import Foundation

/// 学习基础水平
enum StudyLevel: String, Codable, CaseIterable {
    case beginner = "零基础"
    case intermediate = "有一定基础"
    case advanced = "冲刺高分"
    
    /// 时间系数（不同基础需要不同的准备时间）
    var timeMultiplier: Double {
        switch self {
        case .beginner: return 1.5
        case .intermediate: return 1.0
        case .advanced: return 0.7
        }
    }
}

/// 词汇量粗估（仅用于未参加过考试的替代评估）
enum VocabEstimate: String, Codable, CaseIterable {
    case vocab4000 = "4000左右"
    case vocab6000 = "6000左右"
    case vocab8000 = "8000以上"
}

/// 自我评估等级（未参加考试时的替代方案）
enum SelfAssessmentLevel: String, Codable, CaseIterable {
    case newbie = "小白"
    case someBasics = "有一定基础"
    case almostPro = "准大神"
}

/// 学习阶段
enum StudyPhase: String, Codable {
    case foundation = "基础扫盲"
    case breakthrough = "专题突破"
    case sprint = "模考冲刺"
    
    var icon: String {
        switch self {
        case .foundation: return "book"
        case .breakthrough: return "chart.line.uptrend.xyaxis"
        case .sprint: return "flag.checkered"
        }
    }
    
    var color: String {
        switch self {
        case .foundation: return "blue"
        case .breakthrough: return "orange"
        case .sprint: return "red"
        }
    }
    
    /// 阶段占比
    var percentage: Double {
        switch self {
        case .foundation: return 0.40  // 40%
        case .breakthrough: return 0.35  // 35%
        case .sprint: return 0.25  // 25%
        }
    }
}

/// 考试计划数据模型（支持多个考试）
struct ExamPlan: Codable, Identifiable {
    var id = UUID()
    var selectedExams: [ExamSubject] // 选中的考试科目
    var examDate: Date // 考试日期
    var scoreSettings: [String: ScoreSetting] // 每个考试的分数设定 (key: examId)
    var studyLevel: StudyLevel // 当前学习水平
    var dailyAvailableHours: Double // 每日可投入小时数
    var createdAt: Date = Date()
    
    /// 分数设定
    struct ScoreSetting: Codable {
        var currentScore: Double
        var targetScore: Double
        var hasTakenExam: Bool = true
        var vocabEstimate: VocabEstimate?
        var selfAssessment: SelfAssessmentLevel?

        /// 未参加考试时，基于粗估映射一个“等效当前分”
        func effectiveCurrentScore(for exam: ExamSubject) -> Double {
            guard !hasTakenExam else { return currentScore }

            let range = exam.maxScore - exam.minScore
            let base: Double

            // 优先使用词汇量（若有）
            if let vocabEstimate {
                switch vocabEstimate {
                case .vocab4000:
                    base = exam.minScore + range * 0.35
                case .vocab6000:
                    base = exam.minScore + range * 0.5
                case .vocab8000:
                    base = exam.minScore + range * 0.65
                }
            } else if let selfAssessment {
                switch selfAssessment {
                case .newbie:
                    base = exam.minScore + range * 0.25
                case .someBasics:
                    base = exam.minScore + range * 0.45
                case .almostPro:
                    base = exam.minScore + range * 0.65
                }
            } else {
                base = exam.minScore + range * 0.4
            }

            return max(exam.minScore, min(exam.maxScore, base))
        }
    }
    
    /// 计算剩余天数
    var daysRemaining: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let examDay = calendar.startOfDay(for: examDate)
        let components = calendar.dateComponents([.day], from: today, to: examDay)
        return max(0, components.day ?? 0)
    }
    
    /// 计算总分差（加权平均）
    var totalScoreGap: Double {
        var totalGap = 0.0
        for exam in selectedExams {
            if let setting = scoreSettings[exam.id] {
                // 标准化分差（转换为百分比）
                let current = setting.effectiveCurrentScore(for: exam)
                let normalizedGap = (setting.targetScore - current) / (exam.maxScore - exam.minScore)
                totalGap += normalizedGap
            }
        }
        return totalGap / Double(selectedExams.count)
    }
    
    /// 计算每日建议学习时长（小时）
    /// 算法：考虑多个因素：分差、剩余天数、基础水平、考试数量
    var dailyStudyHours: Double {
        guard daysRemaining > 0 else { return 0 }
        
        // 基础学时计算：标准化分差 × 100 × 时间系数
        let baseHours = totalScoreGap * 100 * studyLevel.timeMultiplier
        
        // 考试数量系数
        let examCountMultiplier = 1.0 + Double(selectedExams.count - 1) * 0.3
        
        // 总学时需求
        let totalHoursNeeded = baseHours * examCountMultiplier
        
        // 每日建议学时
        let recommended = totalHoursNeeded / Double(daysRemaining)
        
        // 不超过用户可投入时间
        return min(recommended, dailyAvailableHours)
    }
    
    /// 获取主考试名称（用于显示）
    var displayName: String {
        if selectedExams.count == 1 {
            return selectedExams[0].name
        } else {
            return "\(selectedExams[0].name) 等 \(selectedExams.count) 门"
        }
    }
}

/// 学习计划（三阶段划分）
struct StudySchedule: Codable, Identifiable {
    var id = UUID()
    var planId: UUID // 关联的 ExamPlan
    var phases: [PhaseSchedule]
    
    struct PhaseSchedule: Codable, Identifiable {
        var id = UUID()
        var phase: StudyPhase
        var startDate: Date
        var endDate: Date
        var dailyTasks: [String] // 每日任务描述
        
        var daysCount: Int {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.day], from: startDate, to: endDate)
            return max(1, (components.day ?? 0) + 1)
        }
    }
}

/// 每日打卡记录
struct DailyCheckIn: Codable, Identifiable {
    var id = UUID()
    var planId: UUID // 关联的 ExamPlan
    var date: Date
    var studyHours: Double // 实际学习时长
    var completedTasks: [String] // 完成的任务
    var notes: String // 学习笔记
    var mood: StudyMood? // 学习状态
    
    enum StudyMood: String, Codable {
        case great = "状态极佳"
        case good = "还不错"
        case normal = "一般"
        case tired = "有点累"
    }
    
    /// 获取日期字符串（用于显示）
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

/// 计划生成器
struct PlanGenerator {
    
    /// 生成三阶段学习计划
    static func generateSchedule(for plan: ExamPlan) -> StudySchedule {
        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: Date())
        let totalDays = plan.daysRemaining
        
        // 计算三个阶段的天数
        let foundationDays = Int(Double(totalDays) * StudyPhase.foundation.percentage)
        let breakthroughDays = Int(Double(totalDays) * StudyPhase.breakthrough.percentage)
        // sprintDays 当前不需要单独使用；冲刺阶段结束日直接取 examDate
        // let sprintDays = totalDays - foundationDays - breakthroughDays
        
        // 阶段 1: 基础扫盲
        let foundationEnd = calendar.date(byAdding: .day, value: foundationDays - 1, to: startDate)!
        let foundationPhase = StudySchedule.PhaseSchedule(
            phase: .foundation,
            startDate: startDate,
            endDate: foundationEnd,
            dailyTasks: generateFoundationTasks(for: plan)
        )
        
        // 阶段 2: 专题突破
        let breakthroughStart = calendar.date(byAdding: .day, value: 1, to: foundationEnd)!
        let breakthroughEnd = calendar.date(byAdding: .day, value: breakthroughDays - 1, to: breakthroughStart)!
        let breakthroughPhase = StudySchedule.PhaseSchedule(
            phase: .breakthrough,
            startDate: breakthroughStart,
            endDate: breakthroughEnd,
            dailyTasks: generateBreakthroughTasks(for: plan)
        )
        
        // 阶段 3: 模考冲刺
        let sprintStart = calendar.date(byAdding: .day, value: 1, to: breakthroughEnd)!
        let sprintEnd = plan.examDate
        let sprintPhase = StudySchedule.PhaseSchedule(
            phase: .sprint,
            startDate: sprintStart,
            endDate: sprintEnd,
            dailyTasks: generateSprintTasks(for: plan)
        )
        
        return StudySchedule(
            planId: plan.id,
            phases: [foundationPhase, breakthroughPhase, sprintPhase]
        )
    }
    
    /// 生成基础扫盲阶段任务
    private static func generateFoundationTasks(for plan: ExamPlan) -> [String] {
        var tasks: [String] = []
        
        for exam in plan.selectedExams {
            switch exam.category {
            case .englishProficiency:
                tasks.append("每日背诵 50 个核心词汇")
                tasks.append("完成 1 篇阅读理解基础训练")
                tasks.append("听力基础练习 30 分钟")
                
            case .usUndergrad:
                tasks.append("数学基础知识点梳理")
                tasks.append("阅读基础题型训练")
                tasks.append("复习语法规则")
                
            case .ap:
                tasks.append("学习 \(exam.name) 核心概念")
                tasks.append("完成教材基础章节阅读")
                tasks.append("整理知识框架笔记")
                
            default:
                tasks.append("学习 \(exam.name) 基础知识")
                tasks.append("完成基础练习题")
            }
        }
        
        return Array(Set(tasks)) // 去重
    }
    
    /// 生成专题突破阶段任务
    private static func generateBreakthroughTasks(for plan: ExamPlan) -> [String] {
        var tasks: [String] = []
        
        for exam in plan.selectedExams {
            tasks.append("\(exam.name) - 攻克难点专题")
            tasks.append("\(exam.name) - 刷历年真题")
            tasks.append("\(exam.name) - 错题整理与复习")
        }
        
        return tasks
    }
    
    /// 生成模考冲刺阶段任务
    private static func generateSprintTasks(for plan: ExamPlan) -> [String] {
        var tasks: [String] = []
        
        for exam in plan.selectedExams {
            tasks.append("\(exam.name) - 完整模拟考试")
            tasks.append("\(exam.name) - 查漏补缺")
            tasks.append("\(exam.name) - 考前冲刺复习")
        }
        
        tasks.append("调整作息，保持最佳状态")
        tasks.append("回顾错题本和笔记")
        
        return tasks
    }
    
    /// 获取当前阶段
    static func getCurrentPhase(from schedule: StudySchedule) -> StudySchedule.PhaseSchedule? {
        let today = Calendar.current.startOfDay(for: Date())
        return schedule.phases.first { phase in
            phase.startDate <= today && today <= phase.endDate
        }
    }
}
