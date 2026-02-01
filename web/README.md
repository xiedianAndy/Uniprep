# Uniprep Web - 备考规划软件账户系统

这是 Uniprep 备考规划软件的 Web 版本，提供完整的账户系统和 API 接口。

## ✨ 功能特性

### 🔐 完整的认证系统

支持以下登录方式：

- **国际主流**
  - 🍎 Apple ID 登录
  - 🌐 Google 账号登录
  - 👤 Facebook 登录

- **国内主流**
  - 💚 微信扫码/授权登录
  - 🔵 QQ 登录

- **基础方式**
  - 📱 手机号验证码登录
  - 📧 邮箱密码注册/登录

### 🔗 账号关联功能

- 支持将多个第三方账号关联到同一个用户
- 通过邮箱或手机号验证进行关联
- 查看所有已关联的账号

### 📊 RESTful API

完整的 API 供 iOS/Android 应用调用：

- `/api/user/profile` - 用户信息管理
- `/api/plans` - 备考计划 CRUD
- `/api/plans/[id]` - 单个计划操作
- `/api/check-ins` - 打卡记录管理
- `/api/settings` - 用户设置
- `/api/auth/link-account` - 账号关联

### 🔒 安全措施

- JWT Token 认证
- 密码加密存储（bcrypt）
- 验证码防刷（1 分钟间隔）
- HTTPS 强制
- CORS 配置

## 🚀 技术栈

- **框架**: Next.js 14 (App Router)
- **语言**: TypeScript
- **样式**: Tailwind CSS
- **组件库**: Shadcn UI (Radix UI)
- **认证**: Auth.js (NextAuth.js v5)
- **数据库**: Supabase (PostgreSQL)
- **状态管理**: Zustand
- **表单验证**: React Hook Form + Zod

## 📦 安装与运行

### 1. 安装依赖

```bash
cd web
npm install
```

### 2. 配置环境变量

复制 `.env.example` 为 `.env` 并填写配置：

```bash
cp .env.example .env
```

必填配置项：

```env
# App 配置
NEXTAUTH_URL=http://localhost:3000
NEXTAUTH_SECRET=生成密钥：openssl rand -base64 32

# Supabase
NEXT_PUBLIC_SUPABASE_URL=你的Supabase项目URL
NEXT_PUBLIC_SUPABASE_ANON_KEY=你的Supabase匿名密钥
SUPABASE_SERVICE_ROLE_KEY=你的Supabase服务密钥

# OAuth 配置（按需填写）
APPLE_CLIENT_ID=你的Apple客户端ID
GOOGLE_CLIENT_ID=你的Google客户端ID
FACEBOOK_CLIENT_ID=你的Facebook应用ID
WECHAT_APP_ID=你的微信AppID
QQ_APP_ID=你的QQ应用ID
```

### 3. 初始化数据库

在 Supabase 项目中运行迁移脚本：

```bash
# 登录到 Supabase Dashboard
# SQL Editor -> 新建查询 -> 粘贴并执行 supabase/migrations/001_initial_schema.sql
```

### 4. 运行开发服务器

```bash
npm run dev
```

访问 [http://localhost:3000](http://localhost:3000)

## 📁 项目结构

```
web/
├── src/
│   ├── app/                      # Next.js App Router
│   │   ├── api/                  # API 路由
│   │   │   ├── auth/             # 认证相关 API
│   │   │   │   ├── [...nextauth]/  # Auth.js 处理器
│   │   │   │   ├── send-code/    # 发送验证码
│   │   │   │   ├── register/     # 用户注册
│   │   │   │   └── link-account/ # 账号关联
│   │   │   ├── user/             # 用户信息 API
│   │   │   ├── plans/            # 备考计划 API
│   │   │   ├── check-ins/        # 打卡记录 API
│   │   │   └── settings/         # 用户设置 API
│   │   ├── auth/                 # 认证页面
│   │   │   ├── signin/           # 登录页
│   │   │   └── register/         # 注册页
│   │   ├── globals.css           # 全局样式
│   │   ├── layout.tsx            # 根布局
│   │   └── page.tsx              # 首页
│   ├── components/
│   │   ├── ui/                   # Shadcn UI 组件
│   │   │   ├── button.tsx
│   │   │   ├── input.tsx
│   │   │   ├── label.tsx
│   │   │   ├── toast.tsx
│   │   │   └── ...
│   │   └── features/             # 业务组件
│   │       ├── oauth-buttons.tsx      # OAuth 登录按钮
│   │       ├── phone-login-form.tsx   # 手机号登录表单
│   │       └── email-login-form.tsx   # 邮箱登录表单
│   ├── lib/
│   │   ├── supabase.ts           # Supabase 客户端
│   │   ├── auth-providers.ts     # 自定义 OAuth Providers
│   │   └── utils.ts              # 工具函数
│   └── types/
│       ├── database.ts           # 数据库类型定义
│       └── auth.ts               # 认证类型定义
├── supabase/
│   └── migrations/
│       └── 001_initial_schema.sql  # 数据库 Schema
├── auth.config.ts                # Auth.js 配置
├── auth.ts                       # Auth.js 主文件
├── tailwind.config.ts            # Tailwind 配置
├── tsconfig.json                 # TypeScript 配置
└── package.json                  # 依赖配置
```

## 🔧 OAuth 配置指南

### Apple 登录

1. 访问 [Apple Developer](https://developer.apple.com/)
2. 创建 App ID 和 Service ID
3. 配置回调 URL: `https://yourdomain.com/api/auth/callback/apple`

### Google 登录

1. 访问 [Google Cloud Console](https://console.cloud.google.com/)
2. 创建 OAuth 2.0 客户端 ID
3. 配置授权回调 URI: `https://yourdomain.com/api/auth/callback/google`

### Facebook 登录

1. 访问 [Facebook Developers](https://developers.facebook.com/)
2. 创建应用并启用 Facebook Login
3. 配置回调 URL: `https://yourdomain.com/api/auth/callback/facebook`

### 微信登录

1. 访问 [微信开放平台](https://open.weixin.qq.com/)
2. 创建网站应用
3. 配置回调域名: `yourdomain.com`

### QQ 登录

1. 访问 [QQ 互联](https://connect.qq.com/)
2. 创建应用
3. 配置回调地址: `https://yourdomain.com/api/auth/callback/qq`

## 📱 iOS 应用集成

在 iOS 应用中调用 Web API：

```swift
// 1. 用户登录后获取 Token
let token = "用户的 JWT Token"

// 2. 调用 API
let url = URL(string: "https://yourdomain.com/api/user/profile")!
var request = URLRequest(url: url)
request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

// 3. 发送请求
URLSession.shared.dataTask(with: request) { data, response, error in
    // 处理响应
}.resume()
```

## 🔐 API 认证

所有受保护的 API 都需要在 Header 中携带 Token：

```http
GET /api/user/profile HTTP/1.1
Host: yourdomain.com
Authorization: Bearer YOUR_JWT_TOKEN
```

## 📝 API 文档示例

### 创建备考计划

```http
POST /api/plans
Content-Type: application/json

{
  "plan_name": "SAT 备考计划",
  "exam_type": "SAT",
  "exam_subjects": ["SAT Mathematics", "SAT Reading"],
  "current_score": 1200,
  "target_score": 1500,
  "exam_date": "2026-12-31",
  "daily_study_hours": 2.5,
  "study_level": "intermediate",
  "phase1_start_date": "2026-01-15",
  "phase1_end_date": "2026-06-15",
  "phase1_hours": 300,
  ...
}
```

### 打卡记录

```http
POST /api/check-ins
Content-Type: application/json

{
  "plan_id": "uuid",
  "check_in_date": "2026-01-15",
  "study_hours": 3.0,
  "mood": "excellent",
  "completed_tasks": ["完成数学练习", "背单词50个"],
  "notes": "今天学习状态很好"
}
```

## 🚀 部署

### Vercel 部署（推荐）

1. 将代码推送到 GitHub
2. 访问 [Vercel](https://vercel.com/)
3. 导入项目并配置环境变量
4. 自动部署

### 环境变量配置

在 Vercel Dashboard 中配置所有 `.env` 中的变量。

## 🐛 常见问题

### 1. OAuth 回调失败

确保在各个平台配置的回调 URL 与实际部署的域名一致。

### 2. 验证码发送失败

需要配置实际的短信服务（阿里云/腾讯云），开发环境会自动模拟成功。

### 3. Supabase 连接失败

检查环境变量中的 Supabase URL 和密钥是否正确。

## 📄 许可证

MIT License

## 👨‍💻 贡献

欢迎提交 Issue 和 Pull Request！

---

**Made with ❤️ by Uniprep Team**
