# Supabase 用户资料表配置指南

## 1. 创建 profiles 表（推荐）或更新 users 表

在 Supabase Dashboard → SQL Editor 中执行以下 SQL：

### 选项 A：创建独立的 profiles 表（推荐）

```sql
-- 创建 profiles 表
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT,
    phone TEXT,
    nickname TEXT,
    avatar_url TEXT,
    email_verified BOOLEAN DEFAULT FALSE,
    phone_verified BOOLEAN DEFAULT FALSE,
    birthday DATE,
    gender TEXT CHECK (gender IN ('男', '女', '其他', '保密')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 启用 RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 创建策略：用户只能查看和更新自己的资料
CREATE POLICY "Users can view own profile" ON public.profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON public.profiles
    FOR INSERT WITH CHECK (auth.uid() = id);

-- 创建触发器：自动更新 updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

### 选项 B：更新现有的 users 表

```sql
-- 如果使用 users 表，添加新字段
ALTER TABLE public.users 
ADD COLUMN IF NOT EXISTS birthday DATE,
ADD COLUMN IF NOT EXISTS gender TEXT CHECK (gender IN ('男', '女', '其他', '保密'));
```

## 2. 创建 Supabase Storage 桶

### 在 Supabase Dashboard 中：

1. 进入 **Storage** → **Buckets**
2. 点击 **New bucket**
3. 配置：
   - **Name**: `avatars`
   - **Public bucket**: ✅ 开启（头像需要公开访问）
   - **File size limit**: 5 MB（推荐）
   - **Allowed MIME types**: `image/jpeg, image/png, image/webp`

### 设置 Storage 策略

在 **Storage** → **Policies** → `avatars` 桶中：

```sql
-- 允许用户上传自己的头像
CREATE POLICY "Users can upload own avatar"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- 允许所有人查看头像（公开桶）
CREATE POLICY "Anyone can view avatars"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'avatars');

-- 允许用户更新自己的头像
CREATE POLICY "Users can update own avatar"
ON storage.objects FOR UPDATE
TO authenticated
USING (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

-- 允许用户删除自己的头像
CREATE POLICY "Users can delete own avatar"
ON storage.objects FOR DELETE
TO authenticated
USING (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);
```

## 3. 测试

完成配置后，在 App 中：
1. 登录账号
2. 进入个人中心
3. 点击头像 → 选择照片 → 应该能上传成功
4. 点击"编辑资料" → 修改昵称、生日、性别 → 保存
5. 检查 Supabase Dashboard 中 `profiles` 表或 `users` 表是否已更新

## 注意事项

- 如果使用 `profiles` 表，需要在用户注册时自动创建对应的 profile 记录
- 头像上传后，URL 格式为：`https://YOUR_PROJECT.supabase.co/storage/v1/object/public/avatars/FILENAME.jpg`
- 确保 RLS 策略正确，否则用户可能无法更新自己的资料

## 头像上传失败：row-level security policy

若出现 **"上传失败: new row violates row-level security policy"** 错误，说明 Storage 的 RLS 策略未配置。

**解决步骤：**

1. 进入 **Supabase Dashboard** → **SQL Editor**
2. 执行 `supabase/migrations/20260131000000_avatars_storage_rls.sql` 中的 SQL
3. 或在 **Storage** → **Policies** → `avatars` 桶中，按上文「设置 Storage 策略」创建对应策略

确保 `avatars` 桶已创建且设为 **Public**。
