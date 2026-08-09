# AGENTS.md — Comic Reader 仓库自带的 agent 操作手册

> 这份文件给任何 AI 编程 agent（Copilot CLI、Codex、Claude Code、Cursor…）读。
> 用户让你"加一本漫画 / 出一套新书 / 给孩子做个 XX 主题"时，**不要**手动搬运
> prompt、改 `app.js`、跑 `az` 命令，而是按下面的流水线驱动
> `scripts/comicbook.py` 这条 CLI。

> **📘 长期规划路线图**：起草新系列前，先读 [`docs/series-roadmap.md`](docs/series-roadmap.md)，它定义了"古文明之旅"整套书的篇章顺序、slug 命名、教育主题线，以及跨篇角色一致性原则。

## 这个 repo 是什么

`comic-reader` 是给小孩看的漫画书阅读站，已部署到
`https://comicreader199280-cn-fwa9hjdpdpbkdpb0.b02.azurefd.net/`。Storage
Static Website origin 只允许 Azure Front Door Premium 通过 Private Link 访问，
`web.core.windows.net` 地址不是公网入口。所有漫画都是用
`gpt-image-2`（通过 OpenAI API 或 codex 内置 image_gen 工具）生成的。
`scripts/comic_factory/` 是把"主题 → 主大纲 → 单本分镜 → image-2 生成 →
JPG 转换 → app.js patch → Azure 部署"全流程自动化的工厂工具。

## 🛑 硬性规则（违反就是 bug）

### 模型路由规则（所有 subagent 必须继承）

- **所有图片审核 / 图片理解 / 图片处理类任务**：优先调用 **Gemini 3.1 Pro Max** 做视觉分析与判断；不要优先使用 GPT 系列模型处理图片。
- **所有图片生成类任务**：先调用 **Claude Opus 4.8** 起草 / 打磨生成提示词、分镜视觉说明与负面约束，再调用项目可用的 **image-2 / gpt-image-2 资源**执行生成。
- **适用范围**：以上模型路由规则适用于 Copilot CLI、Codex、Claude Code、Gemini CLI，以及任何被主 agent 启动的 subagent；subagent 不能自行降级或改用其它模型，除非用户在当前任务中明确批准。

### 参考图驱动（最高优先级）

**`references/` 目录下的图片是所有生成 image 的 ground truth**：

| 文件 | 用于哪些 job | 含义 |
|---|---|---|
| `references/character-poster.png` | 所有 job（封面 + 每页） | 4 个主角（西蒙 / 米拉 / 托比 + 诺诺棕色泰迪小狗）的定妆照 |
| `references/cover-style.jpg`     | 仅封面（cover）          | 系列卷封面的版式参考（横幅+章节标题+四个角色围金色魔法物体）|
| `references/panel-style.jpg`     | 仅正文页（page-NN）      | 4 格漫画的版式参考（2×2 黑色细描边格子，左上角"第N组：标题"小木牌，浅米色对话框）|

- **`scripts/comic_factory/providers/codex_exec.py` 在每次调用 `codex exec` 时
  自动用 `-i FILE` 把对应的参考图挂到模型上下文里**。不需要在 prompt 里再次
  描述这些视觉风格——模型直接 SEE 它们。
- **prompt 文字里不要再写一长串"棕色蓬松短卷发、米白短袖、深棕色背心"之类的角色外观描述**。
  说一句 "see attached character poster" 就够了。多写文字 = 制造 prompt 漂移机会。
- **要替换参考图**：覆盖同名文件即可，下一次 `generate` 自动生效；不要重命名。
- **用户拒绝的图 = 重生**（永远以参考图为准；如果出图与参考图人物不一致，就是该图错了）。

### 风格规则（每张图都要遵守）

1. **正文页 = 16:9 横版 2×2 四格漫画**，按 `references/panel-style.jpg` 的风格：
   - 用 **`1536x864`**（精确 16:9）作为正文页 size——`image_gen` 会自动归一到大约 1672×941。
   - **不要再用 `1536x1024`**（那是 3:2，比例不对）。
   - 4 格布局是 2×2 网格，粗暖棕色边框；左上角小木牌写 `第N组：<章节标题>`，木牌左上角有个小铁锚图标。
   - 对话用浅米色/羊皮纸色软对话框，简体中文文字、不要拉丁字母。
   - 配色调色板：sandstone / lapis-lazuli blue / papyrus cream / nile-green / antique-gold 暖色绘本水彩感。
   - 边框装饰可以带一点点 hieroglyph / 莲花 / 几何花纹。

2. **封面 = 单幅大图 + 画面上有中文章节标题**，按 `references/cover-style.jpg` 的风格：
   - 同样用 **`1536x864`** 横版 16:9。
   - 单幅 hero 构图，不是 4 格网格。
   - 标题文字直接渲染到画面上：大字体 `第N卷：<标题>` 居中或居上，
     金色或暖橘色描边发光，下方可以加一条小卷轴（scroll banner）写副标题。
   - 左上角小木牌写 `古文明穿越之旅 · <子系列名> / 第N卷` 之类的系列标识。
   - 主角们做主体姿势（围在地图前 / 看魔法门 / 手里握钥匙），背景是有金粉颗粒的
     夜空、魔法门、星图、古建筑等"史诗感"元素。

3. **角色形象 100% 锁定到 `references/character-poster.png`**：
   - 西蒙 / Simon, 米拉 / Mira, 托比 / Toby 是 3 个孩子；诺诺 / Nono 是**棕色泰迪小狗（不是人）**。每张图都要和定妆照一模一样。
   - 托特 / Thoth（古埃及文明使者）：**12 岁人类男孩**，棕皮肤，眼线壁画风，
     温和笑容；**头上戴造型化木雕风格的朱鹭头饰**（像帽子，盘在头顶呈朱鹭侧面剪影）——
     **绝不是真鸟头**，男孩的人脸必须完整可见在头饰下方。
   - **绝对不要**画任何 prompt 里没写的人/动物/道具——比如别凭空多画一只猫。
   - **角色细节描述只写在 `drafts/<series>/series.json` 的 `character_bible` 里**，
     不要在每页 prompt 里再抄一遍——参考图已经包揽这件事。

### 工作流规则（按顺序的人工 review gate）

| Gate | 子命令 | 必须做的事 |
|------|--------|-----------|
| ★1 主大纲 review | `outline-prompt` → `series-init` → **写到 `drafts/<slug>/series.json`** | 渲染 prompt → 你自己当 LLM 起草 series JSON → 写盘 → **停下来等用户口头明确批准"大纲 OK"** 才能动 storyboard |
| ★2 分镜 review | `book-prompt` → `book-init` → **写到 `drafts/<slug>/<book>/storyboard.json`** | 同样要等用户对**每一卷**的 storyboard 都说"OK"才可以 generate |
| ★3 视觉 review | `generate --series <s> --book <b>` → **输出在 `drafts/<slug>/<book>/`** | 跑本地 server 让用户预览：`python -m http.server 5176 -d drafts` → `http://localhost:5176/<series>/<book>/`。等用户说"图也 OK" |
| ★4 上线 review | `publish --series <s> --book <b> --approved` | **`--approved` 是必传的硬开关**——没传就 `die()`。传了才会从 `drafts/` 搬到 `site/assets/`、改 `app.js`、跑 `sync-azure.ps1` |

**绝对不允许**：
- 跳过任何一个 gate 自动连跑到底。
- 在用户没明确说 "approved / OK / 上架吧" 之类的话之前调用 `publish --approved`。
- 在没经过 Gate 1（大纲批准）之前调用 `generate`（贵且浪费 image-2 配额）。
- 把 `drafts/` 下的资产 sync 到 Azure。`sync-azure.ps1` 只上传 `site/`。

### 草稿位置（committed 到 git，便于 GitHub 上 review）

```
drafts/                                  ★ git tracked
└── <series-slug>/
    ├── series.json                      系列大纲（character_bible + 卷大纲）
    ├── <book-id>/
    │   ├── storyboard.json              单本分镜（cover + 每页 4 格 prompt）
    │   ├── cover.png / cover.jpg        生成预览
    │   ├── page-01.png / page-01.jpg    ...
    │   └── ...
    └── pdf/
        └── <book-id>.pdf                合订 PDF
```

`scripts/comic_factory/state/` 仍然存在（gitignored），是 CLI 内部缓存的
旧入口；用 `generate` 走新流程后，所有产出直接落在 `drafts/`。

## 一次性环境准备

```powershell
pip install -r scripts/comic_factory/requirements.txt
# image-2 走 HTTP API 时：
$env:OPENAI_API_KEY = "<key>"
# 走本机 codex CLI 时（复用 ChatGPT OAuth 登录，不需要 API key）：
codex login         # 一次性
# 自定义 endpoint：
Copy-Item scripts/comic_factory/providers.json.example scripts/comic_factory/providers.json
# 然后填 endpoint + api_key（已 gitignored）
```

## 标准流程（一本新书从零到上线）

```powershell
cd projects/comic-reader

# --- Gate 1（如果是全新系列才需要）---
python scripts/comicbook.py outline-prompt `
    --topic "<用户给的主题>" --slug <kebab-slug> `
    --books <N> --age 6-8 --page-count 22 --style "<可选风格提示>"
# ↑ 输出整段当 prompt 起草 series JSON
echo $YOUR_SERIES_JSON | python scripts/comicbook.py series-init --slug <slug>
# ★ Gate 1：把 drafts/<slug>/series.json 发给用户 review，等明确批准

# --- Gate 2（每本都要）---
python scripts/comicbook.py book-prompt --series <slug> --book <book-id>
echo $YOUR_STORYBOARD_JSON | python scripts/comicbook.py book-init --series <slug> --book <book-id>
# ★ Gate 2：把 drafts/<slug>/<book-id>/storyboard.json 发给用户 review，等明确批准

# --- Gate 3 视觉 review ---
python scripts/comicbook.py generate --series <slug> --book <book-id> --provider codex-exec --concurrency 4
#   局部重做：--pages cover,page-03,page-17
#   只换封面：--cover-only
#   顺便 PDF：--pdf
# 产物落在 drafts/<slug>/<book-id>/
# ★ Gate 3：python -m http.server 5176 -d drafts → 让用户看图，等明确批准

# --- Gate 4 上线 ---
python scripts/comicbook.py publish --series <slug> --book <book-id> --dry-run
# 给用户看 app.js diff。用户拍板后：
python scripts/comicbook.py publish --series <slug> --book <book-id> --approved
# ↑ --approved 是必传硬开关；它会把 drafts/<slug>/<book-id>/* 搬到
#   site/assets/<slug>/<book-id>/*，patch app.js，跑 sync-azure.ps1
```

## 关键技术约束

1. **`codex-exec` provider 并行安全（concurrency ≥ 2 可用）**。`_rescue_from_cache`
   用全局锁 + 已认领 session_dir 集合保证不会有两个 worker 撞到同一个 cache PNG。
   推荐 `--concurrency 4` 跑批量生成；并行 4 张大约能把生成速度提到 ~3x（不是 4x
   因为 codex agent 也有共享配额）。注意：并行下 **story 映射偶发互换**仍可能发生
   （worker A 拿到 worker B 的 PNG，反之亦然），所以 Gate 3 视觉 review 时要确认
   page-NN.png 的剧情和 storyboard.json 对得上；如果不对，用 `--pages page-NN`
   单页重生即可。
2. **每个 prompt 里第一次出现某角色都要带 anchor**，比如
   `Simon (simon-scholar-blue-scarf)`。否则 image-2 经常画错衣服。
3. **正文每页必须 1536x864 高质（16:9）**；封面也是 1536x864 高质——image_gen 会归一到
   约 1672×941，匹配 `9.1.png` / `cover.png` 参考图比例。**永远不要再用 1536x1024**
   （那是 3:2 比例，不符合参考图）。
4. **失败页用 `--pages` 局部重做**，不要整本重跑（贵且慢）。
5. **`publish --dry-run` 总要先跑一遍**让用户看 app.js diff，再让用户拍板加 `--approved`。
6. **Azure Storage 私网规则**：生产基线固定为
   `publicNetworkAccess=Disabled`、`allowSharedKeyAccess=false`、
   `allowBlobPublicAccess=false`，并由 Front Door Premium 通过 `web` Private Link
   提供正式网站。绝对不要用 policy exemption、临时公网或 Shared Key 绕过它。

   - `publish --approved` 在普通公网终端会因无法访问 Blob 数据面而安全失败。
     此时用 `publish --approved --no-deploy` 完成本地上架步骤，再从能够访问单独
     Storage `blob` Private Endpoint 的 Azure 私网部署执行器运行
     `scripts/sync-azure.ps1`。Front Door 的 `web` Private Link 不能用于上传。
   - **每小时**：Azure Automation Account `comic-auto` 在 RG `comic` 里运行
     `Repair-StorageHealth`，只会收紧 Storage 安全配置、检查 Front Door Premium
     与已批准私链，必要时重新启用现有 AFD endpoint；它不会创建/审批私链或升级 SKU。
   - **每次 deploy**：`sync-azure.ps1` 先调用
     `runbook-azure-health.ps1 -Repair -SkipHttpProbe` 做私有基线预检，再确认部署执行器
     确实可达 `blob` Private Endpoint。任何条件不满足都会终止，不会打开公网。
   - 手工健康检查：`pwsh scripts/runbook-azure-health.ps1`；安全修复仅限
     `pwsh scripts/runbook-azure-health.ps1 -Repair -PurgeFrontDoorOnRepair`。
7. **资源命名约定**：
   - 草稿：`drafts/<series>/<book>/cover.{png,jpg}`、`page-NN.{png,jpg}`、
     PDF 在 `drafts/<series>/pdf/<book>.pdf`。
   - 已上架：`site/assets/<series>/<book>/...`、`site/assets/<series>/pdf/<book>.pdf`。
   - `page-NN` 两位补零，01 起。
8. **`state/` 和 `providers.json` 已 gitignored**，里面有密钥和草稿副本，
   别 commit。Git 上要看的草稿在 `drafts/`。

## 状态目录布局

```
scripts/comic_factory/
├── comicbook.py 由 ../comicbook.py 入口调用
├── core.py                    路径 / slug / 校验 / 模板渲染（含 draft_* 帮助函数）
├── outline.py                 outline-prompt, series-init, book-prompt, book-init
├── generate.py                generate（输出到 drafts/）
├── publish.py                 publish（要求 --approved；从 drafts→site/assets 搬迁）
├── postprocess.py             PNG→JPG / PDF
├── appjs_patch.py             site/app.js 行级 patch（含 dry-run diff）
├── jobs.py                    provider-neutral GenerationJob
├── providers/
│   ├── codex.py               走 ~/.codex/.../image_gen.py generate-batch 子进程（需 OPENAI_API_KEY）
│   ├── codex_exec.py          走 `codex exec` 驱动内置 image_gen（复用 ChatGPT 登录）
│   └── custom.py              httpx POST 用户自有 image-2 endpoint
├── schemas/
│   ├── series.schema.json
│   └── storyboard.schema.json
├── prompts/
│   ├── series_outline.md      由 outline-prompt 渲染
│   └── book_storyboard.md     由 book-prompt 渲染
└── state/                     ★ gitignored，CLI 内部缓存
    └── <slug>/...
```

## 用户经常会问的事 — 直接照做

| 用户说 | 你跑什么 |
|--------|----------|
| "再加一本《XXX》" | 从 Gate 2 开始（series 已批准过） |
| "出一套新书：主题 YYY" | 从 Gate 1 开始 |
| "封面不好看，重画" | `generate --cover-only`（落在 drafts，仍要走 review） |
| "第 3、7、12 页重画" | `generate --pages page-03,page-07,page-12` |
| "我改了 storyboard，重生成那几页" | 同上 |
| "看看 app.js 会怎么改" | `publish --series … --book … --dry-run` |
| "上架吧 / OK 了，发吧 / approved" | `publish --series … --book … --approved` |
| "今天先不部署" | `publish --series … --book … --approved --no-deploy` |
| "撤下某本" | 手改 `site/app.js` 删 book block + `az storage blob delete-batch --pattern "assets/<slug>/<book>/*"` + 重跑 `sync-azure.ps1` |

## 完整用户文档

更细的命令参数、本地预览、Azure 部署说明在仓库根 `README.md` 的"新增漫画 →
自动方式（推荐）"章节。子命令帮助：`python scripts/comicbook.py <cmd> --help`。

