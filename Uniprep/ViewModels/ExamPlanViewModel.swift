//
//  ExamPlanViewModel.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import Foundation
import SwiftUI
import Combine

/// 考试计划状态管理
class ExamPlanViewModel: ObservableObject {
    @Published var plans: [ExamPlan] = []
    @Published var selectedPlanId: UUID?
    @Published var currentSchedule: StudySchedule?
    @Published var checkInHistory: [DailyCheckIn] = []
    @Published var showSuccessToast = false
    @Published var toastMessage = ""
    
    private let plansKey = "examPlans_v3"
    private let schedulesKey = "studySchedules_v3"
    private let selectedPlanKey = "selectedPlanId_v3"
    private let checkInsKey = "checkInHistory_v2"
    private let taskCompletionKey = "taskCompletion_v1"

    private var schedulesByPlanId: [String: StudySchedule] = [:]
    private var taskCompletion: [String: [String]] = [:]
    
    init() {
        loadData()
    }
    
    // MARK: - 数据持久化
    
    /// 从 UserDefaults 加载数据
    func loadData() {
        if let plansData = UserDefaults.standard.data(forKey: plansKey),
           let decodedPlans = try? JSONDecoder().decode([ExamPlan].self, from: plansData) {
            plans = decodedPlans
        }

        if let scheduleData = UserDefaults.standard.data(forKey: schedulesKey),
           let decoded = try? JSONDecoder().decode([String: StudySchedule].self, from: scheduleData) {
            schedulesByPlanId = decoded
        }

        if let selectedIdString = UserDefaults.standard.string(forKey: selectedPlanKey),
           let selectedId = UUID(uuidString: selectedIdString) {
            selectedPlanId = selectedId
        } else {
            selectedPlanId = plans.first?.id
        }

        if let selectedId = selectedPlanId {
            currentSchedule = schedulesByPlanId[selectedId.uuidString]
        }
        
        // 加载打卡记录
        if let checkInsData = UserDefaults.standard.data(forKey: checkInsKey),
           let checkIns = try? JSONDecoder().decode([DailyCheckIn].self, from: checkInsData) {
            checkInHistory = checkIns
        }

        if let taskData = UserDefaults.standard.data(forKey: taskCompletionKey),
           let decoded = try? JSONDecoder().decode([String: [String]].self, from: taskData) {
            taskCompletion = decoded
        }
    }
    
    /// 保存考试计划
    func savePlan(_ plan: ExamPlan) {
        if let index = plans.firstIndex(where: { $0.id == plan.id }) {
            plans[index] = plan
        } else {
            plans.append(plan)
        }
        selectedPlanId = plan.id
        savePlans()
        
        // 自动生成学习计划
        let schedule = PlanGenerator.generateSchedule(for: plan)
        currentSchedule = schedule
        schedulesByPlanId[plan.id.uuidString] = schedule
        saveSchedules()
        
        showToast("✨ 计划创建成功！已为你生成智能学习计划")
    }
    
    /// 保存打卡记录
    func saveCheckIn(_ checkIn: DailyCheckIn) {
        // 过滤重复日期的打卡
        let calendar = Calendar.current
        checkInHistory.removeAll { existingCheckIn in
            calendar.isDate(existingCheckIn.date, inSameDayAs: checkIn.date)
        }
        
        checkInHistory.append(checkIn)
        checkInHistory.sort { $0.date > $1.date } // 按日期降序排序
        
        saveCheckIns()
        showToast("✅ 打卡成功！坚持就是胜利 💪")
    }
    
    /// 删除考试计划
    func deletePlan(_ planId: UUID) {
        plans.removeAll { $0.id == planId }
        schedulesByPlanId.removeValue(forKey: planId.uuidString)
        checkInHistory.removeAll { $0.planId == planId }

        if selectedPlanId == planId {
            selectedPlanId = plans.first?.id
        }

        currentSchedule = selectedPlanId.flatMap { schedulesByPlanId[$0.uuidString] }
        savePlans()
        saveSchedules()
        saveCheckIns()
        showToast("🗑️ 计划已删除")
    }

    /// 选择当前计划
    func selectPlan(_ planId: UUID) {
        selectedPlanId = planId
        UserDefaults.standard.set(planId.uuidString, forKey: selectedPlanKey)
        currentSchedule = schedulesByPlanId[planId.uuidString]
    }
    
    // MARK: - 业务逻辑
    
    /// 获取今日是否已打卡
    func hasTodayCheckIn() -> Bool {
        guard let plan = currentPlan else { return false }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return checkInHistory.contains { 
            $0.planId == plan.id && calendar.isDate($0.date, inSameDayAs: today) 
        }
    }
    
    /// 获取当前计划的打卡记录
    func getCheckInsForCurrentPlan() -> [DailyCheckIn] {
        guard let plan = currentPlan else { return [] }
        return checkInHistory.filter { $0.planId == plan.id }
    }
    
    /// 计算总学习时长
    func totalStudyHours() -> Double {
        return getCheckInsForCurrentPlan().reduce(0) { $0 + $1.studyHours }
    }
    
    /// 计算完成率（已打卡天数 / 总天数）
    func completionRate() -> Double {
        guard let plan = currentPlan else { return 0 }
        let totalDays = max(1, Calendar.current.dateComponents([.day], from: plan.createdAt, to: plan.examDate).day ?? 1)
        let checkedDays = getCheckInsForCurrentPlan().count
        return min(1.0, Double(checkedDays) / Double(totalDays))
    }
    
    /// 获取当前学习阶段
    func getCurrentPhase() -> StudySchedule.PhaseSchedule? {
        guard let schedule = currentSchedule else { return nil }
        return PlanGenerator.getCurrentPhase(from: schedule)
    }
    
    /// 获取阶段进度（当前阶段已完成天数 / 总天数）
    func getPhaseProgress(for phase: StudySchedule.PhaseSchedule) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // 如果还没到这个阶段
        if today < phase.startDate {
            return 0.0
        }
        
        // 如果已经过了这个阶段
        if today > phase.endDate {
            return 1.0
        }
        
        // 计算当前阶段的进度
        let totalDays = phase.daysCount
        let elapsedDays = calendar.dateComponents([.day], from: phase.startDate, to: today).day ?? 0
        return min(1.0, Double(elapsedDays + 1) / Double(totalDays))
    }
    
    /// 获取今日任务
    func getTodayTasks() -> [String] {
        guard let phase = getCurrentPhase() else { return [] }
        return phase.dailyTasks
    }

    /// 任务完成状态
    func isTaskCompleted(_ task: String) -> Bool {
        guard let plan = currentPlan else { return false }
        let key = taskCompletionKeyFor(planId: plan.id, date: Date())
        let set = Set(taskCompletion[key] ?? [])
        return set.contains(task)
    }

    /// 切换任务完成状态
    func toggleTaskCompletion(_ task: String) {
        guard let plan = currentPlan else { return }
        let key = taskCompletionKeyFor(planId: plan.id, date: Date())
        var set = Set(taskCompletion[key] ?? [])
        if set.contains(task) {
            set.remove(task)
        } else {
            set.insert(task)
        }
        taskCompletion[key] = Array(set)
        saveTaskCompletion()
    }

    /// 今日任务完成率
    func todayTaskCompletionRate() -> Double {
        let tasks = getTodayTasks()
        guard !tasks.isEmpty else { return 0 }
        let completed = tasks.filter { isTaskCompleted($0) }.count
        return Double(completed) / Double(tasks.count)
    }

    /// 当前计划（只读）
    var currentPlan: ExamPlan? {
        guard let selectedPlanId = selectedPlanId else { return plans.first }
        return plans.first { $0.id == selectedPlanId } ?? plans.first
    }

    // MARK: - Private Helpers

    private func savePlans() {
        if let encoded = try? JSONEncoder().encode(plans) {
            UserDefaults.standard.set(encoded, forKey: plansKey)
        }
        if let selectedId = selectedPlanId {
            UserDefaults.standard.set(selectedId.uuidString, forKey: selectedPlanKey)
        }
    }

    private func saveSchedules() {
        if let encoded = try? JSONEncoder().encode(schedulesByPlanId) {
            UserDefaults.standard.set(encoded, forKey: schedulesKey)
        }
    }

    private func saveCheckIns() {
        if let encoded = try? JSONEncoder().encode(checkInHistory) {
            UserDefaults.standard.set(encoded, forKey: checkInsKey)
        }
    }

    private func saveTaskCompletion() {
        if let encoded = try? JSONEncoder().encode(taskCompletion) {
            UserDefaults.standard.set(encoded, forKey: taskCompletionKey)
        }
    }

    private func taskCompletionKeyFor(planId: UUID, date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "\(planId.uuidString)_\(formatter.string(from: date))"
    }
    
    /// 显示提示信息
    private func showToast(_ message: String) {
        toastMessage = message
        showSuccessToast = true
        
        // 3秒后自动隐藏
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            self.showSuccessToast = false
        }
    }
}
