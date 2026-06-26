# 参考图（references/）— 强制规则

> 这里的图片不是装饰，是 **生成 image_gen 时必须传入的 reference inputs**。
> `scripts/comic_factory/providers/codex_exec.py` 在每次调用 `codex exec` 时会
> 自动用 `-i <path>` 把这里的对应文件挂到模型上下文里。

> 📚 写新书 storyboard 前，请先翻一下 [`references/素材库/`](素材库/README.md) —
> 跨多套书的角色 / 物品 / 风格速查库（4 主角 + 诺诺 + NPC + 道具 + 系列签名 + plaque 演化）。

## 用途

| 文件 | 哪些 job 会用 | 含义 |
|---|---|---|
| `character-poster.png` | 所有 job（封面 + 每页） | 4 个主角（西蒙 / 米拉 / 托比）+ 诺诺（棕色泰迪小狗）的定妆照。**所有图里这 4 个角色必须严格按照这张图来画**：发型、肤色、表情、衣服颜色、配件。 |
| `panel-style.jpg`     | 每一页（page-NN）        | 4 格漫画的版式参考（2×2 黑色细描边格子，左上角"第N组：标题"小木牌，浅米色对话框，温暖电影感儿童绘本质感）。 |
| `cover-style.jpg`     | 仅封面（cover）          | 卷封面的版式参考（横幅+章节标题+小尾巴一行副标题+点亮的金色魔法物体+四个角色围在它周围）。 |

## 严格规则（写进 AGENTS.md）

1. **不要在 prompt 里用文字"描述"主角外观了**。模型已经能看到 `character-poster.png` —— 直接说"see attached character poster" 即可。
2. **比例 16:9**：所有图必须用 `1536x864`（image_gen 会归一到 1672x941，严格 16:9 = 1.778）。
3. **任何角色形象不一致 / 比例不对 = 该图作废，重生**。
4. **如何更新参考图**：
   - 直接覆盖本目录里的同名文件即可，下一次 `generate` 自动生效
   - 不要重命名（codex_exec 写死了这 3 个文件名）

## 文件来源记录

| 文件 | 来源 |
|---|---|
| `character-poster.png` | 用户在 2026-05-18 提供的 `copilot-image-97d652.png` |
| `panel-style.jpg`     | `site/assets/yellow-river-china/well-field-rules/page-14.jpg`（黄河商周篇正文 2×2 四格版式参考）|
| `cover-style.jpg`     | `site/assets/yellow-river-china/well-field-rules/cover.jpg`（黄河商周篇卷封面版式参考）|
