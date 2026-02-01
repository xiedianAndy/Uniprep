-- 为 profiles 表添加 email 列，用于账号合并等功能按邮箱查询
-- 错误 "column profiles.email does not exist" 时需执行此迁移
-- 执行位置：Supabase Dashboard → SQL Editor

-- 1. 添加 email 列
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS email TEXT;

-- 2. 从 auth.users 回填已有用户的 email
UPDATE public.profiles p
SET email = u.email
FROM auth.users u
WHERE p.id = u.id AND (p.email IS NULL OR p.email = '');

-- 3. 新用户注册时同步 email 到 profiles（若已有 handle_new_user 触发器，可跳过此步）
-- 此函数仅做 UPDATE，适用于 profile 已由其他触发器创建的情况
CREATE OR REPLACE FUNCTION public.sync_profile_email()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE public.profiles SET email = NEW.email, updated_at = NOW() WHERE id = NEW.id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_sync_email ON auth.users;
CREATE TRIGGER on_auth_user_sync_email
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.sync_profile_email();

-- 4. 账号合并需按 email 查询：需允许已登录用户通过邮箱查找对应用户 id
-- 若现有 SELECT 策略仅允许 "auth.uid() = id"，需添加此策略
CREATE POLICY "Allow email lookup for account merge" ON public.profiles
  FOR SELECT TO authenticated
  USING (true);
