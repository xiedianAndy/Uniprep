# Supabase iOS 配置指南

## 1. 添加 Supabase Swift Package 依赖

在 Xcode 中添加 Supabase Swift SDK：

1. 打开 Xcode 项目
2. 点击 **File** → **Add Package Dependencies...**
3. 在搜索框中输入：
   ```
   https://github.com/supabase-community/supabase-swift
   ```
4. 选择版本规则：**Up to Next Major Version** → `2.0.0`
5. 点击 **Add Package**
6. 在弹出的产品选择中，勾选 **Supabase**，点击 **Add Package**

## 2. 配置 Supabase 凭据

编辑 `Uniprep/Utils/Constants.swift` 文件，填入您的 Supabase 项目配置：

```swift
enum SupabaseConfig {
    /// Supabase 项目 URL
    /// 格式：https://your-project-id.supabase.co
    static let url = "https://YOUR_PROJECT_ID.supabase.co"
    
    /// Supabase 匿名密钥 (anon key)
    static let anonKey = "YOUR_SUPABASE_ANON_KEY"
}
```

### 获取配置值

1. 登录 [Supabase Dashboard](https://supabase.com/dashboard)
2. 选择您的项目
3. 点击 **Settings** → **API**
4. 复制：
   - **Project URL** → 填入 `url`
   - **anon public** key → 填入 `anonKey`

## 3. 配置 URL Scheme（可选，用于 Magic Link）

如果使用 Magic Link 登录，需要配置 Deep Link：

1. 在 Xcode 中选择项目 Target
2. 点击 **Info** 标签
3. 展开 **URL Types**
4. 点击 **+** 添加：
   - **Identifier**: `com.uniprep.app`
   - **URL Schemes**: `uniprep`

5. 在 Supabase Dashboard 中配置回调 URL：
   - 进入 **Authentication** → **URL Configuration**
   - 在 **Redirect URLs** 中添加：`uniprep://auth/callback`

## 4. 数据库表结构

确保您的 Supabase 数据库中有 `users` 表：

```sql
-- 创建 users 表
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email TEXT UNIQUE,
    phone TEXT UNIQUE,
    nickname TEXT,
    avatar_url TEXT,
    email_verified BOOLEAN DEFAULT FALSE,
    phone_verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 启用 RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- 创建策略：用户只能读写自己的数据
CREATE POLICY "Users can view own data" ON users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own data" ON users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own data" ON users
    FOR INSERT WITH CHECK (auth.uid() = id);
```

## 5. 认证设置

在 Supabase Dashboard 中配置认证：

1. 进入 **Authentication** → **Providers**
2. 启用 **Email** 提供商
3. 配置选项：
   - ✅ Enable Email Signup
   - ✅ Confirm Email (推荐开启邮箱验证)
   - 设置邮件模板（可选）

## 6. 使用说明

### 邮箱密码登录/注册

用户在登录页面输入邮箱和密码：
- 如果是新用户，会自动创建账号
- 如果开启了邮箱验证，新用户需要点击验证邮件中的链接
- 验证完成后，用户可以正常登录

### Magic Link 登录

用户输入邮箱后点击"使用邮箱链接登录"：
- 系统会发送一封包含登录链接的邮件
- 用户点击链接后自动登录
- 无需记住密码

## 7. 测试

1. 运行应用
2. 在登录页面选择"密码登录"
3. 输入邮箱和密码（至少6位）
4. 点击"登录/注册"
5. 如果是新用户，查收验证邮件
6. 验证后重新登录

## 常见问题

### Q: 登录时提示"Invalid API key"
A: 检查 `Constants.swift` 中的 `anonKey` 是否正确配置

### Q: 登录时提示"Network error"
A: 检查 `url` 是否正确，以及设备是否联网

### Q: 新用户注册后无法登录
A: 可能需要先验证邮箱，请查收验证邮件

### Q: Magic Link 无法跳转回应用
A: 检查 URL Scheme 配置是否正确
