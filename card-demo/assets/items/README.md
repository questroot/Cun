# 装备掉落图标

20张160×160运行缩略图由 `card-demo/games/fudi/art-source/物品/` 的三套五部位装备和 `card-demo/games/fudi/art-source/武器/` 的五张武器图生成，文件名与原图一致。装备保留原画深色背景，武器保留透明通道，均等比缩小并居中，不修改原始素材。

重建：`python tools/prepare_loot_icons.py`（从仓库根运行，需要Pillow）。中文名依据文件名和外观暂定，掉落表见 [福地掉落说明](../../../docs/fudi-loot.md)。作者与发行许可尚未核验，资源登记保持draft。
