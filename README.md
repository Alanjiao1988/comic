# 漫画书架

这是一个独立静态 Web 应用，用于在 iPad Safari 上阅读家庭漫画书。

## 当前内容

- 世界七大奇迹 / 第一章 / 会醒来的奇迹地图
- 世界七大奇迹 / 第二章 / 金字塔里的力之钥
- 世界七大奇迹 / 第三章 / 会把水送上天空的花园
- 世界七大奇迹 / 第四章 / 奥林匹亚的光之匙
- 世界七大奇迹 / 第五章 / 月光下的结构之匙
- 世界七大奇迹 / 第六章 / 让记忆站起来的陵墓
- 世界七大奇迹 / 第七章 / 铜巨人与自由之匙
- 世界七大奇迹 / 第八章 / 黑夜里的方向之匙
- 世界七大奇迹 / 第九章 / 星空指引新的旅程

图片页是主阅读源，进入每本书后的第 1 页也是封面。有 PDF 的书会在页面右上角显示备用入口。

## iPad 阅读优化

- 站点保留 PNG 原图，但阅读器实际加载 JPEG 优化图，当前阅读图片体积约 83.6 MB。
- 阅读页提供明显的“返回书架”按钮，适合 iPad 触控。
- 阅读器会预载当前页之后的页面，并通过 Service Worker 缓存已读资源，后续翻页和再次打开会更快。

## 本地预览

```powershell
cd C:\Users\alanjiao\projects\comic-reader\site
python -m http.server 5176
```

然后打开 `http://localhost:5176`。

## 新增漫画

### 手动方式（仍然支持）

1. 在 `site/assets/<series>/<book>/` 下放入 `cover.png` 和 `page-01.png`、`page-02.png` 这样的页面图片。
2. 在 `site/assets/<series>/pdf/` 下放入对应 PDF。
3. 在 `site/app.js` 的 `LIBRARY.series` 中新增系列或书籍。

### 自动方式（推荐）：comicbook.py 工厂流水线

`scripts/comicbook.py` 是仓库自带的 Python CLI，把"主大纲 → 单本分镜 → 调 image-2
→ 转 JPG → 改 app.js → 部署"全链路串起来，保留 **3 道人工 review gate**。任意
agent（Copilot CLI / Codex / Claude）都可以手动调，它本身不调 LLM——只渲染 prompt
模板、校验 JSON、跑 image-2、改文件。

#### 一次性准备

```powershell
pip install -r scripts\comic_factory\requirements.txt   # jsonschema, Pillow, httpx, azure-identity

# === 默认 provider 走 Azure AI Foundry comic-image2-sweden（推荐）===
az login                                                # 一次性
az account set --subscription efc6ab66-fa38-4648-be7e-d339a1181fc9
# 需要 Cognitive Services OpenAI User + Cognitive Services User 角色
# scope: /subscriptions/.../resourceGroups/comic/providers/Microsoft.CognitiveServices/accounts/comic-image2-sweden
Copy-Item scripts\comic_factory\providers.json.example scripts\comic_factory\providers.json
# 模板默认已指向 comic-image2-sweden + AAD 认证，无需修改即可用

# === Fallback：本机 codex CLI（不需要 Azure RBAC，但速度慢、受 ChatGPT 配额限制）===
codex login                                             # 一次性
```

#### 5 个子命令 / 3 道 gate

```powershell
# ---------- Gate 1: 主大纲 ----------
python scripts\comicbook.py outline-prompt `
    --topic "世界七大奇迹" `
    --slug seven-wonders `
    --books 7 --age 6-8 --page-count 22 `
    --style "warm cinematic painterly children's-book illustration"
# 把输出 prompt 喂给你正在用的 LLM agent，让它返回符合 series.schema.json 的 JSON。
# 把那段 JSON 存为 series.json：

Get-Content series.json | python scripts\comicbook.py series-init --slug seven-wonders --topic "世界七大奇迹"
# ★ Gate 1：检查 scripts\comic_factory\state\seven-wonders\series.json，确认满意再继续

# ---------- Gate 2: 单本书分镜 ----------
python scripts\comicbook.py book-prompt --series seven-wonders --book lighthouse
# 同样把 prompt 喂给 LLM，让它返回 storyboard JSON，然后：

Get-Content storyboard.json | python scripts\comicbook.py book-init --series seven-wonders --book lighthouse
# ★ Gate 2：检查 state\seven-wonders\lighthouse\storyboard.json，逐页 review prompt

# ---------- Gate 3: 生成 + 本地预览 ----------
python scripts\comicbook.py generate `
    --series seven-wonders --book lighthouse `
    --provider custom --concurrency 2       # 默认 = Azure AI Foundry comic-image2-sweden
                                            # concurrency=2 是 deployment 硬上限
                                            # 想 fallback：--provider codex-exec --concurrency 4
# 跑完会写 site/assets/seven-wonders/lighthouse/{cover,page-NN}.{png,jpg}
# 单页重做：--pages cover,page-03,page-07
# 只重做封面：--cover-only
# 顺便出 PDF：--pdf

# ★ Gate 3：本地起 server 预览
cd site; python -m http.server 5176
# 打开 http://localhost:5176 看效果

# ---------- 发布 ----------
python scripts\comicbook.py publish --series seven-wonders --book lighthouse --dry-run
# 看 app.js diff；满意了再正式跑（不带 --dry-run）：
python scripts\comicbook.py publish --series seven-wonders --book lighthouse --approved
# 会自动 patch site\app.js，并只同步这一本书的变更文件到 Azure
# 如果只想 patch 不部署：--no-deploy
```

#### 文件去向

- `scripts/comic_factory/`：工厂 Python 包（schemas、prompts、providers、postprocess、appjs_patch）。
- `scripts/comic_factory/state/<series>/`：主大纲 / 分镜 JSON（gitignored，本地可重跑）。
- `scripts/comic_factory/providers.json`：自定义 image-2 endpoint + 密钥（gitignored）。
- `site/assets/<series>/<book>/`：PNG 原图 + JPG 优化图（沿用现有规范）。
- `site/assets/<series>/pdf/<book>.pdf`：可选 PDF。

#### 注意

- `publish` 只支持 **更新 / 新增已存在系列里的书**。如果是全新系列，请先在
  `site/app.js` 手动加一段空的 series 骨架（含 `id`、`title`、`books: []`），并把
  顶部 `pagePaths` 中的 `seven-wonders` 替换/改写成系列感知的形式，然后再用 CLI
  插入书目。
- 当前默认 image-2 走 `--provider custom` (Azure AI Foundry `comic-image2-sweden`，需 `az login` + Cognitive Services User RBAC)。无 Azure 访问时改 `--provider codex-exec` 走本机 codex CLI（受 ChatGPT 配额限制，速度慢）。


部署使用 Azure Storage static website，当前目标资源组为 `comic`。

## Azure 部署

- Resource group: `comic`
- Location: `eastasia`
- Storage account: `comicreader199280`
- Primary website URL: `https://comicreader199280-cn-fwa9hjdpdpbkdpb0.b02.azurefd.net/`
- Direct Azure Static Website URL: `https://comicreader199280.z7.web.core.windows.net/`

重新同步站点文件：

```powershell
.\scripts\sync-azure.ps1
```

只同步某次 hotfix / 某一本书的变更文件：

```powershell
.\scripts\sync-azure.ps1 `
  -IncludePaths `
    "app.js" `
    "assets/ancient-egypt/tomb-secrets/page-01.jpg" `
    "assets/ancient-egypt/tomb-secrets/page-01.png" `
    "assets/ancient-egypt/tomb-secrets/storyboard.json"
```

传入 `-IncludePaths` 时，脚本会：

- 只上传这些文件（或这些目录下的文件）
- 只 purge 对应的 Front Door 路径
- 不再对整个 `site/` 做全量上传和 `/*` 全站 purge
- Front Door purge 会异步提交，通常比原来的长轮询返回更快

部署脚本会在上传前恢复 Azure Static Website 的关键配置：

- `publicNetworkAccess = Enabled`
- Static Website `indexDocument = index.html`
- Static Website `404 document = 404.html`

上传后会自动清理 Azure Front Door 缓存，并运行 Azure 配置、`$web` Blob 与 Front Door 健康检查；如果主入口的根站点、入口文件、脚本或关键图片无法返回 `200`，脚本会失败。直连 Azure Static Website 域名也会被探测，但该域名在部分网络可能发生连接重置，失败时只输出警告。也可以单独运行：

```powershell
.\scripts\check-azure.ps1
```
