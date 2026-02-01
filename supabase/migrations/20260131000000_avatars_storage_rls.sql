-- 头像上传 Storage RLS 策略
-- 解决 "new row violates row-level security policy" 错误
-- 在 Supabase Dashboard → SQL Editor 中执行此文件

-- 1. 确保 avatars 桶存在（若不存在需在 Storage → Buckets 中手动创建，并设为 Public）

-- 2. 删除可能存在的旧策略（避免重复执行报错）
DROP POLICY IF EXISTS "Users can upload own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Anyone can view avatars" ON storage.objects;
DROP POLICY IF EXISTS "Users can update own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete own avatar" ON storage.objects;

-- 3. 允许已登录用户上传头像到自己的目录
-- 路径格式：{user_id}/{filename}.jpg，第一级目录必须为 auth.uid()
CREATE POLICY "Users can upload own avatar"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- 4. 允许所有人查看头像（公开桶）
CREATE POLICY "Anyone can view avatars"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'avatars');

-- 5. 允许用户更新自己的头像（upsert 时需要）
CREATE POLICY "Users can update own avatar"
ON storage.objects FOR UPDATE
TO authenticated
USING (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- 6. 允许用户删除自己的头像
CREATE POLICY "Users can delete own avatar"
ON storage.objects FOR DELETE
TO authenticated
USING (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);
