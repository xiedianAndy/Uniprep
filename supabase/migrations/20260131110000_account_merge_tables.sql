-- 账号合并所需表结构（若不存在则创建）
-- 错误 "Could not find the table 'public.exam_plans'" 时执行此迁移
-- 执行位置：Supabase Dashboard → SQL Editor

-- 1. exam_plans（考试计划）
CREATE TABLE IF NOT EXISTS public.exam_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    selected_exams JSONB DEFAULT '[]',
    exam_date DATE NOT NULL,
    study_level TEXT DEFAULT 'intermediate',
    daily_available_hours DECIMAL(3,1) DEFAULT 4,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.exam_plans ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own exam_plans" ON public.exam_plans
    FOR ALL TO authenticated USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_exam_plans_user_id ON public.exam_plans(user_id);

-- 2. check_ins（打卡记录）
CREATE TABLE IF NOT EXISTS public.check_ins (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    plan_id UUID,
    check_in_date DATE NOT NULL,
    study_hours DECIMAL(3,1) DEFAULT 0,
    completed_tasks TEXT[] DEFAULT '{}',
    notes TEXT DEFAULT '',
    mood TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.check_ins ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own check_ins" ON public.check_ins
    FOR ALL TO authenticated USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_check_ins_user_id ON public.check_ins(user_id);

-- 3. focus_sessions（专注记录）
CREATE TABLE IF NOT EXISTS public.focus_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    task_name TEXT,
    duration_minutes INT DEFAULT 0,
    started_at TIMESTAMPTZ DEFAULT NOW(),
    ended_at TIMESTAMPTZ
);

ALTER TABLE public.focus_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own focus_sessions" ON public.focus_sessions
    FOR ALL TO authenticated USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_focus_sessions_user_id ON public.focus_sessions(user_id);
