# 福地声音资源

整套声音含 10 首地图曲和 8 首战斗曲（OGG），另有 5 段环境声与 23 段操作和事件音效（WAV）。

在仓库根目录运行 `python tools/build_fudi_audio.py --polish-sfx` 可离线重建看破、首领转阶段、替身符、机关、陶罐和篝火开匣 6 段短音效。原 22 段 WAV 和配乐文件不会被改写。

配乐由项目原创谱面和 GeneralUser GS 2.0.3 采样音源渲染。地图曲沿用 hybrid-v3 的四小节独奏开场。hybrid-v4 的八首战斗曲从开场就有乐队伴奏，包含覆潮渊君的《潮汐王座》和蚀月狩主的《逐月夜奔》。地图首领半血转阶段时，音乐切到本曲的双声部高潮。

谱面与渲染器：[`fudi_orchestra_scores.py`](../../../../tools/fudi_orchestra_scores.py)、[`build_fudi_orchestra.py`](../../../../tools/build_fudi_orchestra.py)。[整套试听页](../../../../assets/audio/orchestra-listening.html)可试听/下载MIDI；`manifest.json`含段落、声部与校验值。音源[许可原文](../../../../assets/audio/GENERALUSER-LICENSE.txt)及来源已保留，详见[配乐说明](../../../../docs/fudi-audio.md)。游戏“菜单 Esc → 声音”调整音量，原切曲/暂停保留；人工听感待验收。
