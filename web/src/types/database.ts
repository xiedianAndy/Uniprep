/**
 * 数据库类型定义
 * 与 Supabase Schema 保持一致
 */

export type AuthProviderType = 
  | 'apple' 
  | 'google' 
  | 'facebook' 
  | 'wechat' 
  | 'qq' 
  | 'email' 
  | 'phone';

export type StudyLevel = 'beginner' | 'intermediate' | 'advanced';

export type MoodType = 'excellent' | 'good' | 'normal' | 'tired';

export type VerificationCodeType = 
  | 'phone_login' 
  | 'email_login' 
  | 'phone_verify' 
  | 'email_verify';

export interface User {
  id: string;
  email?: string;
  phone?: string;
  nickname?: string;
  avatar_url?: string;
  email_verified: boolean;
  phone_verified: boolean;
  created_at: string;
  updated_at: string;
}

export interface Account {
  id: string;
  user_id: string;
  provider_type: AuthProviderType;
  provider_account_id: string;
  provider_account_email?: string;
  access_token?: string;
  refresh_token?: string;
  expires_at?: number;
  token_type?: string;
  scope?: string;
  id_token?: string;
  session_state?: string;
  created_at: string;
  updated_at: string;
}

export interface UserSettings {
  id: string;
  user_id: string;
  exam_type?: string;
  exam_subjects?: string[];
  current_score?: number;
  target_score?: number;
  exam_date?: string;
  daily_available_hours?: number;
  study_level?: StudyLevel;
  notification_enabled: boolean;
  notification_time: string;
  created_at: string;
  updated_at: string;
}

export interface ExamPlan {
  id: string;
  user_id: string;
  plan_name: string;
  exam_type: string;
  exam_subjects: string[];
  current_score: number;
  target_score: number;
  exam_date: string;
  daily_study_hours: number;
  study_level: StudyLevel;
  
  phase1_name: string;
  phase1_start_date: string;
  phase1_end_date: string;
  phase1_hours: number;
  
  phase2_name: string;
  phase2_start_date: string;
  phase2_end_date: string;
  phase2_hours: number;
  
  phase3_name: string;
  phase3_start_date: string;
  phase3_end_date: string;
  phase3_hours: number;
  
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface CheckIn {
  id: string;
  user_id: string;
  plan_id: string;
  check_in_date: string;
  study_hours: number;
  mood?: MoodType;
  completed_tasks?: string[];
  notes?: string;
  created_at: string;
}

export interface VerificationCode {
  id: string;
  contact: string;
  code: string;
  code_type: VerificationCodeType;
  expires_at: string;
  is_used: boolean;
  created_at: string;
}

export interface Session {
  id: string;
  user_id: string;
  session_token: string;
  expires_at: string;
  created_at: string;
}
