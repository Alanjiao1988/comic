# 漫画书架

这是一个独立静态 Web 应用，用于在 iPad Safari 上阅读家庭漫画书。

## 当前内容

- 世界七大奇迹 / 第一章 / 会醒来的奇迹地图
- 世界七大奇迹 / 第二章 / 金字塔里的力之钥
- 世界七大奇迹 / 第三章 / 会把水送上天空的花园
- 世界七大奇迹 / 第四章 / 奥林匹亚的光之匙
- 世界七大奇迹 / 第五章 / 月光下的结构之匙
- 世界七大奇迹 / 第六章 / 让记忆站起来的陵墓

图片页是主阅读源，进入每本书后的第 1 页也是封面。有 PDF 的书会在页面右上角显示备用入口。

## iPad 阅读优化

- 站点保留 PNG 原图，但阅读器实际加载 JPEG 优化图，当前阅读图片体积约 58 MB。
- 阅读页提供明显的“返回书架”按钮，适合 iPad 触控。
- 阅读器会预载当前页之后的页面，并通过 Service Worker 缓存已读资源，后续翻页和再次打开会更快。

## 本地预览

```powershell
cd C:\Users\alanjiao\projects\comic-reader\site
python -m http.server 5176
```

然后打开 `http://localhost:5176`。

## 新增漫画

1. 在 `site/assets/<series>/<book>/` 下放入 `cover.png` 和 `page-01.png`、`page-02.png` 这样的页面图片。
2. 在 `site/assets/<series>/pdf/` 下放入对应 PDF。
3. 在 `site/app.js` 的 `LIBRARY.series` 中新增系列或书籍。

部署使用 Azure Storage static website，当前目标资源组为 `comic`。

## Azure 部署

- Resource group: `comic`
- Location: `eastasia`
- Storage account: `comicreader199280`
- Website URL: `https://comicreader199280.z7.web.core.windows.net/`

重新同步站点文件：

```powershell
.\scripts\sync-azure.ps1
```
