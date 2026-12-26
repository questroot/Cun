# 福地背焰

在 Cun 同级目录放置 [Game Workshop](https://github.com/95276657ccc/game-workshop/tree/c5f82a73bc89d0a9b6f494f7907569b9a06341db) 并安装 Node.js 18 或更高版本、Python 和 Pillow 12.3。用 Python 运行 `pixel-art/fudi-fire/build.py` 即可重建 `card-demo/assets/fudi/backfire.png`。检查图位于 `.local/backfire/flames.png`。

程序调用工坊 `fire/brazier`，按帧锚点裁掉火盆与烟，重绘三股火舌、火芯和上升的火星。游戏图集每格 64×64，火根在 (32, 60)。横向 15 帧，纵向依次为三种尺寸、五档火势，每档先背焰再前景火星。游戏读取图集时复用探索时钟，循环周期 1.25 秒。

## 素材与许可

工坊版本为 `c5f82a73bc89d0a9b6f494f7907569b9a06341db`。原创素材条款见 [游戏工坊素材许可协议 1.0](https://github.com/95276657ccc/game-workshop/blob/c5f82a73bc89d0a9b6f494f7907569b9a06341db/ASSET-LICENSE.md)，版权归 CYX（95276657ccc）及相应权利人。此图集供福地游戏及协作者使用，随作品发行。协议涵盖的素材及其改编版不可作为独立素材包或下载服务另行分发。第三方内容沿用其原许可。

本项目仅调用本地渲染器。工具中的 Meowa AI、pixelfx 及 Sprite Fusion 来源见[第三方声明](https://github.com/95276657ccc/game-workshop/blob/c5f82a73bc89d0a9b6f494f7907569b9a06341db/tools/game-workshop/THIRD-PARTY.md)。

## MIT License

Copyright (c) 2026 Meowa AI

Copyright (c) 2026 Patch

Copyright (c) 2026 Hugo Duprez

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
