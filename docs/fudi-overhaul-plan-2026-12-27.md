# 《福地》2.0 全面重塑实施大方案 · 2026-12-27

> [!IMPORTANT]
> 本方案在当前已完成基线（`6,796` 项渲染回归 + `2,161` 项户外光影回归全绿、`v6` 独立存档、[fudi.gd](../card-demo/scripts/scenes/fudi.gd) 已拆出 [fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd) 与 [fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)）之上，直击《福地》从「功能齐全的动作原型」迈向「第一眼惊艳、打起来上头、世界有呼吸感的精品独立 ARPG」的四堵硬墙。
>
> **本轮执行范围**　Phase 0–4 已接入主福地。各阶段使用隔离的 Godot 4.7.2 OpenGL 工程做回归、同机位对照与帧时采样。按本次确认不制作独立试玩包。真人操作、听感及核显实测统一待验。

---

## 一、现状诊断与硬边界

### 四堵核心硬墙

1. **视觉与 UI 卖相割裂**：场景美术与户外光影已具备国风氛围，但视口被硬挤在 `Rect2(16, 88, 1248, 560)` 的上下黑框内；顶栏是实心工具条、底栏技能行是纯文字、开场灶街一帧挤满多条悬浮提示；演武碑与伙伴技能特效仍使用几何方块/圆；行囊与委托面板仍为 `RichTextLabel` 文本墙与 `OptionButton` 下拉框。
2. **战斗缺乏物理交互与操作顺滑度**：普通守卫与野怪受击无方向性击退、无硬直、无法打断蓄力；`J` 三段连斩伤害固定为 `26` 缺乏节奏变化；`dodge()` 被 `casting()` 锁死无法取消前摇；鼠标模式仅接左键 `J` 与右键闪避，右手握鼠时无法顺手释放 `K / L / U / I / O / P`；8 位首领按 `skill_index = (skill_index + 1) % 5` 顺序轮播，缺少距离感知与二阶段连携。
3. **构筑偏向表格加减法**：现有武器、套装与 10 枚地脉护符多数为百分比微调，换装后很少改变技能形态与清屏体验，缺少让人上头的流派质变。
4. **探索与叙事偏静态打卡**：主线与支线主要依赖「跑点 → 按 E → 读弹窗」，缺乏首领亮相/破韧/斩杀微演出、伙伴活体互动以及随剧情演化的世界反馈。

### 明确不做 / 硬边界

- **主角形象暂不改动**：严格保留现有旅人造型、336 格动作图集、6 套武器持械外观、披风染色与 `fudi-anchors.json` 颈部锚点；Phase 0 仅排查湿地/炭林实机图中靴侧微弱灰白像素杂点，若确认为裁切或阴影采样缺陷再做像素级修复，绝不重绘角色服装与造型。
- **存档兼容不回退**：沿用 `user://fudi_expedition_v1.json` 与 `v6` 存档结构，不触碰灵伴与水世界存档；如确需记录新设置或首遇首领演出标记，仅新增向后兼容的可选字段。
- **核心战斗不变量不变**：坚守 [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd) 的防递归铁律——**派生次级伤害（`secondary_damage`）永不递归触发词条特效**，杜绝无限循环与伤害失控。
- **验证口径透明**：自动化回归、离屏渲染和脚本开荒均不等同于真人手感与听感验收；每阶段结论必须区分程序通过项与待人工核验项。

---

## 二、五阶段总览排期

| 阶段 | 优先级 | 核心目标 | 主要涉及文件 | 存档影响 | 阶段硬门禁 |
| --- | --- | --- | --- | --- | --- |
| **Phase 0**<br>基线封存与性能止血 | **P0** | 归整混合工作区并建立可回滚锚点；消除标准档单帧尖刺；排查主角脚侧灰白像素杂点（不改造型） | [fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd)、[fudi_landscape.gd](../card-demo/scripts/scenes/fudi_landscape.gd)、[fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)、[fudi_hero.gd](../card-demo/scripts/scenes/fudi_hero.gd)、[fudi_hero_shadow.gd](../card-demo/scripts/scenes/fudi_hero_shadow.gd) | 零变更 | 基准锚点落盘 + 720p 标准档最慢帧 `< 16.67 ms` + 杂点复核截图 |
| **Phase 1**<br>视觉与 UI 全面重塑 | **P0** | 全屏 `1280×720` 无黑边 + 悬浮国风 HUD + 像素技能热键栏 + 场景文字大扫除 + 演武碑与伙伴特效像素重绘 + 行囊网格/委托卡片 | [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)、[fudi_minimap.gd](../card-demo/scripts/scenes/fudi_minimap.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_buildings.gd](../card-demo/scripts/scenes/fudi_buildings.gd)、[fudi_arena.gd](../card-demo/scripts/scenes/fudi_arena.gd)、[fudi_chests.gd](../card-demo/scripts/scenes/fudi_chests.gd)、[fudi_companion.gd](../card-demo/scripts/scenes/fudi_companion.gd)、[fudi_journal.gd](../card-demo/scripts/scenes/fudi_journal.gd)、[exploration_style.gd](../card-demo/scripts/scenes/exploration_style.gd) | 零变更（或可选 UI 偏好） | 同机位前后对比图 + 全套渲染回归（含视口裁切断言更新）+ 10 分钟真人观感验收 |
| **Phase 2**<br>战斗手感、键鼠与 Boss AI 重铸 | **P0** | 小怪击退/硬直/打断/短距警戒联动；`J` 三段轻-轻-重与前冲垫步；闪避取消前摇；看破反击慢镜金芒；零冲突完整键鼠一套流；8 位首领距离感知防连复 AI 与二阶段连携 | [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)、[fudi_guards.gd](../card-demo/scripts/scenes/fudi_guards.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[boss_skills.gd](../card-demo/scripts/scenes/boss_skills.gd)、[boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)、[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)、[试剑台](../tools/fudi-duel/index.html) | 零变更（或可选键位偏好） | 战斗/首领/操作专项 + 试剑台对照 + 纯键盘与键鼠双模式实打验收 |
| **Phase 3**<br>流派质变构筑与护符改写 | **P1** | 5 大成型流派核心机制质变；10 枚地脉护符升级为规则改写器；装备页右侧高亮流派联动词条 | [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)、[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)、[fudi_charms.gd](../card-demo/scripts/scenes/fudi_charms.gd)、[fudi_equipment.gd](../card-demo/scripts/scenes/fudi_equipment.gd) | 沿用 `v6`（护符 ID 不变） | 装备/护符/融合专项 + 防递归断言 + 五套流派实战录屏/动图验收 |
| **Phase 4**<br>活世界、微演出与音画收口 | **P1** | 首领首遇卷轴横幅 + 破韧/斩杀慢镜；伙伴活体短台词气泡与动作升级；灶街与十域随主线/支线可见演化；差异化微音效与全链路真机验收 | [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_enemy_feedback.gd](../card-demo/scripts/scenes/fudi_enemy_feedback.gd)、[fudi_companion.gd](../card-demo/scripts/scenes/fudi_companion.gd)、[fudi_story.gd](../card-demo/scripts/scenes/fudi_story.gd)、[fudi_main_quest.gd](../card-demo/scripts/scenes/fudi_main_quest.gd)、[fudi_maps.gd](../card-demo/scripts/scenes/fudi_maps.gd)、[fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd) | 沿用 `v6`（仅可选首遇标记） | 全套 15 组 + 光影专项 + 双设备帧时报告 + 人工通关与听感签收 |

---

## 三、Phase 0 · 基线封存与渲染止血（P0）

在大规模重构开始前先立住安全底盘，避免在混杂脏工作区上叠加数千行改动。

### Phase 0 实施记录（2026-12-27）

**本机自动回归与 RTX 3060 采样通过。低配设备和真人验收统一待完成。**

- **封存**　按本轮确认，保留本地 `codex/fudi-field-light` 的混合工作区。基线为 `9cba6ca`，包含 54 个修改、20 个删除和 51 个未跟踪文件。已在本机 `.local/overhaul-1227-1655/anchor/` 写入完整源码快照、变更清单和二进制补丁。对 4,156 个文件逐一读回校验 SHA-256，20 张迁移原稿与基线原件一致。还原时将 `pre-overhaul.zip` 解压到空目录，用 `manifest.json` 核对文件。没有提交、打标签或推送。
- **首帧排查**　上轮三轮共 18 组户外采样的峰值都在开始模拟的第一帧。修改前在灶街重新测得 30.08 ms。隔离计时发现，首次进入战斗时会同步读取曲目、斩击和命中音效，并首次加载特效。[音频控制器](../card-demo/scripts/scenes/fudi_audio.gd)现在后台读取曲目，读取中保留原曲，连续切图只播放最新目标。初始化时缓存两个音效、三段斩击和命中特效。天气栏每次只设置一次完整文本。保留光源、地景、阴影、角色和战斗判定。
- **低帧建议**　标准档实际游玩时连续三个一秒采样段都低于 55 FPS，Esc 菜单显示「建议流畅」。恢复后撤下提示，手动切档后重新计时。默认仍用标准档，详见[画面设置](weather-system.md#画面性能与帧时采样)。
- **画面复核**　[同机位前后对照](figures/fudi-overhaul-phase0.png)固定建筑词条、巡游人物、宝箱、时间与天气。灶街、湿地、炭林三张原尺寸画面逐像素一致。菜单对照仅模拟低帧输入，画面差异限于按钮文字。[靴侧逐层对照](figures/fudi-overhaul-boots.png)显示，隐藏角色和投影后浅金点仍在，转身后随方向移动。仅关闭测试副本的朝向提示，湿地变化 24 点、炭林变化 22 点，均为 `#F5D69B`，对应 `_draw_combat()` 的 `PixelVFX.cue_segment`。保留提示以及原图集、披风和颈点。

#### 720p 帧时复测

Windows、i5-12490F、RTX 3060、Godot 4.7.2 OpenGL，关闭垂直同步，后台窗口静音。主表沿用上轮隔离工程的两个工作线程和[原始基准脚本](../card-demo/scripts/tests/fudi_graphics_benchmark.gd)，每组预绘 30 帧后采集 6 秒，包括恢复处理与首击所在的第一帧。每档每场景三轮，单位为毫秒。旧值取[上轮路线图](fudi-roadmap-next-2026-12-27.md)的三轮最慢帧，新 P95 分列三轮结果，最慢帧取三轮最大值。

| 场景 | 旧标准最慢 | 标准 P95（逐轮） | 标准最慢 | 流畅 P95（逐轮） | 流畅最慢 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 青岚灶街 · 荆冠鹿骑 | 24.29 | 5.839 / 5.929 / 5.727 | 12.676 | 5.652 / 5.674 / 5.632 | 9.838 |
| 雨灯湿地 · 雷雨 | 13.18 | 5.800 / 5.215 / 5.202 | 8.177 | 5.224 / 5.146 / 5.166 | 7.856 |
| 松烟炭林 · 疾风 | 22.86 | 5.242 / 5.451 / 5.291 | 8.220 | 5.026 / 5.681 / 5.068 | 7.404 |
| 双首领 · 林与刃 | 4.65 | 3.046 / 3.303 / 3.225 | 4.826 | 3.380 / 3.292 / 3.000 | 5.256 |

- 标准档 19,372 帧，流畅档 19,769 帧，均未出现 ≥ 16.67 ms 的采样帧。三轮各 11 项检查通过。此结果仅覆盖上述四种场景和本机显卡。
- 另用独立试玩副本的默认线程设置复跑三轮，标准档各次 P95 最高 5.953 ms、最慢 15.678 ms，流畅档最慢 9.586 ms，共 39,043 帧。两次测试合计 78,184 帧，均未超过单帧预算。此为同一显卡的复测。
- 独立工程与 UUID 用户目录下，15 组渲染回归共 **6,805 项**通过，含新增 4 项音频和 5 项低帧提示检查。其中 21 个光影、天气与风动相关脚本合计 **2,166 项**，已计入总数。离线试剑台 **448 组**通过。用 `--quit-after` 强行中止时，新旧副本均可能报告音频资源尚未释放。通过游戏退出流程复测无此警告。
- 本机 `.local/overhaul-1227-1655/` 下的 `final/bench1.log` 至 `bench3.log` 和 `stats.csv` 保存逐帧记录与统计，`phase0.txt`、`phase0-light.txt` 和 `duel.txt` 保存回归结果。默认线程复测数据在 `default-threads.csv`。实测设备只有 RTX 3060，仍需在低配设备上运行同一基准并记录实际适配器。

#### 10 分钟真人验收清单

本机独立副本位于 `.local/overhaul-1227-1655/accept/`，双击 `Play.cmd` 进入福地。核显复测可将整个 `accept` 文件夹复制到另一台 Windows 电脑，双击 `Benchmark.cmd` 并保留新生成的 `frames-…` 日志目录。

使用独立试玩副本，保持正常移速。需要快速到达某张地图时，可在副本内按 F8 使用[地图传送](fudi-gm.md)。每段记录所在地图、画面档位、卡顿或错音发生的操作。

| 时间 | 操作 | 验收要点 |
| --- | --- | --- |
| 0–2 分钟 | 在青岚灶街走动、转向，首次按 J 命中守卫 | 起手连贯，斩击声与命中同步，浅金点跟随朝向 |
| 2–4 分钟 | 到灶街东侧迎战荆冠鹿骑，连斩和闪避后拉开距离 | 切战斗曲时无明显停顿，预警、受击和脱战转场正常 |
| 4–6 分钟 | 切到雨灯湿地，经过树荫和水面，开关 Esc 菜单 | 观察雨幕、投影、靴侧与人物轮廓，暂停恢复后无明显卡顿 |
| 6–8 分钟 | 在松烟炭林切换标准与流畅，经过树木并与敌人交战 | 风动与光影随档位变化，碰撞、伤害和红圈保持一致 |
| 8–10 分钟 | 快速往返湿地、炭林和灶街，最后正常退出 | 只切到最终地图的曲目，低帧建议不会强制切档，退出后声音停止 |

**验收状态**　以上五段均待真人操作。请记录设备、实际用时、异常及是否通过。本轮各阶段的人工结果单列记录。

### Step 0.1 · 混合工作区归整与基线封存

- 按 [PROJECT_STATUS.md](../PROJECT_STATUS.md) 当前记录，本地基于 `9cba6ca` 的工作区同时混有路线图 Track 1–4 改动与 `codex/fudi-field-light` 户外光影改动，均未提交、未推送。
- **动作**：在获得用户授权后，先核对分支与变更清单，按主题拆分提交并记录回滚锚点（例如 `v1.0-pre-overhaul`）；未获授权前不执行任何提交或推送。

### Step 0.2 · 标准档单帧尖刺止血

- 根据 [fudi-roadmap-next-2026-12-27.md](fudi-roadmap-next-2026-12-27.md) 的 RTX 3060 `1280×720` 后台基准，标准档 P95 虽为 `5.64–6.31 ms`，但青岚灶街最慢帧达 `24.29 ms`、松烟炭林最慢帧达 `22.86 ms`（流畅档分别为 `15.46 / 11.76 ms`）。
- **排查重点**：
  - [fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd)：切图或首帧光源纹理/着色器参数批量更新；
  - [fudi_landscape.gd](../card-demo/scripts/scenes/fudi_landscape.gd) 与 [fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)：草木风动、雾层与天气切换时是否触发整帧重建或 GC 抖动；
  - [fudi_hero_shadow.gd](../card-demo/scripts/scenes/fudi_hero_shadow.gd)：`masks` 静态字典首次调用 `art.get_image()` + `BitMap.create_from_image_alpha()` 是否在战斗/移动中发生同步卡顿（可评估预热缓存或分帧/启动期构建）。
- **目标**：标准档三轮 6 秒采样的 P95 保持 `< 8 ms`，最慢帧稳定压回 `16.67 ms` 内；同步完善标准/流畅档在低配核显下的自动建议与切换说明。

### Step 0.3 · 主角脚侧灰白像素杂点排查（不改主角造型）

- 实机截图（本机 `.local/fudi-field-light/a-wetland.png`、`.local/fudi-field-light/a-kilnwood3.png`）中主角靴旁可见一排微弱灰白像素点。
- **动作**：逐层隔离 [fudi_hero.gd](../card-demo/scripts/scenes/fudi_hero.gd) 的单元格裁切边缘、`offset`/图集渗色，以及 [fudi_hero_shadow.gd](../card-demo/scripts/scenes/fudi_hero_shadow.gd) 的投影/轮廓描边矩阵，定位根因后仅清理缺陷像素或边界采样，**严禁修改主角服装、轮廓、头身比及 336 格动作设计**。

---

## 四、Phase 1 · 视觉与 UI 全面重塑（P0）

### Phase 1 实施记录

[全屏、演武和行囊对照](figures/fudi-overhaul-phase1.png)使用相同位置、固定时间和物品。全屏覆盖 1280×720，世界视野 1600×900。十地四角验证地图投影与裁切。双首领血条在顶部各占一行，计时与热键独立。140 像素内显示交互提示，操作仍按原交互距离判断。灶街出生点与演武碑相距 176 像素。碑、药花与飞锤使用像素图集。物品改为品质格与配方卡，委托卡可点击追踪。重开和退出确认支持鼠标与键盘。

**核心目标**：彻底抹掉「程序员后台工具感」，建立统一的山海国风卷轴视觉语言。

### Step 1.1 · 全屏 `1280×720` 无黑边视野 + 悬浮国风 HUD

- **视口扩展**（[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_minimap.gd](../card-demo/scripts/scenes/fudi_minimap.gd)）：
  - 将 `ARENA := Rect2(16, 88, 1248, 560)` 扩至全屏 `Rect2(0, 0, 1280, 720)`，彻底移除上下黑边；
  - 同步核算 `VIEW_SIZE := ARENA.size / WORLD_ZOOM`、`world_to_screen()`、`visible_world()`、镜头边界钳制与小地图锚点（确保 `1280×720` 下地图边缘不露底）。
- **三区悬浮 HUD**（[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)）：
  1. **左上卷轴状态区**：半透明青黛金边底托，显示气血/法力条（增加受击延迟白条、低血红光呼吸）、当前区域与节气/天气微标、以及活跃秘药/契约/轻身 Buff 图标；
  2. **底部居中像素技能热键栏**：彻底移除纯文字 `skills` 标签，改建图标槽位（`J / K / L / U / I / O / P` + 闪避 + `1 / 2` 补给），支持垂直冷却遮罩、耗蓝不足压暗、看破反击就绪金色流光脉冲，且角标键名随纯键盘/键鼠模式动态切换；
  3. **右上极简功能区**：精简小地图外框，其下或侧边收束为 `M` 地图、`B` 行囊、`C` 装备、`Esc` 菜单 4 个紧凑图标按钮，释放视野面积。
- **首领血条避让**（[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)）：将底部 `meter` 上移避开新技能热键栏（或改为顶部居中压迫感首领血条），并校验双首领演武与绝技横幅无重叠。

### Step 1.2 · 场景常驻文字大扫除

- **收紧世界标签阈值**（[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_buildings.gd](../card-demo/scripts/scenes/fudi_buildings.gd)、[fudi_arena.gd](../card-demo/scripts/scenes/fudi_arena.gd)、[fudi_chests.gd](../card-demo/scripts/scenes/fudi_chests.gd)）：
  - 远距隐藏常驻文本，仅保留场景自身视觉线索（炉火、灵纹微光、门匾/宝箱光泽）；
  - 玩家距离交互点 `< 140px` 时才平滑淡入精简交互气泡（例如 `[E] 旧灶台`、`[E] 演武试炼`），把青岚灶街开场同屏文字压缩至 1–2 条核心焦点。

### Step 1.3 · 断层占位资产像素重绘（不动主角）

- **演武碑像素化**（[fudi_arena.gd](../card-demo/scripts/scenes/fudi_arena.gd)）：替换 `_draw_monument()` 里的 `draw_rect` / `draw_line` / 系统字「武」，改用国风像素古剑石碑素材（含未解锁/已解锁灵纹呼吸光与飘动朱绶）。
- **伙伴特效像素化**（[fudi_companion.gd](../card-demo/scripts/scenes/fudi_companion.gd)）：替换 `draw_circle` / `draw_rect` 绘制的叶汀清露药花与洛铸飞锤，改为像素精灵与轨迹粒子。

### Step 1.4 · 行囊、委托与弹窗界面重制

- **物品页改网格**（[fudi_journal.gd](../card-demo/scripts/scenes/fudi_journal.gd)）：替换 `RichTextLabel` 纯文本物品墙为**图标网格 + 数量角标 + 品质边框 + 右侧详情/快速制作卡片**，保留 `B` 默认进物品、`V` 直达武学与「山海图鉴」入口。
- **委托页改卡片**（[fudi_journal.gd](../card-demo/scripts/scenes/fudi_journal.gd)）：去掉 `OptionButton` 下拉框，改为**可直接点击切换追踪的任务卡片列表**（主线置顶、支线按状态分组，回看入口收进主线卡片内）。
- **统一东方卷轴弹窗风格**（[exploration_style.gd](../card-demo/scripts/scenes/exploration_style.gd)、[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)）：统一青黛宣纸金边面板与 `0.14s` 缩放淡入缓动，用同风格自绘确认面板替换原生 `ConfirmationDialog`（重开/未保存确认），确保鼠标与键盘焦点导航完整可用。

> [!WARNING]
> **视口扩全屏坑点提醒**：`ARENA` 从 `(16, 88, 1248, 560)` 变为 `(0, 0, 1280, 720)` 会直接影响 `play_visible()` 的裁切边界以及现有测试中基于旧视口像素的断言。必须在同一步逐项核对并同步更新视口坐标断言，严禁通过放宽断言掩盖裁切错误。

---

## 五、Phase 2 · 战斗手感、完整键鼠与 Boss AI 重铸（P0）

### Phase 2 实施记录

[连斩、看破和取消对照](figures/fudi-overhaul-phase2.png)在同一位置输入相同动作。J 三段基伤 26、29、39，垫步 14、16、24 像素。收尾命中多名敌人只回一次 8 蓝，空挥不回。轻击、上挑和重击的硬直分别为 0.18、0.20、0.28 秒。看破金芒持续 80 毫秒，期间敌方按四分之一速度推进，角色、界面和全局时钟保持原速。

未出手的 I、O、P 可闪避取消，退回一半实付法力，剩余冷却减去本次初始冷却的一半。飞龙出手后仍能闪避，已放出的招式继续结算。键鼠模式在按下时记录指针方向，键盘模式允许拉弓途中转向。篝火旁 F 优先小游戏，E 可打开休息对话。远处 F 出回旋斩。

八位首领按距离、范围和上一招选技。半血后共 16 组连携，拉出范围或破韧可中断。保留首领原血量与韧性，待真人实打后再判断 H03、H06 的强度。参见[试剑台复核](fudi-balance-model-2026-12-27.md)。

**核心目标**：把「站桩对砍 + 顺序发招」重铸为有物理互动、有取消空间、有进退博弈的爽快动作战斗。

### Step 2.1 · 物理打击互动：击退、硬直、打断与警戒联动

- **击退与受击硬直**（[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)、[fudi_guards.gd](../card-demo/scripts/scenes/fudi_guards.gd)）：
  - 为普通守卫与六种野怪新增 `knockback_vel`（沿 `move_world` 安全滑移，贴墙不穿模）与 `hitstun_left`（`0.18–0.28s` 动作停滞）；
  - 区分打断等级：轻型野怪与投石守卫在蓄力期受 `J` 第三段或任意武学即可打断并进入短暂硬直；重装、冲锋与精英守卫需 `L / O / U / P` 或看破反击强行破招。
- **短距警戒联动**：220px 内同伙受击时进入警惕靠拢（仍保留拉扯与卡地形空间），避免逐个「排队挨打」的木讷感。

### Step 2.2 · 主角招式节奏与闪避取消

- **重做 `J` 三段连斩**（[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)）：

| 连斩段数 | 伤害倍率（基数 `26`） | 朝向垫步 | 额外反馈 |
| --- | ---: | ---: | --- |
| 第 1 段 · 轻斩 | `1.0×` | `14px` | 快速起手 |
| 第 2 段 · 上挑 | `1.1×` | `16px` | 衔接顺滑、轻击退 |
| 第 3 段 · 重收尾 | `1.5×` | `24px` | 强击退、双倍削韧、命中额外回蓝 `8` 点 |

- **开放闪避取消**（[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)）：
  - 解除 `dodge()` 中 `if game.dodge_age < dodge_cooldown() or casting(): return` 的硬锁，允许在 `J` 后摇及 `I / O / P` 蓄力未释放前随时按空格/右键强行取消并立即闪避；
  - 对未释放即被取消的施法，明确统一退还规则（如返还 `50%` 冷却与蓝量，避免玩家因救急闪避白亏资源，同时防止反复取消白嫖前摇特效）。
- **看破反击（完美闪避）高光强化**：触发瞬间增加 `0.08s` 短促慢镜顿帧、屏幕边缘金芒脉冲与脚下金环蓄亮，强化擦边躲招的爽感。

### Step 2.3 · 零冲突完整键鼠一套流（完整保留纯键盘）

升级鼠标辅助模式（[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)）：

| 功能 | 鼠标模式默认键位 | 纯键盘模式（完整保留） |
| --- | --- | --- |
| 移动 | `WASD` | `WASD` |
| 瞄准方向 | 鼠标指针方向（带 18° 锥形辅助） | 朝向（带 18° 锥形辅助） |
| 斩击（三段） | 鼠标左键 | `J` |
| 闪避 / 看破 | 鼠标右键 / `Space` | `Space` |
| 灵弹（`K`） | `Q` | `K` |
| 震荡（`L`） | `R` | `L` |
| 回旋斩（`U`） | `F`（非篝火交互态优先出招；篝火旁仍可经 `E` 进小游戏） | `U` |
| 穿云箭（`I`） | `3` | `I` |
| 引雷诀（`O`） | `4` | `O` |
| 万影化龙（`P`） | `5` | `P` |
| 交互 / 补给 / 界面 | `E` / `1, 2` / `B, C, M, V, Esc`（零冲突保留） | 不变 |

- HUD 底部像素技能热键栏的按键角标随当前操控模式实时切换。

### Step 2.4 · 8 位 Boss 智能 AI 与二阶段真变奏

- **距离感知 + 防连复权重 AI**（[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[boss_skills.gd](../card-demo/scripts/scenes/boss_skills.gd)）：
  - 淘汰 `skill_index = (skill_index + 1) % 5` 死循环；
  - 依据 `boss_skills.gd` 中各招 `reach` 与 `shape` 动态选招：近距（`< 175px`）优先横扫、圆震、环形；中远距优先直线突进、多点封位、十字；排除上一招防止机械复读。
- **二阶段派生连携**：半血转阶段后不仅提升 `+12%` 移速，每位首领额外解锁 1–2 组短间隔二连招（例如直线突进后冷却缩短 `45%` 紧接扇形横扫，多点落点后衔接内环爆发），保持清晰红圈预警与公平闪避窗口。
- **数值复核**：结合 [完整版实测](fudi-balance-playtest-full-2026-12-27.md) 暴露的偏脆样本（`H03 沉潜重装`、`H06 锈钟守望者`）及真人实打反馈，再决定是否调整 [boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd) 血量与韧性曲线，并同步更新 [离线试剑台](../tools/fudi-duel/index.html) 的 448 组基准对照。

---

## 六、Phase 3 · 流派质变构筑与护符规则改写（P1）

### Phase 3 实施记录

[五套流派和装备页对照](figures/fudi-overhaul-phase3.png)与下表动图取自隔离 Godot 窗口。脚本固定起点、天气和敌人，普通怪生命设为 500，破韧演示把首领初始韧性设为 34。调用实际技能、碰撞及战斗计时，按每秒 20 帧截取战斗区，动图末帧略作停留。每段演示约 2.25 秒，雷阵四秒全程另有断言。

| 点击查看动图 | 成型条件 | 实战操作 |
| --- | --- | --- |
| [风火聚爆](figures/fudi-overhaul-fire.gif) | 烽炉四件或灰烬回响 | 先点燃，U 吸入 220 像素内的普通怪，触发 210 像素火环并在 0.35 秒后再爆一次 |
| [镜影看破](figures/fudi-overhaul-mirror.gif) | 镜影印 | 闪避后两秒内的下一次 J、U 或 I 由镜影延迟 0.25 秒复刻，威力为 60% |
| [雷链弹射](figures/fudi-overhaul-storm.gif) | 棱光长刀 | K、I 各跳一次或两次，O 命中区域留阵四秒，晴天同样生效 |
| [寒霜碎冰](figures/fudi-overhaul-frost.gif) | 镜潮四件或骨枝长戟 | J、U 两秒内累计两击冻住普通怪 1.4 秒，L 或 J 第三段碎冰，每个命中目标减 0.6 秒 L 冷却 |
| [重岳破韧](figures/fudi-overhaul-crag.gif) | 坠岩重锤或重锻印 | 破韧重置 L 和已习得的 O，下次 L 在 0.22 秒后追加外扩 60 像素的震波 |

[装备说明](fudi-equipment.md)列出十枚护符的搭配与触发方式。泉韵印满蓝施法实际扣六成法力，范围或弹道判定扩大 25%。热汤印溢疗护盾上限 30，12 秒衰减。装备页按当前键位展示联动。沿用 v6、原护符 ID 和三槽上限，临时战斗效果不写入存档。护符箭、冰刺、弹射、镜影和二次爆燃均走次级伤害，不触发新一轮直击词条。

**核心目标**：装备不同武器、套装与护符后，技能形态产生肉眼可见的质变，每局可自由搭出 4–5 套爽流派。

### Step 3.1 · 5 大成型流派核心机制质变

基于 [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd) 与 [fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd) 现有钩子扩展，严格保持 `secondary_damage` 不递归触发：

1. **风火聚爆流**（`s2` 烽炉套 / 灰烬系）：`U` 回旋斩附带向心旋风吸怪聚拢（仅拉动普通守卫/野怪，不拉动 Boss），命中已灼烧目标立即引爆扩大火环并叠加二次爆燃。
2. **镜影看破流**（`镜影印` / 灵动系）：闪避留下的镜影不再只是静态诱饵——玩家触发看破反击或释放下一次 `J / U / I` 时，镜影延迟 `0.25s` 同步复刻一次 `60%` 威力的残影同招。
3. **雷链弹射流**（`w03` 棱光 / 雷雨系）：`K` 灵弹与 `I` 穿云箭命中后向 `200px` 内最近敌人弹射 `1–2` 次；`O` 引雷诀在落点残留 `4` 秒感电雷阵，阵内敌人自动触发电弧传导（不再仅限雨天或水面）。
4. **寒霜碎冰流**（`s3` / 冰霜系）：`w05` 减速与寒霜叠满后冻结普通怪 `1.4` 秒，被 `L` 震荡或 `J` 第三段重斩命中触发全向冰刺爆裂，并对每命中一个目标缩减 `L` 冷却 `0.6s`。
5. **重岳破韧流**（`w06` 陨岳 / `重锻印`）：打空 Boss 韧性瞬间自动重置 `L / O` 冷却，并使下一次 `L` 升级为双环裂地处决震波。

### Step 3.2 · 10 枚地脉护符从数值微调升级为「规则改写器」

在不改变 [fudi_charms.gd](../card-demo/scripts/scenes/fudi_charms.gd) 已有 `id` 键名与 3 槽上限（保持 `v6` 旧档 100% 兼容）的前提下，将纯数值词条升级为可跨流派化学反应的规则改写件：

| 护符 | 当前效果 | 2.0 规则改写方向 |
| --- | --- | --- |
| 热汤印（`grove`） | 回血补给额外回 20 蓝 | 保留回蓝，**溢出治疗转化为临时护盾**（上限 30，12 秒衰减） |
| 急递印（`post`） | 闪避冷却 -0.18s，轻身 24s | 保留冷却缩减，**闪避穿过敌人附加印记**，引爆时返还闪避冷却 |
| 重锻印（`quarry`） | `L/O` 削韧 +30%，破防直伤 +15% | 保留削韧，**破韧瞬间重置 `L/O` 冷却**并强化下次重击为双环震波 |
| 泉韵印（`ruins`） | 每秒回蓝 +2.5，`K/I` 直伤 +12% | 保留回蓝，**满蓝期间首次释放技能返还 40% 蓝耗并扩大范围** |
| 聚光印（`refuge`） | 看破窗口 2s，额外回 10 蓝 | 保留窗口延长，**看破反击自动发射一道贯穿光刃** |
| 引潮印（`wetland`） | 感电多弹射 1 目标，雨中移速 +10% | 保留弹射，**湿地/雨天释放技能生成扩散水波并扩大感电阵** |
| 跨渊印（`causeway`） | 闪避距离 +24%，无敌 +0.03s | 保留机动，**冲刺尾流留下一道 1.5s 风刃切伤追击者** |
| 阻燃印（`kilnwood`） | 免疫灼烧，火系伤害 +20% | 保留免疫，**自身附近灼烧敌人每跳为玩家回复 1–2 点法力** |
| 镜影印（`archive`） | 闪避留镜影吸引普通怪 2s | 升级为**残影跟斩**：复制玩家下一次 `J/U/I`（`60%` 威力） |
| 寒炉印（`snowridge`） | 碎冰追伤 +15%，暖意 65s | 保留暖意，**碎冰爆裂向四周溅射冰刺并缩短 `L` 冷却** |

### Step 3.3 · 装备页流派联动高亮

- 在 [fudi_equipment.gd](../card-demo/scripts/scenes/fudi_equipment.gd) 右侧详情区增设**流派徽标与联动卡片**：直观高亮当前装备 + 护符已激活的流派、还差哪 1 件成型、以及具体触发按键，让玩家一眼看懂「怎么配最爽」。

---

## 七、Phase 4 · 活世界、微演出与音画收口（P1）

**核心目标**：让玩家记住《福地》的人物、风景与高光战斗瞬间，不再是干巴巴的「跑点读字」；同时收口 Phase 1–3 实机对比图暴露的两处 UI 间距细节。

### Phase 4 实施记录

[五组实机对照](figures/fudi-overhaul-phase4.png)取自修改前后的 Godot 窗口，固定起点与天气。首遇图保留卷轴推镜造成的画面位移。破韧、斩杀分别将荆冠鹿骑剩余韧性和生命设为 31 和 20，用 L、U 命中后取帧。同行图在药花飞行中点取帧。灶街图取自 19:30，修灶和主线均已完成。

- 八位野外首领各自记录首遇。移动、闪避和出招可收卷，读档保留已见名号，旧 v6 档缺省为空。破韧与斩杀共用敌方计时，守卫、守旗追兵、首领和守箱战同步减速。玩家技能、画面和全局时钟保持原速，暂停时冻结。演武不触发首遇。
- 四位伙伴有各自的动作、短句和同行状态。叶汀的药花从主角上方飞过，落点即时可拾。存档提示移至追踪栏与底部操作提示之间。演武第二条首领血条与头顶条分开。
- 十域 30 处调查完成后出现引路金萤，跨区时指向下一道光门，回看不会重放。修灶后升起炊烟，主线中段添灯与家书，结局添第十一双筷子。
- 六段程序化短音效在场景内合成并缓存。单段实测峰值 18,000（约 −5.20 dBFS）。对话收起及切图刷新保留风铃尾音。音频清单仍为 46 项。播放、限频和释放可自动核查，原生设备混音听感待验。

### 实施硬边界（防回归约束）

1. **绝不改 `Engine.time_scale`**：[fudi_overhaul_smoke.gd](../card-demo/scripts/tests/fudi_overhaul_smoke.gd) 严格断言 `Engine.time_scale == 1.0`。破韧与斩杀慢镜必须沿用 Phase 2 的 `combat.enemy_delta(delta)` 机制，保持玩家、UI、全局时钟与暂停语义不变。
2. **绝不改 `WORLD_ZOOM` / `VIEW_SIZE`**：首领首遇微推镜头只在 `delta > 0` 时施加小幅平移偏移；`delta == 0`、切图或任意操作立即清零，不破坏十域四角投影断言。
3. **不动 `manifest.json`（46 项断言）**：[audio_smoke.gd](../card-demo/scripts/tests/audio_smoke.gd) 断言 `manifest.assets.size() == 46`。新增 6 段微音效全部采用与 `_cat_call()` 同款的纯程序化 `AudioStreamWAV` 缓存并在 `_exit_tree()` 清空（0 外部文件依赖、0 退出泄漏）。
4. **保持既有测试时序**：[fudi_companion_smoke.gd](../card-demo/scripts/tests/fudi_companion_smoke.gd) 依赖 `ally.tick(25)` 后 `flower != Vector2.INF` 立即可拾，因此药花抛物线飞行做成纯视觉计时（`flower_flight`），落点 `flower` 仍即时写入。
5. **沿用 `v6` 存档**：仅新增可选字段 `seen_bosses`（旧档缺省为 `[]`），不改版本号，不触碰灵伴与水世界存档。

### Step 4.1 · 首领首遇、破韧与斩杀电影感微演出

- **涉及文件**：[boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)
- **首领名号表**：在 [boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd) 为 `H01`–`H08` 补充 `EPITHETS`（`H01` 残阵旧刃、`H02` 荒林旧主、`H03` 深渊铁卫、`H04` 灰羽断罪、`H05` 雪岭典官、`H06` 古钟守陵、`H07` 渊海真君、`H08` 蚀月孤狼）。
- **首遇卷轴横幅 + 轻推镜头**：
  - [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd) 维护 `seen_bosses: Array[String]`（通过 [fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd) 的 `capture` / `valid` / `apply` 可选持久化）；
  - 野外存活地图首领（非守箱、非演武）首次进入视野与警戒距时，弹出 `1.1s` **顶部国风墨迹卷轴横幅**（挂在 `world_view`、`z_index = 6`、位于首领血条下方不遮挡）+ `chime` 音效 + [fudi.gd](../card-demo/scripts/scenes/fudi.gd) `_update_camera(delta)` 最多 `44px` 平滑朝首领微拉；
  - 新增 `bosses.skip_intro()`：玩家任意移动、出招、闪避或切图时**瞬间取消镜头偏移并加速收卷（`left <= 0.16s`）**，绝不锁死操作。
- **破韧与斩杀高光**：
  - [fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd) 增加 `dramatic_left`、`dramatic_scale` 与 `trigger_slow(duration, scale)` 并接入 `enemy_delta(delta)`（保持 `perfect_left == 0.08` 时 `enemy_delta(0.1) == 0.04` 原行为）；
  - [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd) 增加 `shockwaves` 数组并在 `draw_world()` 绘制、用未缩放 `delta` 推进：
    - **破韧**（`damage_poise` 破防瞬间）：`trigger_slow(0.12, 0.25)` + `185px` 金石扩散波环 + `poise_break` 音效；
    - **野外首领斩杀**（`collect_defeated`）：`trigger_slow(0.35, 0.20)` + `270px` 墨金清场气浪。

### Step 4.2 · 同行伙伴活体交互与 HUD 状态标

- **涉及文件**：[fudi_companion.gd](../card-demo/scripts/scenes/fudi_companion.gd)、[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)
- **情境短台词气泡**：新增 `bubble_text`、`bubble_left`（`2.2s`）、`bubble_cd`（`6.0s` 防刷屏冷却，切图/换人重置）与 `say(line, force := false)`。四位伙伴各自挂触发点：橘猫寻到新宝物、叶汀抛药花/解灼烧、洛铸破防掷锤、岑尺标宝或感知首领半血绝技时，头顶弹出青黛金边短气泡（末 `0.35s` 淡出）。
- **实体动作升级**：
  - **叶汀**：新增 `flower_origin` 与 `flower_flight`（`0.38s`），视觉上从叶汀手中划抛物线飞向 `flower` 落点并带翠绿尾粒（同时保持 `flower` 即时可拾）；
  - **岑尺**：切图、发现宝箱或预警大招时触发 `0.9s` 青金探测脉冲环（`survey_pulse`）；
  - **洛铸**：掷锤期身体前倾蓄力回弹；
  - **橘猫**：奔向宝物时增加轻快跃动弹跳弧线。
- **左上伙伴状态胶囊**：在 [fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd) 左上卷轴状态区正下方（`Vector2(16, 110)`，`z_index = 5`）加紧凑半透明胶囊，仅在非演武且携带伙伴时显示，实时呈现状态与冷却（如 `叶汀 · 药花 14s` / `药花就绪`、`洛铸 · 破防追击`、`岑尺 · 视野+25% 标宝`、`橘猫 · 寻宝拾取`）。

### Step 4.3 · 世界随主线与支线可见演化

- **涉及文件**：[fudi_story.gd](../card-demo/scripts/scenes/fudi_story.gd)、[fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd)、[fudi_main_quest.gd](../card-demo/scripts/scenes/fudi_main_quest.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)
- **青岚灶街演化**（[fudi_story.gd](../card-demo/scripts/scenes/fudi_story.gd)、[fudi_lighting.gd](../card-demo/scripts/scenes/fudi_lighting.gd)）：
  - 修灶完成（`story.state.stage == 3`）后，旧灶台上方持续绘制分层上升的**暖色像素炊烟**（流畅档减半绘制），汤碗旁补蒸气微粒，并在 `fudi_lighting.gd` 提升灶台暖光半径与亮度；
  - 随 `main_quest.step` 推进增添阶段视觉锚点：中段（`>= 15`）灶边增暖灯与家书痕迹；完结（`== 31`）餐桌点亮**第十一双筷子**与暖意光晕。
- **主线调查环境轻呼应**（[fudi_main_quest.gd](../card-demo/scripts/scenes/fudi_main_quest.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)）：非回看状态下推进主线调查后，在刚调查站点生成 `1.1s` 的 `site_echoes`：金色灯火扩散环 + 朝向下一目标（同域指向下个站点，跨域指向对应光门）缓缓飘出的引路金萤 + `chime` 轻响；切图自动清空。

### Step 4.4 · 6 段差异化程序化微音效 + 2 处 UI 间距收口

- **涉及文件**：[fudi_audio.gd](../card-demo/scripts/scenes/fudi_audio.gd)、[fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)、[fudi_guards.gd](../card-demo/scripts/scenes/fudi_guards.gd)、[equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)、[fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd)、[fudi_journal.gd](../card-demo/scripts/scenes/fudi_journal.gd)、[fudi_equipment.gd](../card-demo/scripts/scenes/fudi_equipment.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)
- **6 段程序化 22,050 Hz 16-bit WAV 音效**（峰值控制在 `≤ -5.0 dBFS`、0 削波、缓存复用、`_exit_tree()` 清空）：

| Cue 名 | 听感定位 | 接入位置 | 防刷屏/混音规则 |
| --- | --- | --- | --- |
| `slash_heavy` | 深沉金刃重斩 + 低频收尾 | [fudi_combat.gd](../card-demo/scripts/scenes/fudi_combat.gd)（`J` 第 3 段） | 常规冷却 `0.07s` |
| `guard_interrupt` | 清脆木石震断声 | [fudi_guards.gd](../card-demo/scripts/scenes/fudi_guards.gd)（打断蓄力时） | 常规冷却 `0.07s` |
| `poise_break` | 洪亮钟磬 + 碎石共振 | [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)（破韧瞬间） | 触发 `duck_left = 0.38` 轻微压低配乐 |
| `proc_burst` | 晶亮流派爆发点缀音 | [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)（爆燃/冰刺/雷链/镜影/双环） | 独立冷却 `0.18s` 防多目标炸耳 |
| `ui_scroll` | 轻柔宣纸卷轴舒展声 | [fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd) / [fudi_journal.gd](../card-demo/scripts/scenes/fudi_journal.gd) / [fudi_equipment.gd](../card-demo/scripts/scenes/fudi_equipment.gd) | 面板打开触发，不打断战斗提示 |
| `chime` | 五声国风风铃清音 | [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)（首遇）/ [fudi_main_quest.gd](../card-demo/scripts/scenes/fudi_main_quest.gd)（调查回响） | 独立冷却 `0.25s` |

- **2 处实机图 UI 间距收口**：
  1. [fudi_hud.gd](../card-demo/scripts/scenes/fudi_hud.gd) `tick_hints()` 底部提示条位置从 `ARENA.size.y - 114` 上抬至 `ARENA.size.y - 134`（离技能栏留出呼吸间距）；
  2. [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd) 演武双首领第二条顶置血条 `y` 偏移由 `+80` 调为 `+74`、头顶小条安全下限由 `222` 调为 `236`，防止与荆冠鹿骑头顶条碰头。
- **全链路真机与人耳闭环验收**：
  1. **双模式全程人工实玩**：纯键盘与新键鼠各走通关键章节与多场首领战，确认闪避取消、二阶段连招、2 秒绝技可读性与五套流派爽感；
  2. **双设备帧时对照**：在本机 RTX 3060 与核显/低配设备上使用 [fudi_graphics_benchmark.gd](../card-demo/scripts/tests/fudi_graphics_benchmark.gd) 对比标准 vs 流畅档 `1280×720` 帧时；
  3. **人工听感混音校准**：统一音量实听全部新增短音效与 8 首首领半血转段衔接。

### Phase 4 专项验收与交付门禁

1. **新增专项断言**（扩充伙伴、主线和音频用例，将 [fudi_phase4_smoke.gd](../card-demo/scripts/tests/fudi_phase4_smoke.gd) 挂入 [fudi-progress.tests.ps1](../tests/fudi-progress.tests.ps1)）：
   - 首领首遇卷轴触发、任意操作瞬跳、`seen_bosses` 存档往返与旧档兼容；
   - 破韧 `0.12s` / 斩杀 `0.35s` 慢镜期间 `Engine.time_scale == 1.0` 且暂停冻结；
   - 4 伙伴气泡触发与 `6.0s` 防刷屏、药花抛物线与即时可拾、HUD 伙伴胶囊显示/离队隐藏；
   - 灶街 `stage == 3` 炊烟与 `main_step == 31` 第十一双筷子状态、主线调查 `site_echoes` 生成与衰减；
   - 6 段程序化音效可播放、采样峰值 `≤ -5.0 dBFS`、0 削波、退出 0 泄漏；
   - 提示条与技能栏、双首领顶置条与头顶条零重叠断言。
2. **全量隔离回归与基准**：Godot 4.7.2 隔离 OpenGL 全套 15 组渲染回归（含户外 21 项）全绿、0 脚本错、0 泄漏；[离线试剑台](../tools/fudi-duel/index.html) `448` 组通过；RTX 3060 720p 两档三轮帧时基准标准档 P95 `< 8 ms`、最慢 `< 16.67 ms`；`tools/check_docs.py` 保持 `0 errors`。
3. **视觉与交付产出**　直接更新主福地、[同机位对照图](figures/fudi-overhaul-phase4.png)、本文档与 [PROJECT_STATUS.md](../PROJECT_STATUS.md)。本次取消独立试玩包，真人和低配验收按第八节另行记录。

---

## 八、统一验证门禁

### 2026-12-27 阶段结果

同一台 RTX 3060，Godot 4.7.2 OpenGL，1280×720，独立工程和 UUID 用户目录，后台静音。沿用 Phase 0 主表的两工作线程、关闭垂直同步、预绘 30 帧和每组 6 秒的设置。每阶段依次采样灶街首领、湿地雷雨、炭林疾风、双首领，两档各三轮。表中「最高 P95」为 12 组 P95 的最大值，「最慢」包括恢复模拟与首击。单位为毫秒。

| 阶段 | 渲染 15 组 | 其中户外 21 项目 | 试剑台 | 标准最高 P95 / 最慢 | 流畅最高 P95 / 最慢 | 两档总帧数 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Phase 0 | 6,805 | 2,166 | 448 | 5.929 / 12.676 | 5.681 / 9.838 | 39,141 |
| Phase 1 | 6,876 | 2,170 | 448 | 6.626 / 13.492 | 6.586 / 10.629 | 35,668 |
| Phase 2 | 7,214 | 2,454 | 448 | 6.028 / 16.144 | 5.809 / 9.818 | 37,131 |
| Phase 3 | 7,297 | 2,454 | 448 | 6.470 / 15.662 | 6.104 / 9.216 | 36,948 |
| Phase 4 | 7,456 | 2,455 | 448 | 4.026 / 10.671 | 3.913 / 7.332 | 50,566 |

- 各阶段最终回归均为零失败。表内按独立断言计，进度组拆成三批，户外检查只计一次。另验可见区域边界，Phase 1–4 均为零失败。Phase 3 含八首领 398 项、装备与融合 363 项、共鸣 51 项、破韧 50 项及重塑专项 85 项。七条临时存档写入失败日志来自故障注入测试。
- Phase 1 初次退出时有一次音频资源尚未释放，整批重跑通过。Phase 2 修正背焰重复计时和键盘转向，按垫步、击退与硬直更新测试站位。Phase 3 将空挥测试区与可攻击物隔开，余震击杀点移出后续垫步的拾取范围。装备和像素特效两套在两个独立目录各复跑 1,927 项通过，保留原失败日志和复验结果。
- Phase 4 专项 38 项及跨进程重读 2 项通过，主线 314 项、同行 49 项、音频 273 项通过。复测期间，动作测试退出曾报告 6 个音频对象未释放，另有一项后台加载断言碰上了切图淡入淡出。动作测试改用共用的实时时钟等待释放，音频测试在换曲完成后再发起加载。保留原断言与失败日志，动作测试另起三个进程，各 46 项通过。
- 本机 `.local/overhaul-p4-1227/anchor/pre-overhaul.zip` 保存 Phase 4 开始前的 4,179 个文件并逐个校验 SHA-256。本阶段复核角色目录、主角脚本和音频清单共 67 个文件，均与快照一致。`p4/verify.txt` 记录复测，`p4/audit.txt` 核对 87 份日志，未发现脚本错误或退出泄漏。`p4/outdoor.txt` 记录户外子集，`p4/perf-data/` 保留每帧数据。基准沿用天气测试设置，关闭存档写入。测试工程仅用于自动验证。
- 本机 `.local/overhaul-1227-1716/` 下的 `anchor/pre-overhaul.zip` 是进入 Phase 1 前的 4,158 文件快照。逐字节核对角色目录、角色脚本、投影脚本和存档脚本共 67 个文件，均与快照一致。`p1`、`p2`、`p3` 各自保存工程、测试、逐组日志和 `bench.txt`。逐帧记录在 `p1/bench-3/`、`p2/perf-data/` 和 `p3/perf-data/`。
- Phase 3 隔离试玩副本已验证灶街加载、曲目播放状态与游戏内正常退出，随后移至回收站。主工程及回归记录保留。未提交、打标签或推送。

### 人工验收清单（均待验）

Phase 0 见第三节。以下各阶段分别安排 10 分钟，建议使用已解锁武学和装备的隔离档。核显需另记设备、帧时及异常场景。

| 阶段 | 0–3 分钟 | 3–6 分钟 | 6–10 分钟 |
| --- | --- | --- | --- |
| Phase 1 | 灶街走到地图边缘，检查近距提示与迷雾 | 用鼠标和键盘切行囊、委托、确认框 | 检查双首领血条、绝技、低血提示及药品冷却是否遮挡 |
| Phase 2 | 纯键盘打三段、引怪、贴墙打断 | 切键鼠，实试篝火 F、I 转向与三招取消 | 与首领打到半血，观察连携预警、看破时机与反击 |
| Phase 3 | 检查装备页亮灭，实试风火与镜影 | 在晴天和雨天比较雷阵，用 J 第三段和 L 破冰 | 破韧接双环，试热汤护盾、泉韵退款与护符卸下 |
| Phase 4 | 靠近未见过的首领，分别用移动、闪避和攻击跳过卷轴 | 试破韧、斩杀及岑尺预警，观察双首领血条，听重斩与钟磬 | 带叶汀接花，调查后沿金萤走向光门，回灶街查看晚炊、家书和筷子 |

另需用纯键盘和键鼠各走通关键章节与多场首领战，实试五种流派、闪避取消与半血连携。用同一音量实听六段短音效及八首首领配乐转段，补录核显两档帧时。以上均未签收。脚本截图、动图及离线模型只作为自动验证证据。

### 原定验证要求

1. **自动化回归门禁**：每个 Phase 结束后在独立工程副本与 UUID 用户目录下跑通 Godot 4.7.2 OpenGL 全套 15 组渲染回归（基线 `6,796` 项，随新功能只增不减）+ 户外光影/风动专项（`2,161` 项基线）+ [离线试剑台](../tools/fudi-duel/index.html) 448 组基准。
2. **性能门禁**：RTX 3060 `1280×720` 标准档 P95 `< 8 ms`、最慢帧 `< 16.67 ms`；流畅档全场景稳定 60 FPS；核显实测数据落盘备查。
3. **文档与链接门禁**：运行 `tools/check_docs.py` 保持 `0 errors`；每阶段事实变更同步更新至 [PROJECT_STATUS.md](../PROJECT_STATUS.md)。
4. **真人验收门禁**：每个 Phase 交付同机位前后对比截图与 10 分钟上手检查清单，本轮先保留待验清单，实测后再填写观感和手感结论。
