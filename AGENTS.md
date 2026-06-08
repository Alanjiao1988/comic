# AGENTS.md — Comic Reader 仓库自带的 agent 操作手册

> 这份文件给任何 AI 编程 agent（Copilot CLI、Codex、Claude Code、Cursor…）读。
> 用户让你"加一本漫画 / 出一套新书 / 给孩子做个 XX 主题"时，**不要**手动搬运
> prompt、改 `app.js`、跑 `az` 命令，而是按下面的流水线驱动
> `scripts/comicbook.py` 这条 CLI。

> **📘 长期规划路线图**：起草新系列前，先读 [`docs/series-roadmap.md`](docs/series-roadmap.md)，它定义了"古文明之旅"整套书的篇章顺序、slug 命名、教育主题线，以及跨篇角色一致性原则。

## 这个 repo 是什么

`comic-reader` 是给小孩看的漫画书阅读站，已部署到
`https://comicreader199280.z7.web.core.windows.net/`。所有漫画都是用
`gpt-image-2` 生成的。**默认走 Azure AI Foundry**（`comic` 资源组里的
`comic-image2-sweden` deployment，AAD 认证）；`codex exec` 路径仍可用作
fallback，但 ChatGPT 配额比 Azure 紧、速度也更慢。
`scripts/comic_factory/` 是把"主题 → 主大纲 → 单本分镜 → image-2 生成 →
JPG 转换 → app.js patch → Azure 部署"全流程自动化的工厂工具。

## 🛑 硬性规则（违反就是 bug）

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

### 页数弹性（创作优先）

- `22` 页只是默认起点，不是硬指标。起草大纲和分镜时按故事密度决定每卷页数，
  不要为了凑满 / 压到 22 页而添加水页或删掉必要铺垫。
- 如果某卷页数要变，先更新 `drafts/<series>/series.json` 里的
  `books[].page_count`，再同步到 `scripts/comic_factory/state/<series>/series.json`，
  然后再跑 `book-prompt` / `book-init`；`book-init` 会按这个数字校验页数。
- 页数只统计正文页，不含封面；正文页仍必须按 `page-01` 起连续编号。

### 主角参与感（解锁式叙事）

- 单本分镜不能写成主角站在旁边“参观 / 看到 / 听讲”。每卷都要让 Simon、Mira、
  Toby、Nono 主动参与：找线索、画地图、记录、比较、测量、拼模型、排序、
  搬动安全道具或提出假设。
- 每卷应有清晰的“逐步解锁”结构：孩子们完成几个小任务，拿到若干证据钥匙，
  最后合起来打开本卷核心秘密；本地向导只提示，不替孩子直接解答。
- 每页尽量至少让一位主角执行明确动作；连续页面不能只是 NPC 讲解。
- Nono 参与方式是嗅闻、发现、提醒和带路，不说人话、不做人类动作。
- 新增本地向导必须和主角视觉上明显区分；如果画面把本地向导画成第二个
  Mira、第二个 Simon/Toby，或出现任何“双胞胎 / 重复角色”谬误，该图必须重生。

## 一次性环境准备

```powershell
pip install -r scripts/comic_factory/requirements.txt

# === 默认路径：Azure AI Foundry（推荐）===
# 1. 安装 az CLI 并登录到拥有 comic RG 的订阅
az login
az account set --subscription efc6ab66-fa38-4648-be7e-d339a1181fc9

# 2. 确认拥有 RBAC（首次运行需要 owner / sub-admin 赋权）：
#    Cognitive Services OpenAI User + Cognitive Services User on
#    /subscriptions/.../resourceGroups/comic/providers/Microsoft.CognitiveServices/accounts/comic-image2-sweden
az role assignment list --assignee <your-oid> --scope `
  /subscriptions/efc6ab66-fa38-4648-be7e-d339a1181fc9/resourceGroups/comic/providers/Microsoft.CognitiveServices/accounts/comic-image2-sweden

# 3. 拷贝并使用默认 providers.json（已指向 comic-image2-sweden）
Copy-Item scripts/comic_factory/providers.json.example scripts/comic_factory/providers.json
# 默认内容已可直接用；除非你要切到 westus3 或自有 endpoint 才需要编辑

# === Fallback 路径：本机 codex CLI（不需要 Azure RBAC）===
codex login         # 一次性，复用 ChatGPT OAuth
```

### Azure 图像生成资源（订阅内可用的 image-2 部署）

| Account | RG | Region | Deployment | Capacity | Host | 备注 |
|---|---|---|---|---|---|---|
| `winclaw-openai-east2` | `winclaw-openai-rg` | eastus2 | `gpt-image-2` | **9** | `*.openai.azure.com` | ★**当前默认 / 高容量首选**：并发可拉到 6~8，整批 27 张 ~15~20 分钟（≈5×）。需 full endpoint |
| `comic-image2-sweden` | `comic` | swedencentral | `image2` | 2 | `*.cognitiveservices.azure.com` | 项目自有；auto-compose 默认（account+deployment 即可） |
| `comic-image2-wus3` | `comic` | westus3 | `image2` | 1 | `*.cognitiveservices.azure.com` | 项目自有备用 |
| `winclaw-openai-west` | `winclaw-openai-rg` | westus3 | `gpt-image-2` | 1 | `*.openai.azure.com` | 备用；需 full endpoint |

- **四个账号都 `disableLocalAuth=true`**（MCAPS 治理强制），所以**只能走 AAD bearer token**，不可用 api-key。`custom` provider built-in `DefaultAzureCredential` 自动拿 token。**不要把 api_key 写进 providers.json**。
- **⚠ winclaw 账号 host 坑**：`winclaw-openai-*` 只在 `*.openai.azure.com` 上解析，**不是** `*.cognitiveservices.azure.com`。custom provider 的 account+deployment **auto-compose 只会拼 cognitiveservices host → 对 winclaw 会 DNS 失败**。所以用 winclaw 账号时 `providers.json` 必须写**完整 `endpoint`**（见 `providers.json.example` 的 `_alt_highcap_example`），不能用 account/deployment 自动拼。`comic-*` 账号两种 host 都解析，可继续用 auto-compose。
- **RBAC**：用 winclaw-openai-east2 需在该 account scope 上有 `Cognitive Services OpenAI User` + `Cognitive Services User`（数据面角色；订阅 Owner **不含** dataActions，要单独赋）。订阅 Owner 可自助加：
  `az role assignment create --assignee <oid> --role "Cognitive Services OpenAI User" --scope /subscriptions/efc6ab66-fa38-4648-be7e-d339a1181fc9/resourceGroups/winclaw-openai-rg/providers/Microsoft.CognitiveServices/accounts/winclaw-openai-east2`（再加一条 "Cognitive Services User"）。
- 想再多 quota？换上面任意账号的 full endpoint，或在新 region 申请 GlobalStandard.gpt-image-2 limit。


## 标准流程（一本新书从零到上线）

```powershell
cd projects/comic-reader

# --- Gate 1（如果是全新系列才需要）---
python scripts/comicbook.py outline-prompt `
    --topic "<用户给的主题>" --slug <kebab-slug> `
    --books <N> --age 6-8 --page-count <目标页数> --style "<可选风格提示>"
# ↑ 输出整段当 prompt 起草 series JSON
echo $YOUR_SERIES_JSON | python scripts/comicbook.py series-init --slug <slug>
# ★ Gate 1：把 drafts/<slug>/series.json 发给用户 review，等明确批准

# --- Gate 2（每本都要）---
python scripts/comicbook.py book-prompt --series <slug> --book <book-id>
echo $YOUR_STORYBOARD_JSON | python scripts/comicbook.py book-init --series <slug> --book <book-id>
# ★ Gate 2：把 drafts/<slug>/<book-id>/storyboard.json 发给用户 review，等明确批准

# --- Gate 3 视觉 review ---
python scripts/comicbook.py generate --series <slug> --book <book-id> --provider custom --concurrency 6
#   ↑ 默认走 custom = winclaw-openai-east2 (eastus2, cap9, AAD 鉴权；见 providers.json)
#     east2 cap9 → concurrency 6~8 安全；若切回 comic-image2-sweden 则硬上限 2
#   局部重做：--pages cover,page-03,page-17
#   只换封面：--cover-only
#   顺便 PDF：--pdf
#   想 fallback 到 codex CLI：--provider codex-exec --concurrency 4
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

1. **默认走 `custom` provider (Azure AI Foundry)**：
   - **当前默认 = `winclaw-openai-east2`（eastus2, gpt-image-2, capacity=9）→ 约 9 张图 / 60 秒**；备选见上面部署表。
   - `disableLocalAuth=true`，所以**必须用 AAD bearer token**——provider 用 `DefaultAzureCredential` 自动拿。RBAC：用户需要
     `Cognitive Services OpenAI User` + `Cognitive Services User` 两个角色 in 该 account scope（订阅 Owner 不含 dataActions，要单独赋）。
   - **winclaw 账号必须在 `providers.json` 写完整 `endpoint`**（host 是 `*.openai.azure.com`，auto-compose 的 cognitiveservices host 会 DNS 失败）。
   - `concurrency` 取 deployment capacity：east2 用 **6~8**；comic-image2-sweden 上限 2、wus3 上限 1。设过大只会触发 429 backoff（provider 内置最多 6 次重试，每次至少 60s）。
   - east2 下整批 27 张约 **15~20 分钟**；中途 429 会自动 sleep+retry，不必干预。
   - `cover.png` + 每张 `page-NN.png` 是 high quality 1536x864，由 `images/edits` 端点带 2 个参考图（character poster + cover/panel style）。
2. **Fallback：`codex-exec` provider**（受 ChatGPT 配额限制，每张图 5-10 分钟，整本可能跑数小时）。
   并行安全（concurrency ≥ 2 可用）；`_rescue_from_cache` 用全局锁 + 已认领 session_dir 集合保证不会有两个 worker 撞到同一个 cache PNG。注意：并行下 **story 映射偶发互换**仍可能发生
   （worker A 拿到 worker B 的 PNG，反之亦然），所以 Gate 3 视觉 review 时要确认
   page-NN.png 的剧情和 storyboard.json 对得上；如果不对，用 `--pages page-NN`
   单页重生即可。
3. **每个 prompt 里第一次出现某角色都要带 anchor**，比如
   `Simon (simon-scholar-blue-scarf)`。否则 image-2 经常画错衣服。
4. **正文每页必须 1536x864 高质（16:9）**；封面也是 1536x864 高质——image_gen 会归一到
   约 1672×941，匹配 `9.1.png` / `cover.png` 参考图比例。**永远不要再用 1536x1024**
   （那是 3:2 比例，不符合参考图）。
5. **失败页用 `--pages` 局部重做**，不要整本重跑（贵且慢）。
6. **`publish --dry-run` 总要先跑一遍**让用户看 app.js diff，再让用户拍板加 `--approved`。
7. **Azure storage account 网络规则**：第一次 `publish --approved` 报
   "request may be blocked by network rules" 时，等 30 秒重试一次即可
   （`sync-azure.ps1` 第一行会调用 `scripts/runbook-azure-health.ps1 -Repair`，
   把 `publicNetworkAccess` / `defaultAction` / 静态网站 / AFD endpoint
   重新拉回基线；传播需要时间）。手工应急修复：
   `pwsh scripts/runbook-azure-health.ps1 -Repair -PurgeFrontDoorOnRepair`。

   **为什么会被翻**：MCAPS 中央治理（`MCAPSGov-AutomationApp`）从 5-11 起每天
   把 `publicNetworkAccess` 改成 `Disabled`（继承自 Azure_Security_Baseline）。
   同样的治理也会把两个 `comic-image2-*` 账号的 `disableLocalAuth` 设成 `true`——这就是为什么不能用 api-key 而必须 AAD。
   我们**不申请 policy exemption**，而是用兜底自愈：

   - **每小时**：Azure Automation Account `comic-auto` 在 RG `comic` 里跑
     runbook `Repair-StorageHealth`（PowerShell 7.2 + 系统托管身份），
     检测到 drift 就回写。源码在 `scripts/automation/Repair-StorageHealth.ps1`。
     首次/重建用 `pwsh scripts/automation/Setup-AutomationAccount.ps1` 部署
     （幂等；改完 runbook 再跑一次会重新 upload + publish）。
   - **每次 deploy**：`sync-azure.ps1` 第一步就调 `runbook-azure-health.ps1 -Repair`
     做预检自修。
8. **资源命名约定**：
   - 草稿：`drafts/<series>/<book>/cover.{png,jpg}`、`page-NN.{png,jpg}`、
     PDF 在 `drafts/<series>/pdf/<book>.pdf`。
   - 已上架：`site/assets/<series>/<book>/...`、`site/assets/<series>/pdf/<book>.pdf`。
   - `page-NN` 两位补零，01 起。
9. **`state/` 和 `providers.json` 已 gitignored**，里面有密钥和草稿副本，
   别 commit。Git 上要看的草稿在 `drafts/`。`providers.json.example` 是 committed
   的模板。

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
│   ├── codex.py               走 ~/.codex/.../image_gen.py generate-batch 子进程（需 OPENAI_API_KEY；现在基本弃用）
│   ├── codex_exec.py          走 `codex exec` 驱动内置 image_gen（复用 ChatGPT 登录；fallback 路径）
│   └── custom.py              ★ 默认 ★ httpx POST Azure AI Foundry / 任意 OpenAI 兼容 endpoint
│                              支持 AAD (DefaultAzureCredential) 与 api-key 两种认证
│                              自动 compose Azure endpoint（account+deployment）
│                              429 backoff retry，多参考图 multipart 自动挂载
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
