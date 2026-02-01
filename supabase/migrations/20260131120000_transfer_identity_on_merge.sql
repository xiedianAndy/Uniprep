-- 合并账号时转移 Google 身份到当前用户（自动绑定）
-- 合并 Google 注册的账号后，其 Google 身份会自动转移到当前账号
-- 执行：Supabase Dashboard → SQL Editor

-- 创建 RPC 函数：将源用户的 Google 身份转移到目标用户
-- 仅当 auth.uid() = target_user_id 时可调用（调用者必须是目标用户）
CREATE OR REPLACE FUNCTION public.transfer_google_identity_on_merge(
    source_user_id UUID,
    target_user_id UUID
) RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    current_uid UUID;
    moved_count INT;
BEGIN
    current_uid := auth.uid();
    IF current_uid IS NULL OR current_uid != target_user_id THEN
        RAISE EXCEPTION 'unauthorized: caller must be target user';
    END IF;

    -- 将源用户的 Google 身份转移到目标用户
    UPDATE auth.identities
    SET user_id = target_user_id,
        updated_at = NOW()
    WHERE user_id = source_user_id
      AND provider = 'google';

    GET DIAGNOSTICS moved_count = ROW_COUNT;

    -- 删除源用户（会级联删除其剩余 identities）
    DELETE FROM auth.users WHERE id = source_user_id;

    RETURN jsonb_build_object(
        'success', true,
        'identity_transferred', moved_count > 0
    );
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', SQLERRM
        );
END;
$$;

-- 允许 authenticated 用户调用（函数内部会校验 auth.uid() = target）
GRANT EXECUTE ON FUNCTION public.transfer_google_identity_on_merge(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.transfer_google_identity_on_merge(UUID, UUID) TO service_role;
