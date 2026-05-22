# 素材库 (Asset Library)

> 跨多套漫画的「**角色 / 物品 / 风格**」一致性参考库。
> 任何新书在 Gate 2（storyboard）落稿前，先来这里查一遍；
> 任何 storyboard prompt 里需要描述角色/道具/风格的地方，
> 都可以直接复制本库里的 **"prompt-ready snippet"** 段落贴进去。

## 这个库是什么

`comic-reader` 已经出了 3 个系列（七大奇迹 / 古埃及 / 两河文明），
每系列 8 本 × 23 张图（cover + 22 页）。每张图都是 image-2 重新生成的，
**风格漂移和角色串戏是头号风险**。这个库把所有"必须保持一致"的视觉
约束集中起来——把它当 storyboard 作者的速查手册。

## 权威源（不要改这些文件）

| 文件 | 作用 |
|---|---|
| `references/character-poster.png` | **唯一的角色 ground truth**。所有 `codex exec` 调用自动用 `-i` 挂载。 |
| `references/cover-style.jpg` | 封面版式 ground truth（取自 `seven-wonders/new-journey/cover`）|
| `references/panel-style.jpg` | 正文 4 格版式 ground truth（取自 `seven-wonders/new-journey/page-01`）|
| `drafts/<series>/series.json` | 每系列的 `character_bible` + `art_style` + `negative_style`。**详细人设写在这里**，不要在 panel prompt 里重复。 |

## 范围（重要边界）

这个库**只放跨故事永久内容**——4 主角、诺诺、品牌道具（金钥匙）、品牌封面/正文版式、跨系列共通规则。

**文明特定的内容（埃及神祇 / 七大奇迹建筑 / 楔形文字 …）不放这里**——
它们由各系列的 `drafts/<series>/series.json`（`character_bible` / `art_style` / `negative_style`）
和每本书的 `drafts/<series>/<book>/storyboard.json` 控制。

## 目录地图

```
references/素材库/
├── README.md                          (你正在看)
├── 共通规则.md                        ⭐ IP 视觉骨架硬规则
├── 人物/
│   ├── README.md                      4 主角总表
│   ├── 西蒙.md / 米拉.md / 托比.md / 诺诺.md
│   ├── 西蒙/ 米拉/ 托比/ 诺诺/        各自的代表性图片
│   └── 一致性警告.md                  ⚠ 已知偏差清单
├── 物品/
│   ├── README.md                      物品总表
│   ├── 穿越装置.md                    金色智慧钥匙 / 传送门
│   ├── 西蒙-书包与铜笔.md
│   ├── 米拉-莎草纸地图.md
│   ├── 托比-工具与铜齿轮.md
│   └── 诺诺-项圈与吊牌.md
└── 风格/
    ├── 封面风格.md                    cover 版式硬规则
    ├── 封面/                          基线 cover 样例
    ├── 正文四格风格.md                2×2 panel 硬规则
    └── 正文/                          基线 page 样例
```

## 如何使用（写新书的 3 个场景）

### 场景 A：起一本全新书的 storyboard

1. 先读 `共通规则.md`：IP 视觉骨架（人物 anchor、比例、plaque、文字、negative prompt）。
2. 再读 `人物/README.md` 确认 4 主角 anchor 没记错。
3. 把 `物品/穿越装置.md` 里的 prompt snippet 复制进 cover prompt。
4. **本系列的 chapter_label 模板（木牌/石板/泥板）、调色板、典型背景**
   → 看 `drafts/<series>/series.json`，本库不重复。
5. 写完 storyboard 后 diff 一遍 `人物/一致性警告.md`，避免重复历史踩坑。

### 场景 B：某张图重生效果不一致

1. 对照 `人物/<角色>.md` 检查 anchor 是否写全、是否有歧义描述。
2. 对照 `风格/正文四格风格.md` 检查 plaque、对话框、边框这 3 个老犯错的地方。

### 场景 C：用户说"诺诺画得不像"

→ 直接拿 `人物/诺诺.md` 的"硬约束"段落作为重生 prompt 的强化语句，附带 `references/character-poster.png` 仍由 codex_exec 自动注入。

## 维护方法

- **新增书时**：如果引入了**跨系列**新道具，才在 `物品/` 加一份 md。
  - 只在某文明出现的道具/NPC（如埃及托特、两河泥泥），写进 `drafts/<series>/series.json` 的 `character_bible`，**不放本库**。
- **新增系列时**：本库基本不动；改 `drafts/<new-series>/series.json` 即可。
- **发现漂移时**：补一行进 `人物/一致性警告.md`（high / medium / low）。
- 本库**不参与生成流水线**——它纯粹是给写 storyboard 的人/agent 的参考。改了之后无需 rerun 任何脚本，下次写 prompt 时人去 copy-paste。
- **图片政策**：跨故事永久内容的视觉锚点已由 `references/` 下 3 张 ground-truth 图（`character-poster.png`/`cover-style.jpg`/`panel-style.jpg`）锁定。本库以**文字 spec 为主**，不追加额外参考图。

## 起源

由 Copilot CLI 子智能体一次性扫描整理而成（2026-05-22），
随后按"只放跨故事永久内容"原则修剪了文明特定内容。
扫描范围：`references/*`、`drafts/*/series.json`、`drafts/*/*/storyboard.json`、
`site/assets/{seven-wonders,ancient-egypt}/*/`。
