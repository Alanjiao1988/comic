# 《古埃及篇》系列审核报告

> **系列 slug**：`ancient-egypt`
> **已上架册数**：7
> **总图数**：161（全审）
> **审稿模型**：Claude Opus 4.7 (1M context)
> **结论**：⚠️ 修封面 + 卷 6 之后可继续上架，问题相对最少

---

## 🚨 系列级共性问题（3 类）

| # | 问题 | 影响范围 | 严重度 |
|---|---|---|---|
| 1 | **全 7 卷封面违例**：5 人合影代替单一英雄构图 | 7/7 全部 | 🔴 严重 |
| 2 | 托比围巾色漂移（蓝灰→绿/橄榄），与西蒙容易混淆 | 多卷散发 | 🟡 中 |
| 3 | 古埃及无的器物多次出现（指南针、沙漏） | 卷 5/6/7 散发 | 🔴 严重 |

> **审稿口径说明**：参见 [`README.md`](./README.md) 7 类问题标准。模型自加的背景 NPC（符合古埃及时代/地点）不视为问题。

---

## ✅ 重要的"未发生" bug

- **鸟头神托特 0 次错误** — 最担心的"使者拟人化"在本系列没有发生
- 没有出现 4+ 孩子同框
- 没有不适合 6-8 岁的图像

---

## 🔴 3 处确认的 HARD 错误（按卷+页定位）

> **说明**：以下两类不视为问题 —
> ① **不影响主题的拉丁文字**（如 "Sopdet" 这类单词级文字）
> ② **主角持有的现代/穿越道具**（如托比的磁罗盘 — 孩子们本身是穿越者，带现代道具合理）
>
> 孩子级别难以辨识的历史细节（如奥西里斯戴白冠 hedjet 而非羽冠 Atef）也不列入 HARD，仅 P1/P2 提及。

| # | 卷 | 页 | 错误 | 类型 |
|---|---|---|---|---|
| 1 | 3 | 全册 | 吉萨金字塔被画成阶梯式（家长一眼可辨） | 历史错误 |
| 2 | 6 | p13 | 场景使用**沙漏**（非主角持有，是古埃及场景器物） — 古埃及只有水钟 | 历史错误 |
| 3 | 6 | p22 | 托特头顶**漏画了**朱鹭立饰（孩子靠这个识别托特） | 角色违规 |
| 4 | 全 7 卷 | cover | 5 人合影替代单一英雄构图 | 设计违规 |

---

## 📕 逐卷详细问题清单

### 卷 1 · 尼罗河启程
- p17：对话框出现 "Sopdet" 拉丁字。**按新口径不视为问题**
- 其他页：基础正常

### 卷 2 · 法老与王权
- 基础正常
- 托比围巾在多页偏绿（系列共性）

### 卷 3 · 吉萨与金字塔
- **整册：吉萨金字塔多页被画成阶梯式** — 吉萨大金字塔是直边/光滑面（最初有石灰岩外壳），不是阶梯式
- 知识点正确率高

### 卷 4 · 文字与书吏
- 象形文字基本正确
- 涂改/学童学习场景表现好

### 卷 5 · 神话与众神
- 托比手持磁罗盘（p02/p18/p20）：**按"穿越者带现代道具"标准不视为问题**
- p20 日历盘上的 "N" 字母与阿拉伯数字：**按新口径不视为问题**

### 卷 6 · 死亡与来世
- p07：奥西里斯戴白冠 hedjet 而非羽冠 Atef。**孩子级别不易辨识，仅 P2 锦上添花**
- **p13**：场景使用**沙漏**（**这是场景器物，非主角持有 — 仍视为历史错误**），古埃及只用水钟 clepsydra
- **p22**：托特头顶**朱鹭立饰漏画** — 这是孩子识别托特的关键标志，漏掉后托特看起来像普通鸟头人
- Nara 头顶有时被错加朱鹭立饰，与托特混淆

### 卷 7 · 收束与新启程
- 托比磁罗盘（p13）：**按穿越者标准不视为问题**
- 出现**小狒狒**伙伴反复出场 — 狒狒在古埃及完全合理，但建议正式收编（写入 character_bible）以便后续保持外貌一致

### 全 7 卷封面
- **统一违例**：每卷封面都画成 5 人合影（西蒙/米拉/托比/诺诺/托特），不符合"单一英雄构图"规则
- 建议：每卷封面突出本卷主题（如卷 3 突出大金字塔+一个孩子作前景），托特只在使者出场的某一卷封面

---

## 🏛️ 历史/文物准确性核查

| 主题 | 状态 | 备注 |
|---|---|---|
| 象形文字 | ✅ 对 | 整体准确度高 |
| 神祇形象（除奥西里斯/托特细节） | ✅ 对 | 阿努比斯豺头、荷鲁斯鹰头都正确 |
| 吉萨金字塔 | ❌ 错 | 卷 3 画成阶梯式 |
| 卢克索/卡纳克神庙 | ✅ 对 | 表现良好 |
| 木乃伊制作 | ✅ 对 | 流程基本正确 |
| 计时器物 | ⚠️ 部分 | 卷 6 用沙漏（场景器物，应水钟）；主角持磁罗盘按"穿越者道具"标准不视为问题 |
| 王冠 | ⚠️ 部分 | 奥西里斯应戴 Atef 不是 Hedjet |
| 阿努比斯主持判审场景 | ✅ 对 | 真理之羽+心脏天平正确 |

---

## 🎯 修复优先级

### P0 — 必修
1. **全 7 卷封面重做**：单一英雄构图 + 本卷标志物
2. **卷 6 部分修**：
   - p13 沙漏（场景器物）→ 水钟 clepsydra
   - p22 托特补朱鹭立饰
3. **卷 3 金字塔形态修正**：阶梯式 → 光滑面（家长一眼可辨）

### P1 — 系列级扫页
- 全系列托比围巾色统一为蓝灰
- Nara 头顶不能加朱鹭立饰（避免与托特混淆）
- 卷 7 小狒狒 → 写入 series.json 的 character_bible 锁定外貌（如保留）

### P2 — 锦上添花（孩子级别难辨的历史细节）
- 卷 6 p07 奥西里斯王冠 hedjet → Atef
- 卷 3 吉萨金字塔石灰岩外壳质感强化
- 卷 6 死亡审判场景的真理之羽尺寸标准化

---

## 📝 修正用的系列级 Prompt（中英双语 · 可直接喂给 codex_exec / image-2）

### 中文版

```text
使用附加参考：character-poster.png 作为角色绝对真值；panel-style.jpg 用于正文页；cover-style.jpg 用于封面。
若 cover-style.jpg / panel-style.jpg 与 character-poster.png 冲突，永远以 character-poster.png 为准。

风格：6-8 岁中国儿童水彩漫画。古埃及篇。

角色锚（每张图都必须完全一致）：
- 西蒙：暖棕色卷发、左脸有小痣、蓝绿色围巾。
- 米拉：黑发、右肩一根粗辫、橙色围巾、纸莎草地图。
- 托比：黑色浓密卷发、**蓝灰色围巾**（不许绿、不许橄榄）、工匠围裙背带、工具腰带。
- 诺诺：巧克力棕色玩具贵宾犬，四条腿，深蓝色项圈+圆铜牌。永远不拟人、永远不直立。
- 托特（系列使者）：**朱鹭头**（鸟头），身穿古埃及白短裙+宽项链，手持书吏调色板/芦苇笔。**头顶必须有朱鹭立饰**。永远不被画成全人形。

封面规则：单张 16:9 主英雄构图（不是 5 人合影、不是分镜），突出本卷标志物（卷 3 大金字塔、卷 4 莎草纸书吏、卷 6 死亡审判等）。标题精确为「第N卷：<标题>」金色大字。

正文页规则：16:9 横版 2×2 四格漫画，对话框尽量用简体中文。**允许**：少量符合时代的非中文符号、主角带来的现代道具上的小段文字、单词级拉丁字符。**禁止**：大段乱码、镜像中文、长串无意义字符堆叠。

绝对禁止（古埃及特定）：
- 沙漏作为**场景器物**（古埃及只用水钟 clepsydra；主角自带的不算）
- 吉萨金字塔画成阶梯式（应光滑面/直边）
- 奥西里斯戴白冠 hedjet（应戴羽冠 Atef：双羽+王冠+太阳盘）
- 托特漏画头顶朱鹭立饰
- 把 Nara 或其他角色头顶加上朱鹭立饰（会与托特混淆）
- 托比围巾任何颜色不是蓝灰
- 4 个或以上孩子同框
- 与主角发型/服装高度相似的 NPC

说明：孩子们是穿越者，**他们随身的现代道具**（磁罗盘、笔记本、铅笔、望远镜等）出现在画面里是合理的，不视为穿越违和。

历史锁：
- 神祇正确组合：阿努比斯（豺头/胡狼头）、荷鲁斯（鹰头）、托特（朱鹭头+立饰）、奥西里斯（绿肤+Atef 冠+权杖+连枷）、伊西斯（牛角+日盘）
- 死亡审判：阿努比斯主持，真理之羽（玛阿特之羽）对应心脏天平，旁有阿米特怪兽
- 文字：象形文字必须是真正象形元素（不是天书）；圣书体/僧侣体/世俗体可混用
- 建筑：吉萨大金字塔光滑直边；阶梯金字塔只在塞加拉左塞尔语境出现
- 计时：场景中的计时器物应是日晷或水钟 clepsydra，不要沙漏
- 王冠系统：白冠 hedjet（上埃及）、红冠 deshret（下埃及）、双冠 pschent（合一）、Atef（奥西里斯专属）、Nemes 头巾（图坦卡蒙式）
```

### English version

```text
Use attached references: character-poster.png as ABSOLUTE character ground truth, panel-style.jpg for body pages, cover-style.jpg for covers.
If cover-style.jpg / panel-style.jpg conflict with character-poster.png, ALWAYS defer to character-poster.png.

Style: Chinese children's watercolor comic for ages 6-8. ANCIENT EGYPT series.

Character anchors (MUST be identical in every image):
- Simon: warm brown curly hair, small mole on LEFT cheek, blue-green scarf.
- Mira: black hair in ONE thick braid over RIGHT shoulder, orange scarf, papyrus map.
- Toby: black dense curls, BLUE-GRAY scarf (NEVER green, NEVER olive), craftsman apron suspenders, tool belt.
- Nono: chocolate-brown toy poodle, four legs, dark blue collar with copper tag. NEVER human, NEVER upright.
- Thoth (series messenger): IBIS HEAD (bird head), wearing Egyptian white kilt + broad collar, holding scribe's palette/reed pen. The IBIS CREST on top of his head MUST be drawn. NEVER fully humanoid.

Covers: single 16:9 hero image (NOT a 5-person group photo, NOT panels), featuring the volume's hero artifact (e.g., Vol 3 = Great Pyramid; Vol 4 = scribe with papyrus; Vol 6 = weighing of the heart). Title EXACTLY "第N卷：<标题>".

Body pages: 16:9 horizontal 2x2 comic. Speech bubbles SHOULD use SIMPLIFIED CHINESE. ALLOWED: small amounts of period-appropriate non-Chinese symbols, short text on modern props the time-traveler kids brought, single-word Latin labels. FORBIDDEN: large gibberish blocks, mirrored Chinese, long meaningless character runs.

ABSOLUTELY FORBIDDEN (Egypt-specific):
- Hourglass as a SCENE prop (Egypt used only water clocks / clepsydra; props the kids personally carry don't count)
- Giza pyramids drawn as step pyramids (must be smooth-faced / straight-edged)
- Osiris wearing white crown HEDJET (must wear ATEF: two feathers + crown + sun disc)
- Thoth missing his head ibis crest
- Any other character (especially Nara) having an ibis crest on the head (would confuse with Thoth)
- Toby's scarf in any color other than blue-gray
- 4 or more children in one frame
- NPCs that look too similar to main characters

Note: the kids are TIME-TRAVELERS. Modern objects they personally carry (magnetic compass, notebook, pencil, binoculars, etc.) appearing in frame are intentional and NOT considered anachronisms.

Historical locks:
- Deities: Anubis (jackal head), Horus (falcon head), Thoth (ibis head + crest), Osiris (green skin + Atef crown + crook + flail), Isis (cow horns + sun disc)
- Weighing of the heart: presided by Anubis, feather of Ma'at vs heart on scales, Ammit beast nearby
- Writing: hieroglyphs must use real hieroglyphic elements (no gibberish); hieratic/demotic OK
- Architecture: Giza Great Pyramid is smooth-faced; step pyramids only in Saqqara/Djoser context
- Timekeeping: scene timekeeping props should be sundials or water clock (clepsydra), NOT hourglass
- Crown system: White Hedjet (Upper Egypt), Red Deshret (Lower Egypt), Pschent (double), Atef (Osiris only), Nemes headdress (Tutankhamun-style)
```

---

## 🔁 推荐执行顺序

1. ✅ 先 view 并重生 `references/cover-style.jpg` + `panel-style.jpg`（如需）
2. P0 修：全 7 卷封面 + 卷 6 三页 + 卷 3 金字塔形态
3. P1 系列级扫页：托比围巾 + Nara 朱鹭立饰
4. 发布前用最终质检 prompt 再扫一遍

---

## 🐕 生图错误 + 主角克隆专项扫描（追加发现）

> 扫描日期：2026-05-25 · 扫描模型：Claude Opus 4.7 (1M context) · 覆盖：ancient-egypt 全 7 卷 161/161 图（逐图）

### 诺诺生图错误（按卷+页）

| 卷 | 页 | 格 | 问题 | 严重度 |
|---|---|---|---|---|
| — | — | — | **未发现问题** | — |

诺诺全程 4 条短腿、深蓝项圈+圆形铜牌一致。`tomb-secrets/page-05` 左下曾被怀疑"少腿"，经复核为后腿被身体遮挡的行走姿态，非 bug。

### 主角克隆（按卷+页）

| 卷 | 页 | 格 | 问题 | 严重度 |
|---|---|---|---|---|
| land-survey | page-18 | 格 4（右下） | 画面中部与最右各出现一名"棕色卷发+蓝色围巾"男孩，造型均与西蒙高度一致 | 🟡 中 |
| tomb-secrets | page-18 | 格 3（左下） | 两名拉绳男孩造型几乎一致（同款棕色卷发、蓝绿色围巾、米色上衣、深棕色皮背心+金色工具袋），不像"西蒙+托比"组合，更像两个西蒙 | 🟡 中 |

### 其他显眼生图错误

| 卷 | 页 | 格 | 问题 |
|---|---|---|---|
| — | — | — | **未发现问题** |

### 易混淆但确认无误的画面（参考）

- `mummies-myths/page-09`：朱鹭头饰图特少年 + 墙上朱鹭神壁画 → 设定正常，非克隆
- `land-survey` 整册：戴朱鹭风头饰的成年绳师 NPC → 村庄固定 NPC，非图特克隆
- `tomb-secrets`：棕色小猴 + 蓝脸狒狒 → 两种动物 NPC，非重复

### 小结

- 诺诺多/少腿：**0 处**
- 主角克隆：**2 处**（均为中等严重度）
- 其他生图错误：**0 处**
- **建议返修**：`land-survey/page-18`、`tomb-secrets/page-18`
