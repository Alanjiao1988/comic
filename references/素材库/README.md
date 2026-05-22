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

## 目录地图

```
references/素材库/
├── README.md                          (你正在看)
├── 人物/
│   ├── README.md                      4 主角总表
│   ├── 西蒙.md / 米拉.md / 托比.md / 诺诺.md
│   ├── 西蒙/ 米拉/ 托比/ 诺诺/        各自的代表性图片
│   ├── 配角/                          托特、阿曼、娜拉、泥泥
│   └── 一致性警告.md                  ⚠ 已知偏差清单
├── 物品/
│   ├── README.md                      物品总表
│   ├── 穿越装置.md                    金色智慧钥匙 / 传送门
│   ├── 西蒙-书包与铜笔.md
│   ├── 米拉-莎草纸地图.md
│   ├── 托比-工具与铜齿轮.md
│   └── 诺诺-项圈与吊牌.md
├── 风格/
│   ├── 封面风格.md                    cover 版式硬规则
│   ├── 封面/                          跨系列代表 cover 图
│   ├── 正文四格风格.md                2×2 panel 硬规则
│   ├── 正文/                          跨系列代表 page 图
│   ├── plaque-演化.md                 ⭐ 木牌 / 石板 / 泥板对比
│   ├── plaque/                        plaque 特写
│   └── 色调-与-灯光.md                3 系列调色板
└── 系列特征/
    ├── seven-wonders.md
    ├── ancient-egypt.md
    ├── two-rivers.md
    └── 跨系列共通要素.md              永远不变的东西
```

## 如何使用（写新书的 3 个场景）

### 场景 A：起一本全新书的 storyboard

1. 先读 `系列特征/<对应系列>.md`：拿到本系列的 chapter_label 模板（木牌/石板/泥板）、调色板、典型背景。
2. 再读 `人物/README.md` 确认 4 主角 anchor 没记错。
3. 把 `物品/穿越装置.md` 里的 prompt snippet 复制进 cover prompt。
4. 写完 storyboard 后 diff 一遍 `人物/一致性警告.md`，避免重复历史踩坑。

### 场景 B：某张图重生效果不一致

1. 对照 `人物/<角色>.md` 检查 anchor 是否写全、是否有歧义描述。
2. 对照 `风格/正文四格风格.md` 检查 plaque、对话框、边框这 3 个老犯错的地方。

### 场景 C：用户说"诺诺画得不像"

→ 直接拿 `人物/诺诺.md` 的"硬约束"段落作为重生 prompt 的强化语句，附带 `references/character-poster.png` 仍由 codex_exec 自动注入。

## 维护方法

- **新增书时**：如果引入了新道具或新 NPC，在 `物品/` 或 `人物/配角/` 加一份 md。
- **新增系列时**：复制 `系列特征/two-rivers.md` 当模板，改对应 plaque 类型、调色板、典型场景。
- **发现漂移时**：补一行进 `人物/一致性警告.md`（high / medium / low）。
- 本库**不参与生成流水线**——它纯粹是给写 storyboard 的人/agent 的参考。改了之后无需 rerun 任何脚本，下次写 prompt 时人去 copy-paste。

## ⚙ 待人工补图清单

由于本次自动整理为节省时间未调用 `codex exec` 补图。以下空缺图位优先级从高到低：

1. **穿越装置** 独立白底特写图（金色智慧钥匙 + 蓝宝石钥头）—— 用于 `物品/穿越装置.md`
2. **诺诺项圈吊牌** 微距特写（铜色太阳/罗盘浮雕）—— 用于 `物品/诺诺-项圈与吊牌.md`
3. **西蒙书包** 几何花纹刻印特写 —— 用于 `物品/西蒙-书包与铜笔.md`
4. **托比工具袋** 内含小工具 + 麻绳卷的特写 —— 用于 `物品/托比-工具与铜齿轮.md`
5. **米拉莎草纸地图** 展开特写 —— 用于 `物品/米拉-莎草纸地图.md`
6. **plaque 三型对比图**（木牌 vs 石板 vs 泥板拼在一张）—— 用于 `风格/plaque-演化.md`

补图 prompt 模板（参考 `codex exec`，1024x1024，白底，单主体，无文字）：

```pwsh
codex --help    # 先确认参数名
codex exec "<英文 prompt>, white background, isolated subject, no text" `
  -i references\character-poster.png `
  -o 素材库\物品\<名>.png `
  --size 1024x1024
```

完成补图后，记得在对应 md 文件顶部加一行：
`⚙ 本图为本素材库新生成补图（codex-exec, <YYYY-MM-DD>）`

## 起源

由 Copilot CLI 子智能体一次性扫描整理而成（2026-05-22）。
扫描范围：`references/*`、`drafts/*/series.json`、`drafts/*/*/storyboard.json`、
`site/assets/{seven-wonders,ancient-egypt}/*/`。
