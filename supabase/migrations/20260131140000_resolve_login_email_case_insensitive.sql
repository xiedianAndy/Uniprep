-- 使 resolve_login_email 大小写不敏感，避免「x@gmail.com」与「X@gmail.com」匹配失败
CREATE OR REPLACE FUNCTION public.resolve_login_email(identifier TEXT)
RETURNS TEXT
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT p.email
  FROM public.profiles p
  WHERE p.email IS NOT NULL
    AND (
      LOWER(TRIM(p.email)) = LOWER(TRIM(identifier))
      OR EXISTS (
        SELECT 1 FROM unnest(COALESCE(p.linked_emails, '{}')) AS e
        WHERE LOWER(TRIM(e)) = LOWER(TRIM(identifier))
      )
    )
  LIMIT 1;
$$;
