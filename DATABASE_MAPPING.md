# 数据库与 SwiftUI 模型映射文档

本文档说明 SwiftUI 应用的数据模型如何映射到数据库表结构。

## 📊 数据模型映射表

### 1. ExamPlan ↔ exam_plans + exam_plan_scores

**SwiftUI 模型**:
```swift
struct ExamPlan: Codable {
    var id: UUID
    var selectedExams: [ExamSubject]
    var examDate: Date
    var scoreSettings: [String: ScoreSetting]  // key: examId
    var studyLevel: StudyLevel
    var dailyAvailableHours: Double
    var createdAt: Date
}
```

**数据库映射**:

| SwiftUI 字段 | 数据库表/字段 | 说明 |
|-------------|--------------|------|
| `id` | `exam_plans.id` | UUID |
| `selectedExams` | `exam_plans.selected_exams` | JSONB，存储完整 ExamSubject 数组 |
| `examDate` | `exam_plans.exam_date` | DATE |
| `scoreSettings` | `exam_plan_scores` 表 | 每行一个考试的分数设定 |
| `studyLevel` | `exam_plans.study_level` | VARCHAR(50): 'beginner', 'intermediate', 'advanced' |
| `dailyAvailableHours` | `exam_plans.daily_available_hours` | DECIMAL(3,1) |
| `createdAt` | `exam_plans.created_at` | TIMESTAMP |

**exam_plan_scores 表结构**:
```sql
CREATE TABLE exam_plan_scores (
  id UUID PRIMARY KEY,
  plan_id UUID REFERENCES exam_plans(id),
  exam_subject_id VARCHAR(100),  -- 对应 ExamSubject.id
  current_score DECIMAL(5,1),
  target_score DECIMAL(5,1),
  UNIQUE(plan_id, exam_subject_id)
);
```

### 2. StudySchedule ↔ study_schedules + study_phases

**SwiftUI 模型**:
```swift
struct StudySchedule: Codable {
    var id: UUID
    var planId: UUID
    var phases: [PhaseSchedule]
    
    struct PhaseSchedule: Codable {
        var id: UUID
        var phase: StudyPhase  // .foundation, .breakthrough, .sprint
        var startDate: Date
        var endDate: Date
        var dailyTasks: [String]
    }
}
```

**数据库映射**:

| SwiftUI 字段 | 数据库表/字段 | 说明 |
|-------------|--------------|------|
| `id` | `study_schedules.id` | UUID |
| `planId` | `study_schedules.plan_id` | UUID, 外键关联 exam_plans |
| `phases` | `study_phases` 表 | 每行一个阶段 |
| `phases[].phase` | `study_phases.phase_type` | VARCHAR(50): 'foundation', 'breakthrough', 'sprint' |
| `phases[].startDate` | `study_phases.start_date` | DATE |
| `phases[].endDate` | `study_phases.end_date` | DATE |
| `phases[].dailyTasks` | `study_phases.daily_tasks` | TEXT[] 数组 |

### 3. DailyCheckIn ↔ check_ins

**SwiftUI 模型**:
```swift
struct DailyCheckIn: Codable {
    var id: UUID
    var planId: UUID
    var date: Date
    var studyHours: Double
    var completedTasks: [String]
    var notes: String
    var mood: StudyMood?  // .great, .good, .normal, .tired
}
```

**数据库映射**:

| SwiftUI 字段 | 数据库表/字段 | 说明 |
|-------------|--------------|------|
| `id` | `check_ins.id` | UUID |
| `planId` | `check_ins.plan_id` | UUID, 外键关联 exam_plans |
| `date` | `check_ins.check_in_date` | DATE |
| `studyHours` | `check_ins.study_hours` | DECIMAL(3,1) |
| `completedTasks` | `check_ins.completed_tasks` | TEXT[] 数组 |
| `notes` | `check_ins.notes` | TEXT |
| `mood` | `check_ins.mood` | VARCHAR(50): 'great', 'good', 'normal', 'tired' |

## 🔄 数据转换示例

### 读取：数据库 → SwiftUI

```swift
// 从 API 获取数据并转换为 SwiftUI 模型
func fetchExamPlan(planId: UUID) async throws -> ExamPlan {
    // 1. 获取计划基本信息
    let planResponse = try await api.get("/api/plans/\(planId)")
    
    // 2. 获取分数设定
    let scoresResponse = try await api.get("/api/plans/\(planId)/scores")
    
    // 3. 解析 selectedExams (JSONB)
    let selectedExams = try JSONDecoder().decode([ExamSubject].self, 
                                                  from: planResponse.selected_exams)
    
    // 4. 构建 scoreSettings 字典
    var scoreSettings: [String: ExamPlan.ScoreSetting] = [:]
    for score in scoresResponse {
        scoreSettings[score.exam_subject_id] = ExamPlan.ScoreSetting(
            currentScore: score.current_score,
            targetScore: score.target_score
        )
    }
    
    // 5. 构建 ExamPlan
    return ExamPlan(
        id: UUID(uuidString: planResponse.id)!,
        selectedExams: selectedExams,
        examDate: ISO8601DateFormatter().date(from: planResponse.exam_date)!,
        scoreSettings: scoreSettings,
        studyLevel: StudyLevel(rawValue: planResponse.study_level)!,
        dailyAvailableHours: planResponse.daily_available_hours,
        createdAt: ISO8601DateFormatter().date(from: planResponse.created_at)!
    )
}
```

### 写入：SwiftUI → 数据库

```swift
// 保存 SwiftUI 模型到数据库
func saveExamPlan(_ plan: ExamPlan) async throws {
    // 1. 保存计划基本信息
    let planData: [String: Any] = [
        "plan_name": plan.displayName,
        "exam_date": ISO8601DateFormatter().string(from: plan.examDate),
        "study_level": plan.studyLevel.rawValue,
        "daily_available_hours": plan.dailyAvailableHours,
        "selected_exams": try JSONEncoder().encode(plan.selectedExams)
    ]
    
    let planResponse = try await api.post("/api/plans", body: planData)
    let planId = planResponse.id
    
    // 2. 保存分数设定（每个考试一条记录）
    for (examId, setting) in plan.scoreSettings {
        let scoreData: [String: Any] = [
            "plan_id": planId,
            "exam_subject_id": examId,
            "current_score": setting.currentScore,
            "target_score": setting.targetScore
        ]
        try await api.post("/api/plans/\(planId)/scores", body: scoreData)
    }
}
```

## 📡 API 端点映射

### 备考计划相关

| SwiftUI 操作 | API 端点 | HTTP 方法 |
|------------|---------|----------|
| 获取所有计划 | `/api/plans` | GET |
| 获取单个计划 | `/api/plans/{id}` | GET |
| 创建计划 | `/api/plans` | POST |
| 更新计划 | `/api/plans/{id}` | PUT |
| 删除计划 | `/api/plans/{id}` | DELETE |
| 获取计划分数 | `/api/plans/{id}/scores` | GET |
| 保存计划分数 | `/api/plans/{id}/scores` | POST |

### 学习计划相关

| SwiftUI 操作 | API 端点 | HTTP 方法 |
|------------|---------|----------|
| 获取学习计划 | `/api/plans/{id}/schedule` | GET |
| 创建学习计划 | `/api/plans/{id}/schedule` | POST |
| 获取阶段列表 | `/api/schedules/{id}/phases` | GET |

### 打卡记录相关

| SwiftUI 操作 | API 端点 | HTTP 方法 |
|------------|---------|----------|
| 获取打卡记录 | `/api/check-ins?plan_id={id}` | GET |
| 创建打卡记录 | `/api/check-ins` | POST |
| 更新打卡记录 | `/api/check-ins/{id}` | PUT |

## 🔍 查询优化建议

### 1. 获取完整计划信息

```sql
-- 一次性获取计划及其所有分数设定
SELECT 
    ep.*,
    json_agg(
        json_build_object(
            'exam_subject_id', eps.exam_subject_id,
            'current_score', eps.current_score,
            'target_score', eps.target_score
        )
    ) as scores
FROM exam_plans ep
LEFT JOIN exam_plan_scores eps ON eps.plan_id = ep.id
WHERE ep.id = $1
GROUP BY ep.id;
```

### 2. 获取计划及其学习计划

```sql
-- 获取计划、学习计划、阶段信息
SELECT 
    ep.*,
    ss.id as schedule_id,
    json_agg(
        json_build_object(
            'id', sp.id,
            'phase', sp.phase_type,
            'phase_name', sp.phase_name,
            'start_date', sp.start_date,
            'end_date', sp.end_date,
            'daily_tasks', sp.daily_tasks
        )
    ) as phases
FROM exam_plans ep
LEFT JOIN study_schedules ss ON ss.plan_id = ep.id
LEFT JOIN study_phases sp ON sp.schedule_id = ss.id
WHERE ep.id = $1
GROUP BY ep.id, ss.id;
```

## ⚠️ 注意事项

1. **数据一致性**: 
   - 删除 `exam_plans` 时，相关的外键记录（scores, schedules, check_ins）会自动删除（CASCADE）
   - 创建计划时必须同时创建分数记录

2. **数组字段**:
   - `selected_exams`: 使用 JSONB 存储完整的 ExamSubject 对象
   - `daily_tasks`, `completed_tasks`: 使用 PostgreSQL TEXT[] 数组

3. **日期格式**:
   - 数据库使用 DATE 类型（无时间）
   - API 传输使用 ISO 8601 字符串: `"2026-12-31"`
   - Swift 使用 `Date` 类型

4. **枚举值**:
   - `StudyLevel`: 'beginner', 'intermediate', 'advanced'
   - `StudyPhase`: 'foundation', 'breakthrough', 'sprint'
   - `StudyMood`: 'great', 'good', 'normal', 'tired'

## 📝 迁移指南

如果需要从旧数据库结构迁移：

1. 运行 `002_update_for_swiftui.sql` 迁移脚本
2. 迁移现有数据：
   - 将 `exam_plans.exam_subjects` 转换为 `exam_plan_scores` 记录
   - 将 `exam_plans` 的阶段字段转换为 `study_schedules` 和 `study_phases` 记录

---

**最后更新**: 2026-01-13
