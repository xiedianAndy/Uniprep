-- ============================================================
-- 数据库结构调整：适配 SwiftUI 应用的数据模型
-- ============================================================

-- 1. 创建考试分数关联表（支持多考试，每个考试独立的分数设定）
CREATE TABLE IF NOT EXISTS exam_plan_scores (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  plan_id UUID NOT NULL REFERENCES exam_plans(id) ON DELETE CASCADE,
  exam_subject_id VARCHAR(100) NOT NULL, -- ExamSubject.id
  current_score DECIMAL(5,1) NOT NULL,
  target_score DECIMAL(5,1) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(plan_id, exam_subject_id)
);

-- 2. 创建学习计划表（独立存储三阶段计划）
CREATE TABLE IF NOT EXISTS study_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  plan_id UUID NOT NULL REFERENCES exam_plans(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(plan_id)
);

-- 3. 创建学习阶段表（存储三个阶段信息）
CREATE TABLE IF NOT EXISTS study_phases (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  schedule_id UUID NOT NULL REFERENCES study_schedules(id) ON DELETE CASCADE,
  phase_type VARCHAR(50) NOT NULL, -- 'foundation', 'breakthrough', 'sprint'
  phase_name VARCHAR(100) NOT NULL, -- '基础扫盲', '专题突破', '模考冲刺'
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  daily_tasks TEXT[] DEFAULT ARRAY[]::TEXT[], -- 每日任务列表
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. 更新 exam_plans 表结构（移除单一分数字段，改为支持多考试）
-- 注意：保留原有字段以兼容现有数据，新应用使用 exam_plan_scores 表

-- 添加新字段支持 SwiftUI 模型
ALTER TABLE exam_plans 
ADD COLUMN IF NOT EXISTS selected_exams JSONB, -- 存储完整的 ExamSubject 信息
ADD COLUMN IF NOT EXISTS daily_available_hours DECIMAL(3,1); -- 对应 dailyAvailableHours

-- 5. 更新 check_ins 表（确保支持 completed_tasks 数组）
-- 已有 completed_tasks TEXT[]，无需修改

-- 6. 创建索引
CREATE INDEX IF NOT EXISTS idx_exam_plan_scores_plan_id ON exam_plan_scores(plan_id);
CREATE INDEX IF NOT EXISTS idx_exam_plan_scores_exam_id ON exam_plan_scores(exam_subject_id);
CREATE INDEX IF NOT EXISTS idx_study_schedules_plan_id ON study_schedules(plan_id);
CREATE INDEX IF NOT EXISTS idx_study_phases_schedule_id ON study_phases(schedule_id);
CREATE INDEX IF NOT EXISTS idx_study_phases_dates ON study_phases(start_date, end_date);

-- 7. 为新增表创建触发器
CREATE TRIGGER update_exam_plan_scores_updated_at BEFORE UPDATE ON exam_plan_scores
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_study_schedules_updated_at BEFORE UPDATE ON study_schedules
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_study_phases_updated_at BEFORE UPDATE ON study_phases
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- 8. 数据迁移函数：将旧的单一分数迁移到新的 exam_plan_scores 表
-- （仅用于迁移现有数据，新应用不需要）

-- ============================================================
-- 数据兼容性说明：
-- 
-- 1. exam_plans 表保留原有字段（current_score, target_score, exam_type, exam_subjects）
--    以兼容现有 API，但 SwiftUI 应用应使用 exam_plan_scores 表
-- 
-- 2. SwiftUI 应用数据映射：
--    - ExamPlan.selectedExams -> exam_plans.selected_exams (JSONB) + exam_plan_scores
--    - ExamPlan.scoreSettings -> exam_plan_scores 表（每行一个考试）
--    - StudySchedule -> study_schedules + study_phases 表
--    - DailyCheckIn -> check_ins 表（已兼容）
-- 
-- 3. API 层需要同时支持两种格式：
--    - Web 端：使用扁平化结构（单一分数）
--    - iOS 端：使用嵌套结构（多考试分数）
-- ============================================================
