# Facebook 登录开通指南

Uniprep 已支持「使用 Facebook 登录」和「账号关联 → 关联 Facebook」，只需在 Facebook 开发者后台和 Supabase 里完成配置。

---

## 一、Facebook 开发者后台

### 1. 进入并创建应用

1. 打开 [developers.facebook.com](https://developers.facebook.com)，用 Facebook 账号登录。
2. 右上角点 **「我的应用」→「创建应用」**。
3. 选择类型：选 **「消费者」**（或「其他」），点 **「下一步」**。
4. 填写应用名称（如 `Uniprep`）、联系邮箱，点 **「创建应用」**。
5. 进入应用后，会看到 **「为您的应用添加产品」**；若已跳过，左侧栏点 **「添加产品」**。

### 2. 添加 Facebook 登录产品

1. 在「添加产品」里找到 **「Facebook 登录」**，点 **「设置」**。
2. 若出现快速入门，可跳过；左侧栏点 **「Facebook 登录」→「设置」**。
3. 在 **「有效 OAuth 重定向 URI」** 里要填 Supabase 的回调地址（下一步会从 Supabase 复制）。

### 3. 从 Supabase 复制回调地址

1. 打开 [Supabase Dashboard](https://supabase.com/dashboard)，进入你的项目。
2. 左侧 **Authentication** → **Providers**。
3. 找到 **Facebook**，点开，里面有一项 **「Callback URL」**（或 Redirect URL）。
4. 复制该地址，格式类似：`https://<你的项目>.supabase.co/auth/v1/callback`。
5. 回到 Facebook 后台，把该地址粘贴到 **「有效 OAuth 重定向 URI」**，点 **「保存更改」**。

### 4. 配置邮箱权限（必做）

Supabase 需要拿到用户邮箱，否则登录/关联会不完整。

1. 在 Facebook 应用里，左侧点 **「使用案例」**（或「构建」→「使用案例」）。
2. 找到 **「身份验证和账户创建」**（Authentication and Account Creation），点 **「编辑」**。
3. 确认 **`public_profile`** 和 **`email`** 都为 **「已准备就绪」/ Ready for testing**。
4. 若没有 `email`，点 **「添加」** 把 `email` 加进去，保存。

### 5. 获取 App ID 和 App Secret

1. 左侧点 **「设置」→「基本」**。
2. 在 **「应用编号」** 处复制 **App ID**。
3. 在 **「应用密钥」** 处点 **「显示」**，复制 **App Secret**。

---

## 二、Supabase 配置

1. 打开 Supabase 项目 → **Authentication** → **Providers**。
2. 找到 **Facebook**，点开。
3. **Enable Facebook** 打开。
4. **Facebook Client ID** 填刚才复制的 **App ID**。
5. **Facebook Client Secret** 填刚才复制的 **App Secret**。
6. 点 **Save**。

---

## 三、iOS 回调（用 Facebook 登录后回到 App）

Uniprep 已配置 **URL Scheme `uniprep`** 和 **onOpenURL 中调用 `supabase.auth.handle(url)`**，你只需在 Supabase 里允许该跳转地址：

1. Supabase 项目 → **Authentication** → **URL Configuration**。
2. 在 **Redirect URLs** 里添加：  
   **`uniprep://auth/callback`**  
3. 保存。  

完成后，用户点「使用 Facebook 登录」→ 浏览器完成 Facebook 授权 → 会跳回 App 并自动完成登录。

---

## 四、测试与上线

### 开发/测试阶段

- Facebook 应用默认为 **开发模式**：只有被设为 **管理员/开发者/测试人员** 的 Facebook 账号能登录。
- 添加测试账号：Facebook 应用 → **应用角色** → **角色** → 添加用户为 **测试人员**，对方在 Facebook 通知里接受邀请后即可用该账号测试登录。

### 正式对所有人开放

- 需要到 Facebook 后台提交 **应用审核**，并按要求填写隐私政策、使用说明等。
- 审核通过后，将应用从「开发」切换为「上线」，任意 Facebook 用户即可使用 Facebook 登录。

---

## 五、常见问题

| 现象 | 处理 |
|------|------|
| 「应用未设置」 | 当前账号未在 Facebook 应用角色里，请加入为测试人员或提交审核后上线。 |
| 收不到邮箱 | 在 Facebook 应用里确认「身份验证和账户创建」中已勾选并启用 `email` 权限。 |
| 「Redirect URI mismatch」 | 检查 Facebook 里「有效 OAuth 重定向 URI」与 Supabase 提供的 Callback URL 完全一致（无多余空格/斜杠）。 |
| 浏览器登录成功但没回到 App | 检查 Supabase Redirect URLs 是否包含 App 的 scheme（如 `uniprep://auth/callback`），且 App 的 `onOpenURL` 中调用了 `supabase.auth.handle(url)`。 |

---

配置完成后，在 Uniprep 登录页使用 **「使用 Facebook 登录」**，或在 **账号关联** 里 **「关联」Facebook** 即可。
