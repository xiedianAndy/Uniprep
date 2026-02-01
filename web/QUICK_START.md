# Uniprep 快速开始指南 ⚡

5 分钟快速启动开发环境！

## 📦 第一步：安装依赖

```bash
cd web
npm install
```

## ⚙️ 第二步：配置环境变量

创建 `.env.local` 文件：

```bash
cp .env.local.example .env.local
```

**最小配置**（用于本地开发）：

```env
# App 配置
NEXTAUTH_URL=http://localhost:3000
NEXTAUTH_SECRET=dev-secret-key-for-testing-only

# Supabase（必填）
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

> 💡 **提示**：如果你还没有 Supabase 项目，请先完成第三步。

## 🗄️ 第三步：创建 Supabase 项目

1. 访问 [Supabase](https://supabase.com/) 并注册/登录
2. 点击 "New project"
3. 填写项目信息并等待创建完成
4. 进入 "SQL Editor"，创建新查询
5. 复制 `supabase/migrations/001_initial_schema.sql` 的内容并执行
6. 进入 "Settings" -> "API"，复制 URL 和密钥到 `.env.local`

## 🚀 第四步：启动开发服务器

```bash
npm run dev
```

访问 [http://localhost:3000](http://localhost:3000)

## ✅ 第五步：测试基础功能

### 测试邮箱注册

1. 访问 [http://localhost:3000/auth/register](http://localhost:3000/auth/register)
2. 选择"邮箱注册"
3. 填写信息并提交
4. 注册成功后会跳转到登录页

### 测试邮箱登录

1. 访问 [http://localhost:3000/auth/signin](http://localhost:3000/auth/signin)
2. 切换到"密码登录"标签
3. 输入刚才注册的邮箱和密码
4. 登录成功后会跳转到仪表盘

### 测试 API（使用 curl）

```bash
# 1. 先登录获取 Session（在浏览器中登录后）

# 2. 测试获取用户信息
curl http://localhost:3000/api/user/profile \
  -H "Cookie: next-auth.session-token=YOUR_SESSION_TOKEN"

# 3. 测试创建备考计划
curl -X POST http://localhost:3000/api/plans \
  -H "Cookie: next-auth.session-token=YOUR_SESSION_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "plan_name": "测试计划",
    "exam_type": "IELTS",
    "exam_subjects": ["IELTS Academic"],
    "current_score": 5.5,
    "target_score": 7.0,
    "exam_date": "2026-12-31",
    "daily_study_hours": 2,
    "study_level": "intermediate",
    "phase1_name": "基础扫盲",
    "phase1_start_date": "2026-01-15",
    "phase1_end_date": "2026-06-15",
    "phase1_hours": 240,
    "phase2_name": "专题突破",
    "phase2_start_date": "2026-06-16",
    "phase2_end_date": "2026-10-15",
    "phase2_hours": 210,
    "phase3_name": "模考冲刺",
    "phase3_start_date": "2026-10-16",
    "phase3_end_date": "2026-12-31",
    "phase3_hours": 150
  }'
```

## 🎯 可选：配置 OAuth 登录

如果你想测试第三方登录，需要配置对应的 OAuth 应用。

### Google 登录（推荐先配置）

1. 访问 [Google Cloud Console](https://console.cloud.google.com/)
2. 创建项目 -> APIs & Services -> Credentials
3. Create OAuth client ID:
   - Type: Web application
   - Authorized redirect URIs: `http://localhost:3000/api/auth/callback/google`
4. 复制 Client ID 和 Client Secret
5. 添加到 `.env.local`:
   ```env
   GOOGLE_CLIENT_ID=your-client-id.apps.googleusercontent.com
   GOOGLE_CLIENT_SECRET=your-client-secret
   ```
6. 重启开发服务器

其他 OAuth 配置请参考 `DEPLOYMENT_GUIDE.md`。

## 📱 iOS 应用集成

在 iOS 应用中，配置 API 基础 URL：

```swift
// Config.swift
enum Config {
    static let apiBaseURL = "http://localhost:3000" // 开发环境
    // static let apiBaseURL = "https://your-domain.com" // 生产环境
}

// 示例：获取用户信息
func getUserProfile() async throws {
    let url = URL(string: "\(Config.apiBaseURL)/api/user/profile")!
    // ... 发送请求
}
```

## 🐛 常见问题

### Q: npm install 报错

**A**: 尝试清除缓存：
```bash
rm -rf node_modules package-lock.json
npm cache clean --force
npm install
```

### Q: Supabase 连接失败

**A**: 检查：
1. `.env.local` 中的 URL 和密钥是否正确
2. Supabase 项目是否在线（访问 Dashboard 确认）
3. 数据库迁移是否已执行

### Q: OAuth 登录报错 "Configuration"

**A**: 
1. 确保 `.env.local` 中配置了对应的 Client ID 和 Secret
2. 确认回调 URL 配置正确
3. 检查 OAuth 应用是否已激活

### Q: 开发环境无法发送验证码

**A**: 
开发环境下验证码功能会自动模拟成功，查看控制台日志可以看到生成的验证码。生产环境需要配置实际的短信服务。

## 📚 下一步

- 📖 阅读 [README.md](./README.md) 了解完整功能
- 🚀 查看 [DEPLOYMENT_GUIDE.md](../DEPLOYMENT_GUIDE.md) 学习如何部署到生产环境
- 📱 集成 iOS 应用与 Web API
- 🎨 自定义 UI 样式和品牌

## 🆘 需要帮助？

- 查看项目 Issues
- 阅读 Next.js 和 Supabase 官方文档
- 联系开发团队

---

**开始构建吧！ 💪**
