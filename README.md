# Muse 邀请码流转站 · Muse Invite Relay

关注任意一个社交账号 → 点「我已关注」确认 → 领取 Muse 邀请码 → 把自己新生成的邀请码上传回来。无账号、无注册、无审核。

## 流转规则

- 每个邀请码入池即拥有 **30 次**流转机会，每发放一次扣掉一次，满 30 次自动移除。
- **发放即计数**：只要邀请码发到你眼前，就算用过一次，不追踪是否真的兑换。
- 领取与上传前会弹出关注窗口：关注任意一个社交账号后点确认即可解锁。
- 拿到邀请码的人，可以把自己新生成的邀请码上传回池子。

## 结构

- `index.html` — 前端单页（深色玻璃拟态 + 大量动画），部署在 GitHub Pages，全球可访问。
- 社交账号二维码已压缩内嵌进 `index.html`，单文件部署，不依赖图片外链。
- `schema.sql` — Supabase 后端初始化（表、RLS、领取/统计 RPC）。
- 未配置后端时，页面自动进入**演示模式**（数据存浏览器本地），可完整预览所有流程。

## 部署

### 1. GitHub Pages

仓库 Settings → Pages → Source 选 **Deploy from a branch**，分支 `main`、目录 `/ (root)`，保存后等一两分钟，站点地址为 `https://<用户名>.github.io/<仓库名>/`。
国内打开 github.io 有时较慢，需要时可绑定自定义域名并套 CDN。

### 2. 接入 Supabase 后端（免费）

1. 在 [supabase.com](https://supabase.com) 新建一个免费项目。
2. 打开 **SQL Editor**，把 `schema.sql` 整段粘贴运行一次。
3. 在 **Project Settings → API** 复制 **Project URL** 和 **anon public key**。
4. 把它们填进 `index.html` 顶部的 `CONFIG`，提交推送，页面即切换为正式模式。

### 3. 社交二维码

账号配置在 `index.html` 的 `SOCIALS` 里：`platform` 平台名，`account` 账号名，`qr` 二维码图片（已内嵌），`link` 主页链接。换二维码时把新图压缩后以 data URI 形式填入 `qr`。

### 4. 种子邀请码与清理

池子默认空白。站长打开网站，点关注确认后即可在上传区放入第一个邀请码；也可以直接在 Supabase **Table Editor → codes** 里插入（`code` 填邀请码，`remaining` 填 30）。
无账号设计下上传是开放的，如有垃圾码，在 Table Editor 里删掉对应行即可。
