# AGENTS.md — Comic Reader 仓库自带的 agent 操作手册

> 这份文件给任何 AI 编程 agent（Copilot CLI、Codex、Claude Code、Cursor…）读。
> 用户让你"加一本漫画 / 出一套新书 / 给孩子做个 XX 主题"时，**不要**手动搬运
> prompt、改 `app.js`、跑 `az` 命令，而是按下面的流水线驱动
> `scripts/comicbook.py` 这条 CLI。

## 这个 repo 是什么

`comic-reader` 是给小孩看的漫画书阅读站，已部署到
`https://comicreader199280.z7.web.core.windows.net/`。所有漫画都是用
`gpt-image-2` 生成的。`scripts/comic_factory/` 是把"主题 → 主大纲 → 单本分镜 →
image-2 生成 → JPG 转换 → app.js patch → Azure 部署"全流程自动化的工厂工具。

## 一次性环境准备

```powershell
pip install -r scripts/comic_factory/requirements.txt
# image-2 走 codex CLI 时需要：
$env:OPENAI_API_KEY = "<key>"
# 走用户自己的 image-2 HTTP 接口时（可选）：
Copy-Item scripts/comic_factory/providers.json.example scripts/comic_factory/providers.json
# 然后让用户填 endpoint + api_key（已 gitignored）
```

## 3 道人工 review gate（不能跳）

| Gate | 子命令 | 你（agent）该做的事 |
|------|--------|---------------------|
| ★1 主大纲 | `outline-prompt` → `series-init` | 渲染 prompt → 你自己当 LLM 起草 series JSON → `series-init` 写盘 → **停下来让用户 review `state/<slug>/series.json`** |
| ★2 单本分镜 | `book-prompt` → `book-init` | 渲染 prompt → 起草 storyboard JSON → `book-init` 写盘 → **停下来让用户 review storyboard** |
| ★3 生成预览 | `generate` | 调 image-2 → 写 PNG/JPG → **告诉用户起本地 server 预览，确认后再 publish** |

## 标准流程（对每本新书走一遍）

> 假设用户说"再来一本《亚历山大灯塔》"，series 是已经存在的 `seven-wonders`，
> book id 你定为 `lighthouse`。

```powershell
cd projects/comic-reader   # 或 repo 根，取决于 clone 位置

# --- Gate 1（如果是全新系列才需要）---
python scripts/comicbook.py outline-prompt `
    --topic "<用户给的主题>" --slug <kebab-slug> `
    --books <N> --age 6-8 --page-count 22 `
    --style "<可选风格提示>"
# ↑ 把输出整段当成你自己的 LLM prompt，生成符合 schemas/series.schema.json 的 JSON
# ↑ 你也可以直接照模板自己写，不需要真的喂给另一个 LLM
echo $YOUR_SERIES_JSON | python scripts/comicbook.py series-init --slug <slug>
# ★ Gate 1：让用户 review state/<slug>/series.json

# --- Gate 2 ---
python scripts/comicbook.py book-prompt --series <slug> --book <book-id>
# ↑ 渲染分镜 prompt，照它要求生成 storyboard JSON（cover + page_count 页）
echo $YOUR_STORYBOARD_JSON | python scripts/comicbook.py book-init --series <slug> --book <book-id>
# ★ Gate 2：让用户 review state/<slug>/<book-id>/storyboard.json

# --- Gate 3 ---
python scripts/comicbook.py generate --series <slug> --book <book-id> --provider codex
#   局部重做：--pages cover,page-03,page-17
#   只换封面：--cover-only
#   顺便 PDF：--pdf
#   用自定义接口：--provider custom
# ★ Gate 3：让用户在 site/ 起 http.server 5176 预览

# --- 发布 ---
python scripts/comicbook.py publish --series <slug> --book <book-id> --dry-run
# 给用户看 app.js diff，用户确认后：
python scripts/comicbook.py publish --series <slug> --book <book-id>
```

## 关键规则

1. **每道 gate 必须停下来等用户确认**。不要自动连跑 4 步。即使用户说"全程自动"，
   也要在 `series-init`、`book-init`、`generate` 之后各停一次，让人验收。
2. **CLI 本身不调 LLM**，prompt 模板 + JSON Schema 校验。LLM 那一步是你（agent）干。
   你可以读 `scripts/comic_factory/prompts/series_outline.md` 和
   `book_storyboard.md` 了解 schema 要求。
3. **永远不要修改** `~/.codex/skills/.system/imagegen/scripts/image_gen.py`，它只
   被当成子进程调。
4. **`publish` 只支持已存在的 series**。如果用户开新系列，先在 `site/app.js` 里
   手加一个空 series 骨架（含 `id`、`title`、`books: []`），并把顶部
   `pagePaths` 中硬编码的 `seven-wonders` 替换成系列感知形式，然后再用 CLI 插书。
5. **失败页用 `--pages` 局部重做**，不要整本重跑（贵且慢）。
6. **`--dry-run` 贯穿**：生成前、发布前都先 dry-run 一遍，再让用户拍板。
7. **资源命名**：`site/assets/<series>/<book>/cover.{png,jpg}` 和
   `page-NN.{png,jpg}`（NN 从 01 起，两位补零）。PDF 在
   `site/assets/<series>/pdf/<book>.pdf`。
8. **state/ 和 providers.json 已 gitignored**，里面有密钥和草稿，别 commit 进去。

## 状态目录布局

```
scripts/comic_factory/
├── comicbook.py 由 ../comicbook.py 入口调用
├── core.py                    路径 / slug / 校验 / 模板渲染
├── outline.py                 outline-prompt, series-init, book-prompt, book-init
├── generate.py                generate
├── publish.py                 publish
├── postprocess.py             PNG→JPG / PDF
├── appjs_patch.py             site/app.js 行级 patch（含 dry-run diff）
├── jobs.py                    provider-neutral GenerationJob
├── providers/
│   ├── codex.py               走 ~/.codex/.../image_gen.py generate-batch 子进程
│   └── custom.py              httpx POST 用户自有 image-2 endpoint
├── schemas/
│   ├── series.schema.json
│   └── storyboard.schema.json
├── prompts/
│   ├── series_outline.md      由 outline-prompt 渲染
│   └── book_storyboard.md     由 book-prompt 渲染
├── providers.json.example     复制成 providers.json 再填密钥
├── requirements.txt
└── state/                     ★ gitignored
    └── <slug>/
        ├── series.json
        └── <book-id>/
            └── storyboard.json
```

## 用户经常会问的事 — 直接照做

| 用户说 | 你跑什么 |
|--------|----------|
| "再加一本《XXX》" | 从 Gate 2 开始（series 已存在） |
| "出一套新书：主题 YYY" | 从 Gate 1 开始 |
| "封面不好看，重画" | `generate --cover-only` |
| "第 3、7、12 页重画" | `generate --pages page-03,page-07,page-12` |
| "我改了 storyboard，重生成那几页" | 同上 |
| "顺便给我个 PDF" | `generate --pdf` 或先 generate 完单独的 PDF 合成步骤 |
| "看看 app.js 会怎么改" | `publish --dry-run` |
| "改 metadata 不重画图" | 手改 `state/<slug>/series.json` → `publish` |
| "今天先不部署" | `publish --no-deploy` |

## 完整用户文档

更细的命令参数、本地预览、azure 部署说明在仓库根 `README.md` 的"新增漫画 →
自动方式（推荐）"章节。子命令帮助：`python scripts/comicbook.py <cmd> --help`。
