# drafts/ — 待审核的漫画草稿

这个目录用来**暂存还没经过用户批准的漫画**，让你能在 GitHub 上直接 review
JSON 大纲、storyboard、生成图。`drafts/` 里的任何东西**都不会自动同步到
Azure**——`sync-azure.ps1` 只上传 `site/`。要上线必须显式跑：

```powershell
python scripts/comicbook.py publish --series <slug> --book <book-id> --approved
```

`--approved` 是必传硬开关，没传 publish 会拒绝运行（除非加 `--dry-run` 仅看
diff）。

## 目录结构

```
drafts/
└── <series-slug>/
    ├── series.json                       系列大纲 + 角色 character_bible
    ├── <book-id>/
    │   ├── storyboard.json               单本分镜（cover + 每页 prompt）
    │   ├── cover.png / cover.jpg         生成预览
    │   ├── page-01.png / page-01.jpg     ...
    │   └── ...
    └── pdf/
        └── <book-id>.pdf                 合订 PDF
```

## 怎么 review

### 内容 review（大纲 + 对话）
直接在 GitHub UI 看 JSON。`series.json` 看卷大纲、character_bible；
`<book-id>/storyboard.json` 看每页 4 格的描述和中文对话。

### 视觉 review（图）
在本地起一个静态 server 预览：

```powershell
cd projects/comic-reader
python -m http.server 5176 -d drafts
# 然后浏览 http://localhost:5176/<series-slug>/<book-id>/
```

或者直接在 GitHub 上点开 JPG（PNG 太大会要单独点 "View raw"），PDF 可下载离线翻阅。

## 4 道 review gate（不能跳）

详见 `AGENTS.md` 顶部 "硬性规则"。简短版：

1. **大纲 review**：写完 `series.json` 后停下来等用户口头明确批准"大纲 OK"
2. **分镜 review**：写完每一卷的 `storyboard.json` 后等用户对每一卷各说一次"OK"
3. **视觉 review**：`generate` 出图后等用户看完说"图也 OK"
4. **上线 review**：`publish --approved` 之前用户必须明确说"上架吧 / approved"

## 撤回已上线的书

```powershell
# 1) 删 Azure 上的图片 blob
az storage blob delete-batch --account-name comicreader199280 --auth-mode login \
    --source '$web' --pattern "assets/<series>/<book>/*"
az storage blob delete-batch --account-name comicreader199280 --auth-mode login \
    --source '$web' --pattern "assets/<series>/pdf/<book>.pdf"

# 2) 把本地资产搬回 drafts/ 重新走 review
Move-Item site/assets/<series>/<book>/ drafts/<series>/<book>/
Move-Item site/assets/<series>/pdf/<book>.pdf drafts/<series>/pdf/<book>.pdf

# 3) 手改 site/app.js 删掉那个 book block，跑 sync-azure 更新 app.js
./scripts/sync-azure.ps1
```
