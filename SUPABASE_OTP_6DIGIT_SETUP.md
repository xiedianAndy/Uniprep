# Supabase 6 位数验证码配置

默认 `signInWithOTP` 会发送 **Magic Link**（可点击链接），若需要改为 **6 位数验证码**，需修改邮件模板。

## 配置步骤

1. 打开 **Supabase Dashboard** → **Authentication** → **Email Templates**
2. 选择 **Magic Link** 模板
3. 修改 **Subject**（可选，如：`Uniprep 验证码`）
4. 修改 **Body** 内容：

**原内容（Magic Link）：**
```html
<h2>Magic Link</h2>
<p>Follow this link to login:</p>
<p><a href="{{ .ConfirmationURL }}">Log In</a></p>
```

**改为 6 位数验证码：**
```html
<h2>Uniprep 验证码</h2>
<p>您的验证码是：<strong>{{ .Token }}</strong></p>
<p>验证码 15 分钟内有效。</p>
```

5. 保存

> **说明**：`{{ .Token }}` 为 6 位数字验证码，`{{ .ConfirmationURL }}` 为 Magic Link。替换后邮件将只显示验证码，不再包含链接。
