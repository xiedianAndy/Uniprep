-- 方案一：在 profiles 存储关联邮箱，支持用主邮箱或任意关联邮箱 + 主账号密码登录
-- 适用于 Google / Facebook / Apple 等已关联身份的邮箱

-- 1. 添加 linked_emails 列（已关联的第三方邮箱，可用于密码登录）
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS linked_emails TEXT[] DEFAULT '{}';

COMMENT ON COLUMN public.profiles.linked_emails IS '已关联身份的邮箱（Google/Facebook/Apple 等），可用其中任意邮箱 + 主账号密码登录';

-- 2. 解析登录用邮箱：根据用户输入的邮箱/别名，返回该账号的主邮箱（用于 auth 登录）
-- 可被 anon 调用（登录前未认证）
CREATE OR REPLACE FUNCTION public.resolve_login_email(identifier TEXT)
RETURNS TEXT
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT p.email
  FROM public.profiles p
  WHERE p.email IS NOT NULL
    AND (p.email = identifier OR identifier = ANY(COALESCE(p.linked_emails, '{}')))
  LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION public.resolve_login_email(TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.resolve_login_email(TEXT) TO authenticated;

-- 3. 更新当前用户的 linked_emails（关联/解绑后由客户端同步）
CREATE OR REPLACE FUNCTION public.update_linked_emails(emails TEXT[])
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.profiles
  SET linked_emails = COALESCE(emails, '{}')
  WHERE id = auth.uid();
END;
$$;

GRANT EXECUTE ON FUNCTION public.update_linked_emails(TEXT[]) TO authenticated;
