# 《福地》收敛打磨与发布准备执行方案 · 2026-12-27

> [!IMPORTANT]
> **2026-12-27 已按推荐项实施。** 下文保留原方案与备选项。测试环境、实际采样与人工验收边界见[共享项目状态](../PROJECT_STATUS.md)。

## 实施结果

- A　退出时释放音频，测试清理未挂载的临时节点。音频、天气、进度、建筑、掉落、NPC 和首领套件把泄漏诊断作为失败条件。三个 6 秒场景的流畅档 P95 均下降，雨灯湿地最慢帧增加 0.44 毫秒。[帧时记录](weather-system.md#画面性能与帧时采样)限于本机独显。
- B　[Esc 菜单](fudi-refinements.md#操作与新手提示)默认标准画面、关闭鼠标辅助，开启后左键指向斩击、右键闪避。四条提示的完成记录随本轮保存。实现时工程已是 v6，沿用 v6 和可选字段 `hints_seen`，保留旧档读取。
- C　地图首杀保底上衣。湿地、炭林的守箱战独立判定，触发异变掉落后从对应五件池抽取。新局生命按[八首领模型](fudi-balance-model-2026-12-27.md)调整，旧档已有首领保持原上限与战果。普通与试炼的实战、收支及操作偏差见[开荒记录](fudi-balance-playtest-2026-12-27.md)。
- D　本轮采用轻量版。增加六个动作音效，原 22 段不变。本次提交沿用 16 首原配乐，H07、H08 分别以 0.89 和 1.12 倍音高区分。同期另行制作的独立配乐不计入本次提交。
- E　按主题在本机提交。星纹石庭保留原入口，未接入福地。没有推送远端。

## 基线与原则

截至 2026-12-27，福地已落地 [下一阶段玩法优化三阶段](fudi-gameplay-plan-2026-12-27.md)（看破反击、`1/2` 快捷补给、`K/I` 锥形吸附、武器×新武学联动、10 位 NPC 实质回报、灶街首箱保底、外环快传解锁、首领半血转阶段与险境试炼）、两种篝火小游戏、两位新首领 `H07 覆潮渊君 / H08 蚀月狩主`、`s4 覆潮 / s5 蚀月` 与五套纸娃娃染衣披风，以及铸造大殿室内修复。

本阶段原则：**暂停继续堆叠大型新系统，重心转向「稳帧清泄漏、操作减负、经济与难度校准、听觉抛光、版本交付收口」。**

---

## 五阶段排期总览

| 阶段 | 优先级 | 核心目标 | 主要涉及文件 | 存档兼容性 | 验收入口 |
| --- | --- | --- | --- | --- | --- |
| **Stage A**<br>稳帧与清泄漏 | **P0** | 清零退出对象/音频释放警告；新增「标准 / 流畅」画面性能档位 | [fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd)、[fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd)、[fudi_lighting.gdshader](../card-demo/scripts/scenes/fudi_lighting.gdshader)、[fudi_terrain.gdshader](../card-demo/scripts/scenes/fudi_terrain.gdshader)、[fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd) | 零存档结构变更（性能档位仅存本机偏好或当前会话） | `audio`、`weather`、`fudi-progress -Render`、6 秒帧时采样 |
| **Stage B**<br>操作减负与微引导 | **P0** | 可选「鼠标辅助战斗」开关；4 条“用过即灭”的情景微引导 | [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd) | 沿用 `v5`，仅按需新增可选位掩码 `hints_seen` | `fudi-refinements -Render`、`exploration -Render`、`play_mcp` 走查 |
| **Stage C**<br>经济与 8 首领平衡 | **P1** | 统一 `H07/H08` 掉落与定位；无 GM 40–60 分钟全程试玩并校准曲线 | [boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)、[loot_catalog.gd](../card-demo/scripts/scenes/loot_catalog.gd)、[npc_shop_catalog.gd](../card-demo/scripts/scenes/npc_shop_catalog.gd)、[exploration_catalog.gd](../card-demo/scripts/scenes/exploration_catalog.gd)、[离线试剑台](../tools/fudi-duel/index.html) | 零存档结构变更 | 试剑台 Node 对照、`boss -Render`、真人开荒平衡报告 |
| **Stage D**<br>音效与配乐抛光 | **P1** | 补齐 6 个高感知专属短音效；提升 `H07/H08` 战斗配乐辨识度 | [fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd)、[build_fudi_audio.py](../tools/build_fudi_audio.py)、[fudi_orchestra_scores.py](../tools/fudi_orchestra_scores.py) | 零存档结构变更 | `audio -Render`、`tools/check_fudi_scores.py` |
| **Stage E**<br>交付收口与整合 | **P2** | 补齐最新改动回归并拆批提交；可选接入星纹石庭隐藏入口 | [PROJECT_STATUS.md](../PROJECT_STATUS.md)、相关 `docs/fudi-*.md`、[StoneCourt.tscn](../card-demo/scenes/StoneCourt.tscn) | 零破坏 | 全套受影响 `-Render` 回归、`tools/check_docs.py` |

**推荐执行顺序**：Stage A → Stage B → Stage C → Stage D → Stage E。

---

## Stage A：画质流畅档与退出对象泄漏清零（P0，工程稳定性优先）

### A.1 清零进程退出时的音频对象与 `ColorRect` 释放警告

- **已定位线索**：
  - [PROJECT_STATUS.md](../PROJECT_STATUS.md) 多次回归记录指出退出时存在「音频对象警告」与「`ColorRect` 释放警告」；
  - 核查 [fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd) 可见：`stream()` 通过 `sound.duplicate()` 生成了独立副本并缓存在 `cache` 字典中，但脚本没有 `_exit_tree()` 主动停止播放器、清空 `stream` 引用与 `cache`；
  - 核查 [fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd) 与 [fudi_cycle_smoke.gd](../card-demo/scripts/tests/fudi_cycle_smoke.gd) 等文件，部分动态创建的 `ColorRect.new()`、`ShaderMaterial.new()` 或脱离节点树的测试夹具可能未随退出显式释放。
- **执行步骤**：
  1. 在 [fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd) 新增 `_exit_tree()`：遍历并停止全部 `music` / `ambient` / `voices` 播放器，将 `p.stream = null`，随后调用 `cache.clear()`；
  2. 全面排查 `card-demo/scripts/scenes/fudi*.gd` 与 `card-demo/scripts/tests/fudi_*_smoke.gd` 中所有 `ColorRect.new()`、`ShaderMaterial.new()` 及未挂载至场景树的临时节点，确保均纳入节点树或在退出/测试结束前显式 `free()`；
  3. 使用 Godot `--verbose` 复跑 `tests/audio.tests.ps1`、`tests/weather.tests.ps1` 与 `tests/fudi-progress.tests.ps1`，以退出日志 **`0 ObjectDB instances leaked`、`0 resources still in use`** 为硬门槛。

### A.2 增加「画面性能：标准 / 流畅」档位开关

- **已核查着色器与渲染入口**：
  - [fudi_lighting.gdshader](../card-demo/scripts/scenes/fudi_lighting.gdshader)：`water`、`count`、`lights[32]`；
  - [fudi_terrain.gdshader](../card-demo/scripts/scenes/fudi_terrain.gdshader)：`wind`、`rain`、`wetness`、`lantern_count`；
  - [fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd)：`overlay`、`facade`；
  - [fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)：天气粒子与雪地足迹绘制。
- **执行步骤**：
  1. 在 [fudi.gd](../card-demo/scripts/scenes/fudi.gd) 的 `Esc` 探索菜单新增「画面性能：标准 / 流畅」切换按钮（不改全局引擎配置或灵伴存档，默认「标准」）；
  2. 切换到「流畅」档时，仅降载装饰性像素通道：
     - `fudi_lighting.gdshader` 关闭水面反射（`water = false`）并将光源上限压至 `8`（或允许关闭全屏 `overlay` 后处理）；
     - `fudi_terrain.gdshader` 将 `wind = 0.0` 并关闭雨圈采样；
     - `fudi_weather.gd` 减半天气粒子密度并降低雪地足迹留存频次；
     - **保持所有战斗预警、碰撞边界、战争迷雾与互动提示 100% 不变**，确保两档游戏公平性与逻辑一致。
  3. **性能验收**：在 `1280×720` 下对比「标准 / 流畅」两档在青岚灶街首领战、雨灯湿地雷雨与松烟炭林疾风各 6 秒脚本采样的 P95 帧时与最慢帧（核对低配/核显可稳定运行），并补充“切换流畅档不影响碰撞/预警/判伤”回归断言。

---

## Stage B：操作减负与前 5 分钟情景微引导（P0，降低上手门槛）

### B.1 可选「鼠标辅助战斗」开关

- **现状问题**：当前快捷键已达 14+ 个（`WASD` + `Space` + `J/K/L/U/I/O` + `1/2` + `E` + `F` + `M/B/C/V/Esc`），纯键盘右手同时负责 6 个攻击键、补给与闪避容易按串。
- **执行步骤**：
  1. 在 [fudi.gd](../card-demo/scripts/scenes/fudi.gd) 的 `Esc` 菜单新增开关 **`鼠标辅助出招：关 / 开`**（默认关闭，确保不破坏既有纯键盘与 `play_mcp` 回归）；
  2. 开启后，当指针位于 `world_view` 区域内且非模态暂停、未命中 HUD 按钮时：
     - 鼠标左键按下：按角色到指针的世界方向更新 `facing`，触发 `attack("j")`（复用三段连斩与预输入逻辑）；
     - 鼠标右键按下：触发 `_dodge()`（或按指针方向释放 `attack("k")`，见文末拍板项）。
  3. 在 [fudi_refinements_smoke.gd](../card-demo/scripts/tests/fudi_refinements_smoke.gd) 补充断言：开关关闭时不拦截鼠标点击、开关开启后朝向与出招正确、点击 HUD 按钮与模态暂停期间不穿透触发攻击。

### B.2 触发式轻量微引导（不弹窗、不打断操作）

- **设计原则**：只保留 4 条“触发一次并完成即永久熄灭”的轻提示，状态存入 `v5` 可选位掩码 `hints_seen`（旧档缺省跳过已完成项，不强制复读）：
  1. 开局进入青岚灶街 20 秒内未与旧灶台交互：在灶台方向轻提示「靠近旧灶台按 E 接取主线」；
  2. 首次拾取任意装备但尚未打开 `C` 面板：右上 `装备 C` 按钮缓慢脉冲描边，打开一次即熄灭；
  3. 首次拥有可用武学点（`MartialArts.points(...) > 0`）且未按过 `V`：提示 `武学 V` 可学习新招，打开一次即熄灭；
  4. 首次受击或闪避后于底部短暂提示一次：「空格闪身避击可触发看破反击（回蓝 + 强化斩）」。
- **涉及文件**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)。

---

## Stage C：全流程经济与 8 首领数值平衡校准（P1，数据驱动调参）

### C.1 统一 `H07 / H08` 与前 6 首领的掉落与定位

- **已核查现状**：
  - [loot_catalog.gd](../card-demo/scripts/scenes/loot_catalog.gd) 中 `H01–H06` 均从各自 6 件池（5 件套装 + 1 把武器）随机必掉 1 件，而 `H07 覆潮渊君` 与 `H08 蚀月狩主` 当前固定只掉 `s4-top` / `s5-top`；
  - [boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd) 中 8 只首领血量从 `H02`（`220`）跨度到 `H07`（`420`），接近两倍。
- **执行步骤**：
  1. 评审并统一 `H07 / H08` 掉落策略（推荐：首杀必掉对应上衣以解锁新披风外观，重复/后续或池内扩展为 `s4` / `s5` 完整套装池，详见文末拍板项）；
  2. 使用 [离线试剑台](../tools/fudi-duel/index.html) 分别测算「白板 / 1 套+0 / 满套+5 / 异变+10」四档配装对 `H01–H08` 的连续命中击破时间（TTK），结合实战走位系数（约 `×1.6–×2.0`）校准目标区间：
     - 内环首领（`H02` / `H06` / `H03`）：`35–55` 秒；
     - 外环首领（`H01` / `H05` / `H04`）：`55–85` 秒；
     - 高阶首领（`H07` / `H08`）：`75–110` 秒。

### C.2 一局 40–60 分钟无 GM 全程开荒试玩与调参

- **采样指标**（使用隔离新档，结果落盘至新建报告如 `docs/fudi-balance-playtest-2026-12-XX.md`）：
  - **灵晶收支比**：统计采集 + 祝婶 + 10 位 NPC 回报 + 2 种篝火小游戏 + 商人回收总产出，对比商店购装/耗材/重伤重整总消耗，防止严重通胀或前期卡钱；
  - **峰值秒伤检查**：验证「看破反击 + 暖绒锐锋膏 + 易伤契约 + 武器联动」叠满时是否过度秒杀旧首领；
  - **难度区分度**：对比普通模式与险境试炼的通关时长、重伤次数与补给耗尽频率。
- **调参边界**：仅调整数据表常量（[boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)、[npc_shop_catalog.gd](../card-demo/scripts/scenes/npc_shop_catalog.gd)、[exploration_catalog.gd](../card-demo/scripts/scenes/exploration_catalog.gd)），并同步更新 [离线试剑台](../tools/fudi-duel/index.html) 与 Node 公式校验脚本，不改存档结构。

---

## Stage D：高感知专属短音效与 `H07 / H08` 配乐辨识度（P1，提升反馈质感）

### D.1 补齐 6 个高频关键短音效

- **现状**：[fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd) 目前用 `cast` / `discovery` / `pickup` 复用过多新机制反馈，高光时刻缺乏听觉记忆点。
- **新增短音效清单**（`22050 Hz / 16-bit WAV`，沿用 [build_fudi_audio.py](../tools/build_fudi_audio.py) 离线合成，不联网，**保留原有 22 段音效逐字节不变**）：
  1. `sfx/evade_counter.wav`：完美闪避「看破」清脆金石鸣音；
  2. `sfx/boss_phase.wav`：首领半血转阶段低沉震响；
  3. `sfx/talisman_break.wav`：替身符碎裂保命清音；
  4. `sfx/mechanism.wav`：室内汽阀、升降梯、水闸与镜阵机关声；
  5. `sfx/pot_break.wav`：陶罐击碎脆响；
  6. `sfx/camp_deal.wav`：篝火小游戏开匣与成交提示音。

### D.2 `H07 / H08` 首领配乐辨识度

- **已核查现状**：[fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd) 当前将 `H07` 映射到 `boss_H03`、将 `H08` 映射到 `boss_H02`（复用旧首领战曲）。
- **可选方案**：
  - **完整版**：在 [fudi_orchestra_scores.py](../tools/fudi_orchestra_scores.py) 中按既定 GeneralUser GS 2.0.3 渲染管线补写 2 首独立首领曲——`H07 覆潮渊君`（深海潮涌主题）与 `H08 蚀月狩主`（暗夜高速追猎主题），发布至 `card-demo/assets/audio/music/` 并跑 `tools/check_fudi_scores.py`；
  - **轻量版**：暂不新增大体积 OGG，仅在 `fudi_audio.gd` 中通过独立音高/混音区分并登记为后续资产项。

---

## Stage E：交付收口、文档同步与星纹石庭整合（P2）

### E.1 里程碑回归与版本提交收口

- 补齐 2026-12-27 02:14–02:35 落盘改动（`H07/H08`、`s4/s5` 染衣披风与室内修复）的完整隔离 `-Render` 回归；
- 同步核对并更新 [PROJECT_STATUS.md](../PROJECT_STATUS.md)、[fudi-bosses.md](fudi-bosses.md)、[fudi-equipment.md](fudi-equipment.md)、[fudi-loot.md](fudi-loot.md) 与 [fudi-playtest-2026-12-26.md](fudi-playtest-2026-12-26.md)；
- 核对工作树差异后，按主题拆分为清晰的本地提交（经用户明确授权后再推送 `main`）。

### E.2 星纹石庭隐藏入口整合（可选）

- **现状**：[StoneCourt.tscn](../card-demo/scenes/StoneCourt.tscn)（国风踩砖、往复潮汐与分层侧飞冰凤凰）目前仅挂在旧 `MainMenu.tscn`，未与福地十域及《山海行卷》大厅产生连接。
- **可选方案**：在雨灯湿地南岸（或霜脊瞭望岭边缘）放置一处「星纹水镜」碑，按 `E` 进入星纹石庭观潮赏凤，按 `Esc` 返回进入前的福地坐标（保持星纹石庭不修改福地战斗状态与存档内容）。

---

## 统一验证门禁

每完成一个 Stage，均在独立工程副本与隔离 UUID 用户目录下执行对应检查（不触碰正式存档）：

- **Stage A**：`tests/audio.tests.ps1`、`tests/weather.tests.ps1`、`tests/fudi-progress.tests.ps1 -Render`（带退出泄漏检查）＋ 3 场景 6 秒标准/流畅帧时对比。
- **Stage B**：`tests/fudi-refinements.tests.ps1 -Render`、`tests/exploration.tests.ps1 -Render`、`tools/play_mcp` 新手流程走查。
- **Stage C**：[离线试剑台](../tools/fudi-duel/index.html) Node 公式核对、`tests/boss.tests.ps1 -Render`、`tests/equipment.tests.ps1 -Render` ＋ 无 GM 40–60 分钟开荒平衡报告。
- **Stage D**：`tests/audio.tests.ps1 -Render`、如补新曲再跑 `python tools/check_fudi_scores.py`。
- **Stage E**：全部受影响 `-Render` 回归 + `python tools/check_docs.py`（保持 `0 errors`）。

---

## 原方案的 4 个决策点

以下为立项时的选项，实际取舍见[实施结果](#实施结果)。

1. **鼠标辅助模式右键绑定（Stage B.1）**：绑定为 **`Space` 闪避**（推荐，更贴合 ARPG 操作直觉），还是绑定为 **`K` 灵弹**？
2. **`H07 / H08` 掉落策略（Stage C.1）**：保持当前「固定必掉上衣」，还是改为「**首杀必掉上衣解锁披风，其余归入 `s4/s5` 完整套装池**」（推荐）？
3. **`H07 / H08` 配乐投入（Stage D.2）**：本期直接补写 2 首新 OGG（完整版），还是**先只补 6 个短 WAV 音效**（推荐，控体积、先提动作反馈）？
4. **星纹石庭整合（Stage E.2）**：是否在本轮顺手接进雨灯湿地作为隐藏观景秘境（可选），还是继续保留为独立演示入口？
