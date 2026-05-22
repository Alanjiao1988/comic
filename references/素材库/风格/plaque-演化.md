# Plaque 演化（木牌 / 石板 / 泥板）

> 每个正文页**左上角第一格**必须有一块写着 `第N组：<章节标题>` 的小 plaque，
> 左上角带小铁锚 icon。这是整个 IP 的视觉签名之一。
> **不同系列的 plaque 材质不同，但布局和文字格式一致。**

## 三型 plaque 对照表

| 系列 | 材质 | 配色 | 风格 | prompt 关键字 |
|---|---|---|---|---|
| **seven-wonders** | 木牌（warm wooden plank） | 暖棕木色，浅木纹 | 小**木牌**，圆角 / 矩形，木纹细腻 | `small wooden plaque` |
| **ancient-egypt** | 木牌 / 沙岩石板混用（实际多为木牌） | 暖棕 + 少量沙岩米色 | 木质为主，偶用浅沙岩石板（取决于场景） | `small wooden plaque`（多） / `small sandstone plaque`（少） |
| **two-rivers** | 泥板 / 陶板（clay tablet） | warm-brown clay，带细裂纹和压痕 | 圆角小**泥板**，与"泥泥"NPC 同材质，呼应苏美尔书写文化 | `small clay-tablet plaque` |

> 实际从 `series.json/art_style` 取证：
> - ancient-egypt: "small wooden plaque labelled '第N组：<chapter title>' with a tiny iron anchor icon"
> - two-rivers: "small clay-tablet plaque labelled '第N组：<chapter title>' with a tiny reed-stylus icon"
> - seven-wonders: 沿用 `references/panel-style.jpg`（wooden plaque）

## icon 微调

| 系列 | icon | 含义 |
|---|---|---|
| seven-wonders | **小铁锚** (iron anchor) | 七大奇迹包含港口/航海主题（亚历山大灯塔、罗德岛太阳神） |
| ancient-egypt | **小铁锚** (iron anchor) | 沿用 brand 视觉，与"穿越之旅"航行感呼应 |
| two-rivers | **小芦苇笔** (reed stylus) | 楔形文字工具，呼应泥板材质 |

## 三型代表特写图

在 `references/素材库/风格/plaque/` 目录下，已自动裁出左上四分之一（包含 plaque）：

- `seven-wonders_new-journey_page-01_plaque.jpg` — 木牌 + 铁锚 icon（基线参考）
- `seven-wonders_pyramids_page-01_plaque.jpg` — 木牌延续
- `ancient-egypt_nile-flood_page-01_plaque.jpg` — 古埃及木牌（带 hieroglyph 边框纹饰）
- `ancient-egypt_hieroglyphs_page-01_plaque.jpg` — 古埃及木牌（更多石刻感）

> two-rivers 尚未上架到 `site/assets/`，泥板 plaque 实物可在
> `drafts/two-rivers/uruk-first-city/page-01.png` 直接查看。

## prompt 硬约束（必须写进每页 prompt）

```
Top-left [wooden / sandstone / clay-tablet] plaque '第N组：<chapter title>' with a tiny [iron anchor / reed stylus] icon. 
PLAQUE APPEARS ONLY ONCE, in the top-left corner of panel 1 (the top-left panel). 
The other three panels MUST NOT contain any plaque.
```

> 最后那两句"plaque only in panel 1" 是踩了 `uruk-first-city/page-06` 那次坑之后总结出来的硬约束，
> 后续两河系列每页 prompt 都加了。**新书必须沿用**。

## ⚙ 待补图

- 把 3 型 plaque 拼成一张三联横图（木牌 | 木牌 | 泥板），便于直观对比
