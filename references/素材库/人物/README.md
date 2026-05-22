# 人物总表

> 4 个主角 + 诺诺（小狗）+ 系列特有的 NPC 使者。
> **所有外观以 `references/character-poster.png` 为唯一 ground truth**。
> 详细人设写在 `drafts/<series>/series.json` 的 `character_bible`，本表只做速查。

## 一眼看全

| 角色 | anchor | 年龄 | 招牌色 | 招牌动作 / 道具 |
|---|---|---|---|---|
| 西蒙 / Simon | `simon-scholar-blue-scarf` | ~8 | 蓝绿/蓝灰三角围巾 | 右手握削尖木铅笔，肩挎棕色皮书包，腰挂铜笔 |
| 米拉 / Mira | `mira-guide-orange-scarf` | ~8 | 橘色三角丝巾 | 双手展开莎草纸地图，右肩前粗辫子+米色蝴蝶结 |
| 托比 / Toby | `toby-inventor-olive-suspenders` | ~7 | 蓝灰三角围巾 + 深棕皮匠围裙背带 | 右手举黄铜舵轮/齿轮/小指南针，腰带挂工具皮套+麻绳卷 |
| 诺诺 / Nono | `nono-brown-poodle-bell` | 幼犬 | 巧克力色卷毛 + 深蓝项圈 | 项圈挂铜色太阳/罗盘浮雕吊牌 |

## NPC 速查

| 角色 | anchor | 出现在 | 关键约束 |
|---|---|---|---|
| 托特 / Thoth | `thoth-young-ibis-scribe` | ancient-egypt 全系列 | **必须是 12 岁人类男孩脸**，朱鹭只能出现在头顶帽子状头饰里，**绝不画鸟头** |
| 阿曼 / Aman | `aman-old-farmer` | ancient-egypt 卷一 | 60+ 老农，灰白短胡，褐色头巾，葫芦水壶 |
| 娜拉 / Nara | `nara-priestess-apprentice` | ancient-egypt 卷六 | 14 岁祭司学徒，sidelock of youth 侧辫，珠串项圈 |
| 泥泥 / Nini | `nini-talking-clay-tablet` | two-rivers 全系列 | **会说话的小泥板**——不是人，是手掌大的圆角长方形陶板，表面浮现楔形文字 + 金色光点 |

## 4 主角的"绝不"

不论哪一系列、哪一格：

- 4 个孩子的衣服 **跨系列、跨页面 100% 一致**（不要随季节/场景改）
- 不要给孩子凭空加宠物、配饰、新发型
- 诺诺是**狗**不是人——不要让它说话、穿衣服、双脚直立
- 三个孩子都是**浅褐色皮肤**——一致的种族表征，不要漂白
- 围巾是**三角形**——不要画成长方巾、披肩或斗篷

## prompt-ready snippet（4 主角 + Nono "字符锁"标准段落）

> 这是每张图的标准开场白；直接 paste 到任何 panel prompt 的最前面。
> 来源是 storyboard.json 实际在用的 STRICT CHARACTER LOCK 段。

```
STRICT CHARACTER LOCK (must match every panel):
Simon (simon-scholar-blue-scarf) = brown-skinned 8-year-old boy with brown fluffy short curly hair, cream short-sleeve tunic + dark-brown leather vest + brown leather messenger bag, blue-teal triangular scarf, brown knee shorts, brown strap sandals, often holding a wooden pencil.
Mira (mira-guide-orange-scarf) = brown-skinned 8-year-old girl with black hair in ONE braid over right shoulder, small gold hoop earrings, cream embroidered short-sleeve dress with dark-brown trim and brown belt, orange triangular scarf, brown crossbody bag, brown strap sandals, often holding a papyrus map.
Toby (toby-inventor-olive-suspenders) = brown-skinned 7-year-old boy with black fluffy short curly hair, cream short-sleeve tunic + dark-brown leather artisan apron suspenders, blue-grey triangular scarf, brown leather belt with tool pouch and small rope coil, brown knee shorts, brown strap sandals, often holding a brass gear or compass.
Nono (nono-brown-poodle-bell) = small chocolate-brown teddy poodle puppy with fluffy curly fur, dark-blue collar with bronze sun-disc charm tag.
Do not invent extra characters, animals, props, or pets not in the panel description.
```

更详细的单角色 sheet 见各角色 md。
