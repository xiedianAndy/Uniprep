# Uniprep 账户系统部署指南

本文档详细说明如何部署 Uniprep 的 Web 端账户系统。

## 📋 前提条件

- Node.js 18+ 
- npm 或 yarn
- Supabase 账号
- 各个 OAuth 平台的开发者账号（按需）

## 🚀 部署步骤

### 第一步：Supabase 数据库设置

#### 1.1 创建 Supabase 项目

1. 访问 [Supabase](https://supabase.com/)
2. 点击 "Start your project"
3. 创建新组织（如果还没有）
4. 创建新项目：
   - 项目名称：`uniprep-production`
   - 数据库密码：生成并保存安全密码
   - 区域：选择离用户最近的区域（如 East Asia - Seoul）

#### 1.2 执行数据库迁移

1. 进入项目 Dashboard
2. 点击左侧菜单 "SQL Editor"
3. 点击 "New query"
4. 复制 `web/supabase/migrations/001_initial_schema.sql` 的全部内容
5. 粘贴并点击 "Run" 执行

#### 1.3 获取 API 密钥

1. 点击左侧菜单 "Settings" -> "API"
2. 复制以下信息：
   - `Project URL` → `NEXT_PUBLIC_SUPABASE_URL`
   - `anon public` → `NEXT_PUBLIC_SUPABASE_ANON_KEY`
   - `service_role` → `SUPABASE_SERVICE_ROLE_KEY`（保密！）

### 第二步：OAuth 应用配置

#### 2.1 Apple 登录配置

**创建 App ID**

1. 访问 [Apple Developer](https://developer.apple.com/)
2. Certificates, Identifiers & Profiles
3. Identifiers -> 点击 "+" -> App IDs
4. Description: `Uniprep iOS`
5. Bundle ID: `com.yourcompany.uniprep`
6. 勾选 "Sign in with Apple"

**创建 Service ID**

1. Identifiers -> 点击 "+" -> Services IDs
2. Description: `Uniprep Web`
3. Identifier: `com.yourcompany.uniprep.service`
4. 勾选 "Sign in with Apple"
5. Configure:
   - Domains: `yourdomain.com`
   - Return URLs: `https://yourdomain.com/api/auth/callback/apple`

**创建 Key**

1. Keys -> 点击 "+" 
2. Key Name: `Uniprep Auth Key`
3. 勾选 "Sign in with Apple"
4. Configure -> 选择之前创建的 App ID
5. 下载 `.p8` 文件（只能下载一次，请妥善保管）
6. 记录 Key ID

**生成 Client Secret**

使用以下 Node.js 脚本生成（需要安装 `jsonwebtoken` 包）：

```javascript
const jwt = require('jsonwebtoken');
const fs = require('fs');

const privateKey = fs.readFileSync('AuthKey_XXXXXXXX.p8', 'utf8');

const token = jwt.sign(
  {},
  privateKey,
  {
    algorithm: 'ES256',
    expiresIn: '180d',
    audience: 'https://appleid.apple.com',
    issuer: 'YOUR_TEAM_ID',
    subject: 'com.yourcompany.uniprep.service',
    keyid: 'YOUR_KEY_ID',
  }
);

console.log(token);
```

#### 2.2 Google 登录配置

1. 访问 [Google Cloud Console](https://console.cloud.google.com/)
2. 创建新项目或选择现有项目
3. APIs & Services -> Credentials
4. Create Credentials -> OAuth client ID
5. Application type: Web application
6. Name: `Uniprep Web`
7. Authorized JavaScript origins:
   - `http://localhost:3000`（开发）
   - `https://yourdomain.com`（生产）
8. Authorized redirect URIs:
   - `http://localhost:3000/api/auth/callback/google`（开发）
   - `https://yourdomain.com/api/auth/callback/google`（生产）
9. 复制 Client ID 和 Client Secret

#### 2.3 Facebook 登录配置

1. 访问 [Facebook Developers](https://developers.facebook.com/)
2. My Apps -> Create App
3. Use case: Authenticate and request data from users
4. App type: Consumer
5. App name: `Uniprep`
6. Add Product -> Facebook Login -> Web
7. Settings -> Basic:
   - 复制 App ID 和 App Secret
8. Settings -> Advanced:
   - Valid OAuth Redirect URIs: `https://yourdomain.com/api/auth/callback/facebook`

#### 2.4 微信登录配置

1. 访问 [微信开放平台](https://open.weixin.qq.com/)
2. 管理中心 -> 网站应用 -> 创建网站应用
3. 填写应用信息：
   - 应用名称：Uniprep
   - 应用简介：智能备考规划软件
   - 应用官网：https://yourdomain.com
4. 提交审核（通常需要 1-3 个工作日）
5. 审核通过后，获取 AppID 和 AppSecret
6. 配置授权回调域：`yourdomain.com`

#### 2.5 QQ 登录配置

1. 访问 [QQ 互联](https://connect.qq.com/)
2. 应用管理 -> 创建应用 -> 网站
3. 填写网站信息：
   - 网站名称：Uniprep
   - 网站地址：https://yourdomain.com
   - 网站回调域：https://yourdomain.com/api/auth/callback/qq
4. 提交审核（通常需要 1-3 个工作日）
5. 审核通过后，获取 APP ID 和 APP Key

### 第三步：Vercel 部署

#### 3.1 准备代码

```bash
cd web
git init
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/yourusername/uniprep-web.git
git push -u origin main
```

#### 3.2 导入到 Vercel

1. 访问 [Vercel](https://vercel.com/)
2. 点击 "New Project"
3. Import Git Repository -> 选择刚才创建的仓库
4. Framework Preset: Next.js（自动检测）
5. Root Directory: `web`
6. 点击 "Deploy"（先不配置环境变量，部署会失败，这是正常的）

#### 3.3 配置环境变量

在 Vercel Dashboard 中：

1. 选择项目 -> Settings -> Environment Variables
2. 添加以下变量（Production 环境）：

```env
NEXTAUTH_URL=https://your-vercel-domain.vercel.app
NEXTAUTH_SECRET=生成新的密钥
NEXT_PUBLIC_SUPABASE_URL=你的Supabase URL
NEXT_PUBLIC_SUPABASE_ANON_KEY=你的Supabase Anon Key
SUPABASE_SERVICE_ROLE_KEY=你的Supabase Service Role Key
APPLE_CLIENT_ID=com.yourcompany.uniprep.service
APPLE_CLIENT_SECRET=生成的JWT token
GOOGLE_CLIENT_ID=你的Google Client ID
GOOGLE_CLIENT_SECRET=你的Google Client Secret
FACEBOOK_CLIENT_ID=你的Facebook App ID
FACEBOOK_CLIENT_SECRET=你的Facebook App Secret
WECHAT_APP_ID=你的微信AppID
WECHAT_APP_SECRET=你的微信AppSecret
QQ_APP_ID=你的QQ App ID
QQ_APP_KEY=你的QQ App Key
```

#### 3.4 重新部署

1. 配置完环境变量后
2. Deployments -> 点击最新的部署 -> Redeploy

### 第四步：自定义域名配置（可选）

#### 4.1 在 Vercel 添加域名

1. 项目 Settings -> Domains
2. 添加你的域名（如 `app.uniprep.com`）
3. 按照提示配置 DNS 记录

#### 4.2 更新 OAuth 回调 URL

回到各个 OAuth 平台，将回调 URL 更新为你的自定义域名：

- Apple: `https://app.uniprep.com/api/auth/callback/apple`
- Google: `https://app.uniprep.com/api/auth/callback/google`
- Facebook: `https://app.uniprep.com/api/auth/callback/facebook`
- 微信回调域: `app.uniprep.com`
- QQ回调地址: `https://app.uniprep.com/api/auth/callback/qq`

#### 4.3 更新环境变量

在 Vercel 中更新 `NEXTAUTH_URL` 为你的自定义域名。

### 第五步：短信服务配置（可选）

如果需要手机号验证码登录功能，需要配置短信服务。

#### 5.1 阿里云短信服务

1. 访问 [阿里云短信服务](https://www.aliyun.com/product/sms)
2. 开通服务并实名认证
3. 签名管理 -> 添加签名（如 "Uniprep"）
4. 模板管理 -> 添加模板：
   - 模板内容：`您的验证码是${code}，5分钟内有效。`
   - 模板类型：验证码
5. AccessKey 管理 -> 创建 AccessKey
6. 在 Vercel 中添加环境变量：
   - `SMS_ACCESS_KEY_ID`
   - `SMS_ACCESS_KEY_SECRET`
   - `SMS_SIGN_NAME`
   - `SMS_TEMPLATE_CODE`

#### 5.2 实现短信发送逻辑

编辑 `web/src/app/api/auth/send-code/route.ts`，将模拟代码替换为实际的 API 调用。

### 第六步：测试部署

#### 6.1 功能测试

访问 `https://your-domain.com` 测试以下功能：

- ✅ 页面加载正常
- ✅ OAuth 登录按钮可点击
- ✅ Apple 登录流程
- ✅ Google 登录流程
- ✅ Facebook 登录流程
- ✅ 微信登录流程
- ✅ QQ 登录流程
- ✅ 手机号验证码登录
- ✅ 邮箱密码注册/登录
- ✅ 登录后跳转到仪表盘
- ✅ 退出登录

#### 6.2 API 测试

使用 Postman 或 curl 测试 API：

```bash
# 获取用户信息（需要先登录获取 token）
curl -H "Authorization: Bearer YOUR_TOKEN" \
  https://your-domain.com/api/user/profile

# 创建备考计划
curl -X POST \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"plan_name":"测试计划",...}' \
  https://your-domain.com/api/plans
```

## 🔧 iOS 应用集成

### 在 iOS 应用中使用 Web 账户系统

编辑 iOS 应用的网络配置：

```swift
// APIClient.swift
class APIClient {
    static let baseURL = "https://your-domain.com"
    
    // 获取用户信息
    static func getUserProfile(token: String) async throws -> User {
        let url = URL(string: "\(baseURL)/api/user/profile")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(User.self, from: data)
    }
    
    // 其他 API 方法...
}
```

## 🐛 故障排查

### 1. OAuth 登录失败

**症状**：点击 OAuth 按钮后跳转到错误页面

**解决方案**：
1. 检查 OAuth 配置的回调 URL 是否正确
2. 确认 Client ID 和 Client Secret 是否正确
3. 查看浏览器控制台的错误信息

### 2. 数据库连接失败

**症状**：API 返回 500 错误

**解决方案**：
1. 检查 Supabase 环境变量是否正确
2. 确认 Supabase 项目是否在线
3. 查看 Vercel 部署日志

### 3. 验证码发送失败

**症状**：点击"发送验证码"后报错

**解决方案**：
1. 检查短信服务配置
2. 确认短信服务余额充足
3. 验证手机号格式是否正确

## 📊 监控与维护

### 日志查看

在 Vercel Dashboard 中：
1. 选择项目 -> Deployments
2. 点击最新部署 -> Runtime Logs
3. 查看实时日志

### 性能监控

1. Vercel 自带 Analytics 功能
2. 可接入 Sentry 进行错误监控
3. 使用 Supabase Dashboard 查看数据库性能

## 🔐 安全建议

1. **定期更新依赖**：
   ```bash
   npm audit
   npm update
   ```

2. **启用 HTTPS**：Vercel 自动提供

3. **配置 CSP**：在 `next.config.js` 中添加 Content Security Policy

4. **限流保护**：对 API 添加 rate limiting

5. **定期备份数据库**：Supabase 提供自动备份功能

## 📞 获取帮助

如有问题，请：
1. 查看项目 README.md
2. 查看 Vercel/Supabase 文档
3. 提交 GitHub Issue

---

**祝部署顺利！ 🎉**
