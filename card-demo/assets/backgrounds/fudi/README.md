# 福地场景与人物图集

原画由图像网关 `gpt-image-2.6-flare` 生成。仓库工作区 `output/imagegen/fudi-open/` 保存编号 01 至 18 的原始 PNG 和同名提示词 TXT。游戏加载 `card-demo/assets/` 内的成品。下表中的文件名省略了原画扩展名。

## 十域底图

| 原画 | 运行文件 | 区域 |
| --- | --- | --- |
| 01_grove | grove.webp | 青岚灶街 |
| 02_post | post.webp | 旧城邮驿 |
| 03_quarry | quarry.webp | 赤岩钟楼 |
| 04_ruins | ruins.webp | 灵泉记录站 |
| 05_refuge | refuge.webp | 归航救援营 |
| 06_wetland | wetland.webp | 雨灯湿地 |
| 07_causeway | causeway.webp | 断桥驿路 |
| 08_kilnwood | kilnwood.webp | 松烟炭林 |
| 09_archive | archive.webp | 镜沙档案馆 |
| 10_snowridge | snowridge.webp | 霜脊瞭望岭 |

十张底图均为 1536×1024 的无损 WebP。雨灯湿地和断桥驿路在编码前依据通行图合成河道与岸线。打包脚本逐张比对编码前后的 RGB 像素。

`manifest.json` 记录前九域的原图与成品 SHA-256、尺寸、出生点、入口、地标和归一化路线。第一条路两端接同环出口，第二条路末端接跨环出口。实际通行还覆盖开阔地、庭院与可解锁的支路，由 `pixel-art/fudi-routes/build.py` 生成每像素 5 个世界单位的通行图。霜脊瞭望岭沿用 `fudi_maps.gd` 的独立布局，`fudi_landscape.gd` 将雪岭底图与雪地网格交给着色器。

## 首领战场与室内

| 原画 | 拆分顺序 | 成品 |
| --- | --- | --- |
| 11_arenas-A | 左上、右上、左下、右下 | `arenas/H01.webp` 至 `H04.webp` |
| 12_arenas-B | 左上、右上、左下、右下 | `arenas/H05.webp` 至 `H08.webp` |
| 13_halls-a | 从上到下为 ruins、refuge、wetland | 每行左侧为前厅，右侧为内室 |
| 14_halls-b | 从上到下为 causeway、kilnwood、snowridge | 每行左侧为前厅，右侧为内室 |

八张战场图去除拼缝后以最近邻缩放至 768×512。十二张室内图分别缩放上、下半部，拼成 320×144 的 PNG，存放在 `card-demo/assets/fudi/interiors/`，文件名为 `区域名.png` 和 `区域名_inner.png`。

## 主角图集

`15_hero-e` 是草图。实际取帧自 `16_hero-walk`、`17_hero-run`、`18_hero-idle`。`pixel-art/fudi-hero/sequence.py` 去除绿幕，补齐八个方向并对齐握点和染色区域。`traveler.py` 用站姿部件组合出招和闪避动作。

`pixel-art/fudi-hero/bake_traveler.py` 在 `card-demo/assets/characters/hero/` 输出 14 张 PNG 图集，包括 `fudi-traveler`、`fudi-attacks`、`fudi-dodge`、五张持械图集和六张 `fudi-motion-*` 图集。配套的 `fudi-anchors.json` 记录八向行走的脚点。

## 重新打包

在仓库根目录使用安装了 Pillow 和 NumPy 的 Python。保留原画、提示词、现有布局清单与通行图。修改通行范围时先运行第一行，随后重新打包场景，避免河岸与通行边界错位。

```sh
python pixel-art/fudi-routes/build.py
python tools/prepare_fudi_maps.py
python pixel-art/fudi-hero/bake_traveler.py
python tools/assets.py check
```

`assets/registry.json` 逐项登记了 44 张成品的原画来源与 SHA-256。更换素材后需核对对应条目。当前状态为 `review`，作者和发行许可仍待核验。
