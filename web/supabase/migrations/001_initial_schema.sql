-- 用户主表
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE,
  phone VARCHAR(20) UNIQUE,
  nickname VARCHAR(100),
  avatar_url TEXT,
  email_verified BOOLEAN DEFAULT FALSE,
  phone_verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 认证账户关联表（用于 OAuth 登录）
CREATE TABLE IF NOT EXISTS accounts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  provider_type VARCHAR(50) NOT NULL, -- 'apple', 'google', 'facebook', 'wechat', 'qq', 'email', 'phone'
  provider_account_id VARCHAR(255) NOT NULL, -- OAuth provider 的用户 ID
  provider_account_email VARCHAR(255),
  access_token TEXT,
  refresh_token TEXT,
  expires_at BIGINT,
  token_type VARCHAR(50),
  scope TEXT,
  id_token TEXT,
  session_state TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(provider_type, provider_account_id)
);

-- 用户备考设置表
CREATE TABLE IF NOT EXISTS user_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  exam_type VARCHAR(100),
  exam_subjects TEXT[], -- 数组类型，存储多个科目
  current_score INTEGER,
  target_score INTEGER,
  exam_date DATE,
  daily_available_hours DECIMAL(3,1),
  study_level VARCHAR(50), -- 'beginner', 'intermediate', 'advanced'
  notification_enabled BOOLEAN DEFAULT TRUE,
  notification_time TIME DEFAULT '20:00:00',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);

-- 学习计划表
CREATE TABLE IF NOT EXISTS exam_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  plan_name VARCHAR(200) NOT NULL,
  exam_type VARCHAR(100) NOT NULL,
  exam_subjects TEXT[] NOT NULL,
  current_score INTEGER NOT NULL,
  target_score INTEGER NOT NULL,
  exam_date DATE NOT NULL,
  daily_study_hours DECIMAL(3,1) NOT NULL,
  study_level VARCHAR(50) NOT NULL,
  
  -- 三阶段信息
  phase1_name VARCHAR(100) DEFAULT '基础扫盲',
  phase1_start_date DATE NOT NULL,
  phase1_end_date DATE NOT NULL,
  phase1_hours DECIMAL(5,1) NOT NULL,
  
  phase2_name VARCHAR(100) DEFAULT '专题突破',
  phase2_start_date DATE NOT NULL,
  phase2_end_date DATE NOT NULL,
  phase2_hours DECIMAL(5,1) NOT NULL,
  
  phase3_name VARCHAR(100) DEFAULT '模考冲刺',
  phase3_start_date DATE NOT NULL,
  phase3_end_date DATE NOT NULL,
  phase3_hours DECIMAL(5,1) NOT NULL,
  
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 打卡记录表
CREATE TABLE IF NOT EXISTS check_ins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  plan_id UUID NOT NULL REFERENCES exam_plans(id) ON DELETE CASCADE,
  check_in_date DATE NOT NULL,
  study_hours DECIMAL(3,1) NOT NULL,
  mood VARCHAR(50), -- 'excellent', 'good', 'normal', 'tired'
  completed_tasks TEXT[], -- 完成的任务列表
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, plan_id, check_in_date)
);

-- 验证码表（用于手机号/邮箱验证）
CREATE TABLE IF NOT EXISTS verification_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  contact VARCHAR(255) NOT NULL, -- 手机号或邮箱
  code VARCHAR(6) NOT NULL,
  code_type VARCHAR(20) NOT NULL, -- 'phone_login', 'email_login', 'phone_verify', 'email_verify'
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  is_used BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 会话表（用于 JWT 管理）
CREATE TABLE IF NOT EXISTS sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_token VARCHAR(500) UNIQUE NOT NULL,
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建索引提升查询性能
CREATE INDEX IF NOT EXISTS idx_accounts_user_id ON accounts(user_id);
CREATE INDEX IF NOT EXISTS idx_accounts_provider ON accounts(provider_type, provider_account_id);
CREATE INDEX IF NOT EXISTS idx_user_settings_user_id ON user_settings(user_id);
CREATE INDEX IF NOT EXISTS idx_exam_plans_user_id ON exam_plans(user_id);
CREATE INDEX IF NOT EXISTS idx_exam_plans_active ON exam_plans(user_id, is_active);
CREATE INDEX IF NOT EXISTS idx_check_ins_user_plan ON check_ins(user_id, plan_id);
CREATE INDEX IF NOT EXISTS idx_check_ins_date ON check_ins(check_in_date);
CREATE INDEX IF NOT EXISTS idx_verification_codes_contact ON verification_codes(contact, code_type);
CREATE INDEX IF NOT EXISTS idx_sessions_token ON sessions(session_token);
CREATE INDEX IF NOT EXISTS idx_sessions_user ON sessions(user_id);

-- 自动更新 updated_at 字段的触发器函数
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 为需要的表创建触发器
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_accounts_updated_at BEFORE UPDATE ON accounts
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_settings_updated_at BEFORE UPDATE ON user_settings
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_exam_plans_updated_at BEFORE UPDATE ON exam_plans
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
