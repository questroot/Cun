# 《福地》可玩性与终局深度实施计划 · 2026-12-27

> [!IMPORTANT]
> **2026-12-27 三波已按推荐项实施。** 下文保留最初的设计数值。回归范围和待人工验证项见[共享项目状态](../PROJECT_STATUS.md)。

## 实施结果

1. 八位常驻首领和演武幻影有[破韧与三种元素共鸣](fudi-resonance.md)，守箱首领没有韧性条。同期第七招 P 每次命中削韧 48。十枚[地脉护符](fudi-equipment.md#地脉护符)共用三槽，C 打开。试剑台支持三枚输出护符和开局 3 秒破防，保留无护符基准。
2. [青岚灶街演武碑](fudi-arena.md)位于休息点右侧，E 进入。挑战沿用装备、护符、武学和难度，独立战斗，固定晴天，禁用同行与补给。首胜发奖，终极双首领或连战解锁金霞。星纹石庭仍独立。
3. 任一休息点按 E 可切换[四位伙伴](fudi-npcs.md#同行伙伴)。[世界事件](fudi-world-events.md)加入每夜一次的灯灵、季节轮动和每 180 秒有效探索时间一单的精英悬赏。灯灵限时 18 秒，换区消失。当晚不能通过换区或读档重复刷新。
4. [存档](fudi-progress.md#护符伙伴演武与悬赏存档)沿用 v6，新增四个可选字段。[进度回归](../tests/fudi-progress.tests.ps1)纳入六个专项和跨进程复读。

## 基线与核心目标

当前福地已完成 `v6` 存档、8 位首领生命校准（`1,900–4,350`，详见 [八首领击破时间与首秒伤害](fudi-balance-model-2026-12-27.md)）、5 套纸娃娃染衣披风、5 把武器×新武学联动、十域地方玩法（4 馆 6 室 + 6 处野外机关）、2 种篝火小游戏以及 [收敛打磨方案](fudi-polish-plan-2026-12-27.md) 中的流畅档、鼠标辅助与新音效等基础设施。

本计划不再新增彼此孤立的小系统，核心目标是**把既有系统互连产生化学反应**，并补齐毕业神装后的终局舞台。

---

## 三波排期与依赖总览

| 波次 | 优先级 | 包含内容 | 主要涉及文件 | 存档兼容性 | 验收入口 |
| --- | --- | --- | --- | --- | --- |
| **Wave 1**<br>战斗深度与 Build 粘合 | **P0** | ① 首领「破韧 / 破防踉跄」<br>② 「天气 × 技能」元素共鸣<br>③ 「地脉护符」（10 枚解锁 / 3 槽混搭） | [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_boss_health_bar.gd](../card-demo/scripts/scenes/fudi_boss_health_bar.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)、[fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)、[fudi_equipment.gd](../card-demo/scripts/scenes/fudi_equipment.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)、拟新增 `fudi_charms.gd` | 沿用 `v6`；新增可选字段 `equipped_charms`（默认 `[]`），兼容 `v1–v6` 旧档 | `boss`、`equipment`、`weather`、`fudi-progress` + 新建专项 |
| **Wave 2**<br>毕业终局舞台 | **P1** | ④ 「演武试炼 / Boss Rush 擂台」（单挑计时评级 + 3 组双首领 + 八连战） | [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_hero.gd](../card-demo/scripts/scenes/fudi_hero.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)、拟新增 `fudi_arena.gd` | 沿用 `v6`；新增可选字段 `arena_records` | `boss`、`fudi-progress` + 新建 `fudi_arena_smoke.gd` |
| **Wave 3**<br>世界活态与陪伴 | **P2** | ⑤ 「同行伙伴席位」（4 位可切换伙伴）<br>⑥ 「昼夜 / 季节动态事件 + 随机精英悬赏」 | [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_npcs.gd](../card-demo/scripts/scenes/fudi_npcs.gd)、[fudi_guide_cat.gd](../card-demo/scripts/scenes/fudi_guide_cat.gd)、[fudi_camp_games.gd](../card-demo/scripts/scenes/fudi_camp_games.gd)、[fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)、[world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)、拟新增 `fudi_companion.gd` 与 `fudi_world_events.gd` | 沿用 `v6`；新增可选字段 `companion`、`bounty` | `fudi-npcs`、`weather`、`exploration` + 新建专项 |

**存档兼容边界**：全部波次均沿用 `user://fudi_expedition_v1.json`（`VERSION = 6`），只增可选字段，100% 向下兼容 `v1–v6` 旧档；绝不读写灵伴或海底水世界存档。

---

## Wave 1：战斗深度与 Build 粘合（P0，最高投入产出比）

### 1.1 首领「破韧 / 破防踉跄」机制

- **设计目标**：配合新校准的 `1,900–4,350` 血量长战曲线（[fudi-balance-model-2026-12-27.md](fudi-balance-model-2026-12-27.md)），打破匀速“躲圈→刮痧→半血加速”的疲劳感，赋予 6 招“削韧 vs 爆发”的清晰分工。
- **范围**：仅作用于 **8 位地图常驻首领**（守箱弱化首领不加韧性条，避免界面过杂；是否扩展至守箱首领见文末拍板项）。
- **核心数值与规则**：
  - **韧性上限**：内环（`H02` / `H06` / `H03`）`120`，外环（`H01` / `H05` / `H04`）`150`，高阶（`H07` / `H08`）`180`（`hard_mode` 险境试炼 `×1.2`，向上取整）；
  - **招式削韧值**：`J` `8`、`K` `6`、`U` `14`、`I` `16`、`L` `36`、`O` `42`；**看破反击额外 `+30`**；雪岭暖炉风雪打断直接清空韧性；
  - **破防踉跄（`3.0` 秒）**：韧性归零时立即打断当前 `windup` 蓄力预警，停止移动与出招；期间承受所有直接伤害 **`×1.5`（向上取整）**，并震落 `2` 枚光球（靠近自动拾取，各回复 `15` 生命 / `20` 法力）；
  - **保护与重置**：破防结束恢复满韧性并进入 `4.0` 秒韧性保护期（防无限连控）；玩家重伤调用 `reset_region_alive()` 时同步恢复满韧性与清除保护期。
- **涉及文件与改动点**：
  - [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)：为地图首领维护 `poise` / `max_poise` / `stagger_left` / `poise_immune`，在 `tick()` 中处理踉跄暂停、光球生成与保护期递减；
  - [fudi_boss_health_bar.gd](../card-demo/scripts/scenes/fudi_boss_health_bar.gd)：在下方大血条正下方绘制 `5px` 细白金韧性条，破防期间闪烁金白脉冲并标注「破防 · 伤×1.5」；
  - [fudi.gd](../card-demo/scripts/scenes/fudi.gd)：`_damage()` 按招式及看破状态扣减韧性，破防期应用 `×1.5` 易伤，复用 `boss_phase` / `evade_counter` 音效与强顿帧。
- **兼容与测试**：常规未打破防时，既有 [boss_smoke.gd](../card-demo/scripts/tests/boss_smoke.gd) 的伤害断言不受影响；新建 `fudi_poise_smoke.gd` 覆盖削韧累加、破防打断蓄力、`×1.5` 易伤、光球拾取、保护期、暂停冻结与重伤重置。

### 1.2 「天气 × 技能」3 组元素共鸣反应

- **设计目标**：把既有 [fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd) 的 7 种天气、雨后湿路与 [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd) 的灼烧/减速状态联动起来。所有共鸣均为**二次追加伤害**，统一走 `secondary_damage()`（不递归触发装备特效，防止死循环）。
- **三组共鸣规则**：

| 反应名 | 触发条件 | 效果与约束 |
| --- | --- | --- |
| **感电连锁** | 当前天气为 `rain` / `storm`，或目标位于雨灯湿地开闸浅滩，且被 **`O` 引雷诀**命中 | 从主目标向 `220` 像素内最多 `2` 名额外敌方目标弹射电弧，各造成 **`28` 追伤**；普通怪附加 `0.8s` 麻痹停顿，首领改为额外 `18` 削韧（不强控） |
| **风火卷** | 目标带有烽炉灼烧，被 **`U` 回旋斩**命中；或在 **`wind` 疾风天气**下受到火系触发 | 在目标周围 `165` 像素内扩散灼烧，并立刻结算一次 **`24` 爆燃追伤**；内置 `1.5s` 冷却防同帧连爆 |
| **碎冰重击** | 目标带有骨枝减速，或在 **`snow` 霜雪天气**下被 **`L` 震荡**或坠岩余震命中 | 追加 **`35%` 破冰额外伤害**（向上取整，上限 **`+35`**）并飞溅冰晶火花 |

- **涉及文件**：
  - [fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)：新增只读查询 `current_weather(region)` 与 `is_wet_combat(region, point)`；
  - [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)：接入三组反应判定与冷却管理（切图清空冷却）；
  - [fudi.gd](../card-demo/scripts/scenes/fudi.gd)：命中路径传递技能与目标位置触发共鸣；
  - [pixel_vfx.gd](../card-demo/scripts/scenes/pixel_vfx.gd)：复用既有雷/火/冰图集绘制连锁电弧、火旋与冰晶反馈。

### 1.3 「地脉护符」（10 枚地方玩法解锁 + `C` 面板 3 槽混搭）

- **设计目标**：让十域 4 座室内（[fudi_interiors.gd](../card-demo/scripts/scenes/fudi_interiors.gd)）与 6 处野外机关（[fudi_field_events.gd](../card-demo/scripts/scenes/fudi_field_events.gd)、[fudi_routes.gd](../card-demo/scripts/scenes/fudi_routes.gd)）的完成结果直接转化为永久构筑选择，打通“解谜探索 ↔ 动作 Build”。
- **10 枚护符清单**（解锁状态直接派生自既有 `interiors` / `field_events` / `routes` 字段，**旧档已完成即自动解锁**）：

| 区域 | 解锁条件 | 护符名 | 效果 |
| --- | --- | --- | --- |
| 青岚灶街 | 食堂两桌上菜（`interiors.grove >= 6`） | **热汤印** | 使用回血补给时顺带回复 **`20` 法力** |
| 旧城邮驿 | 找回密室家书（`interiors.post >= 4`） | **急递印** | 闪身冷却 **`-0.18s`**，过门轻身时长翻倍（`24s`） |
| 赤岩钟楼 | 锻压取铁（`interiors.quarry >= 5`） | **重锻印** | `L / O` 削韧效率 **`+30%`**，对破防目标伤害再 **`+15%`** |
| 灵泉记录站 | 寻回灵泉遗物（`field_events.runes >= 4`） | **泉韵印** | 法力自然回复 **`+2.5/s`**，`K / I` 伤害 **`+12%`** |
| 归航救援营 | 救援守旗或归航转镜完成（`rescue >= 2` 或 `beacon == 16`） | **聚光印** | 看破反击窗口延长至 **`2.0s`**，且看破额外回蓝 **`+10`** |
| 雨灯湿地 | 开闸清浅滩伏兵（`routes.wetland >= 3`） | **引潮印** | 感电连锁弹射目标 **`+1`**，湿地/雨天移速 **`+10%`** |
| 断桥驿路 | 架桥清直桥伏兵（`routes.causeway >= 3`） | **跨渊印** | 闪身距离 **`+24%`**，无敌帧 **`+0.03s`** |
| 松烟炭林 | 扑灭全部山火（`field_events.fires == 0`） | **阻燃印** | 免疫邮箱与灼烧扣血，烽炉/余烬/风火卷伤害 **`+20%`** |
| 镜沙档案馆 | 三印镜阵合一（`interiors.archive >= 3`） | **镜影印** | 闪身在原地留下持续 **`2.0s`** 的镜像残影，吸引普通守卫与伏兵仇恨 |
| 霜脊瞭望岭 | 点燃全部三座暖炉（`field_events.braziers == 7`） | **寒炉印** | 碎冰重击额外增伤 **`+15%`**，暖意持续延长至 **`65s`** |

- **涉及文件**：
  - 拟新增 `card-demo/scripts/scenes/fudi_charms.gd`：存放 10 枚护符定义、解锁判定函数 `unlocked(id, game)` 与上限校验（默认最多 **`3` 槽**，见文末拍板项）；
  - [fudi_equipment.gd](../card-demo/scripts/scenes/fudi_equipment.gd)：顶部新增第 4 页签「地脉护符」，支持点击穿戴/卸下与悬停说明；
  - [fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)：新增可选数组字段 `equipped_charms`（校验元素合法、不重复、均已解锁且长度 `<= MAX_SLOTS`，旧档缺省 `[]`）。

---

## Wave 2：毕业终局舞台 ——「演武试炼 / Boss Rush 擂台」（P1）

- **定位与隔离原则**：
  - 在青岚灶街或赤岩钟楼增设一座「演武碑」（或同时关联 [StoneCourt.tscn](../card-demo/scenes/StoneCourt.tscn)，见文末拍板项）；
  - 进入擂台后冻结并隔离主世界怪物与进度，**战败直接返回演武碑前，不扣灵晶、不计入重伤次数、不破坏正式探索档**。
- **三种挑战模式**：
  1. **单挑重战（计时评级）**：挑选任意已击败的 `H01–H08` 重打，记录最快击破秒数，按配装基准颁发 **铜 / 银 / 金印** 评级；
  2. **双首领同场（3 组主题组合）**：复用 [fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd) 与范围着色器已验证的双首领同场能力：
     - 「火与冰」：`H06 锈钟守望者 + H05 霜典记录者`
     - 「林与刃」：`H02 荆冠鹿骑 + H01 残旗剑士`
     - 「潮与夜」：`H07 覆潮渊君 + H08 蚀月狩主`（终极挑战）
  3. **八首领连战（Boss Rush）**：依次挑战 `H01 → H08`，每轮间隙恢复 `50%` 生命与全部法力，记录总耗时。
- **奖励回流**：首次通关各挑战发放灵晶与玄铁/融合材料；通关终极双首领「潮与夜」或八首领连战，解锁**专属披风/染衣秘色**（接入 [fudi_hero.gd](../card-demo/scripts/scenes/fudi_hero.gd) 的 `DYES` / `reward_material`）。
- **涉及文件**：
  - 拟新增 `card-demo/scripts/scenes/fudi_arena.gd`：管理擂台进出、波次、计时评级与隔离快照；
  - [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_hero.gd](../card-demo/scripts/scenes/fudi_hero.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)（新增可选字典字段 `arena_records` 保存各挑战最快秒数、评级与首通奖励标记）。

---

## Wave 3：世界活态与冒险陪伴（P2）

### 3.1 「同行伙伴席位」（4 位伙伴，篝火旁切换）

- **约束原则**：每次仅携带 **1 位**；纯辅助陪伴，不抢主角操作权、不受敌人伤害；暂停与切图时自动跟随/复位，遵循 [fudi_npcs.gd](../card-demo/scripts/scenes/fudi_npcs.gd) 寻路与可见性边界。
- **4 位伙伴设计**：

| 伙伴 | 解锁来源 | 陪伴效果 |
| --- | --- | --- |
| **归航橘猫** | 完成归航转镜（复用 [fudi_guide_cat.gd](../card-demo/scripts/scenes/fudi_guide_cat.gd)） | 自动拾取半径 **`32 → 96`**，靠近未开宝箱/未碎陶罐时主动奔向并轻叫提示 |
| **叶汀** | 完成叶汀委托 | 战斗中每 **`25s`** 在玩家附近地面抛出一朵清露药花，踩上回复 `18` 生命并清除灼烧 |
| **洛铸** | 完成洛铸委托 | 玩家触发看破反击或首领破防时，补丢一记破甲飞锤追加 **`24` 伤害与 `20` 削韧** |
| **岑尺** | 完成岑尺委托 | 迷雾开图视野半径 **`+25%`**，并在小地图常驻标出当前区域的宝箱与精英悬赏位置 |

- **涉及文件**：拟新增 `card-demo/scripts/scenes/fudi_companion.gd`；接入 [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[fudi_camp_games.gd](../card-demo/scripts/scenes/fudi_camp_games.gd)（或在篝火休息弹窗新增「更换同行伙伴」）、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)（可选字符串字段 `companion`，缺省 `""`）。

### 3.2 「昼夜 / 季节动态事件 + 随机精英悬赏」

- **夜间限定事件**（`weather.hour() >= 20.0 or weather.hour() < 4.5`）：
  - 当前区域随机路灯旁刷新 1 只「游荡夜灯灵」，不主动攻击、靠近受惊逃跑；限时 **`18` 秒**击破掉落 **`灵晶 ×2` + 随机稀缺材料 `×2`**。
- **四季生态轮动加成**（复用 [fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd) 的季节时钟）：
  - **春**：再生药圃生长速度 **`+30%`**；
  - **夏**：炎阳天气下怪物额外掉 `1` 份金属/矿砂；
  - **秋**：击碎陶罐与开箱额外附赠 `1` 份随机草药或灵晶；
  - **冬**：霜雪天气下 `L / O` 附带寒气微减速（与碎冰重击自然联动）。
- **动态精英悬赏**：
  - 每累计有效探索 **`180` 秒**且场上无活跃悬赏时，在已解锁区域随机刷出 1 只带词条的「异变游荡头目」（3 种词条：**迅捷** 移速 `+30%` / **铁壁** 自带 `80` 点周期刷新护盾 / **雷纹** 受击周期释放放电预警）；
  - `M` 地图与小地图高亮标记；击杀必掉 **`1` 件异变装备**或 **`玄铁 ×4 + 灵晶 ×3`**。
- **涉及文件**：拟新增 `card-demo/scripts/scenes/fudi_world_events.gd`；接入 [fudi_weather.gd](../card-demo/scripts/scenes/fudi_weather.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)（可选字段 `bounty`）。

---

## 统一回归验收与兼容性门禁

1. **自动化回归（独立工程副本 + 隔离 UUID 用户目录）**：
   - **Wave 1**：拟新增 `fudi_poise_smoke.gd`、`fudi_resonance_smoke.gd`、`fudi_charms_smoke.gd`，并复跑 `tests/boss.tests.ps1 -Render`、`tests/equipment.tests.ps1 -Render`、`tests/weather.tests.ps1 -Render`、`tests/fudi-progress.tests.ps1 -Render`。
   - **Wave 2**：拟新增 `fudi_arena_smoke.gd`，并复跑 `tests/boss.tests.ps1 -Render`、`tests/fudi-progress.tests.ps1 -Render`。
   - **Wave 3**：拟新增 `fudi_companion_smoke.gd`、`fudi_world_events_smoke.gd`，并复跑 `tests/fudi-npcs.tests.ps1 -Render`、`tests/weather.tests.ps1 -Render`、`tests/exploration.tests.ps1 -Render`。
2. **可见性与存档安全边界**：
   - 所有新增世界实体（镜像残影、演武碑、夜灯灵、精英悬赏、同行伙伴）均须遵守 [项目游玩工具](../tools/play_mcp/README.md) 边界：仅通过 `play_visible()` 暴露屏内可见信息，不泄密屏外或未解锁内容；
   - 新增可选字段须在 [fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd) 中验证非法值拒绝与 `v1–v6` 旧档无损加载；
   - 若地脉护符影响常规直伤数值，需同步核对是否纳入 [离线试剑台](../tools/fudi-duel/index.html) 试算；
   - 每次更新后运行 `tools/check_docs.py`（保持 `0 errors`），按事实更新 [共享项目状态](../PROJECT_STATUS.md)。

---

## 原方案中的设计选项

以下为原始选项，实施选择见[实施结果](#实施结果)。

1. **破韧系统覆盖范围（Wave 1.1）**：仅作用于 **8 位地图首领**（推荐，界面清爽、节奏可控），还是同步加给异变宝箱守箱首领？
2. **地脉护符佩戴上限（Wave 1.3）**：同时佩戴 **3 枚**（推荐，兼顾取舍与构筑空间），还是 **2 枚**（更克制防数值膨胀）？
3. **演武试炼入口位置（Wave 2）**：放在 **青岚灶街 / 赤岩钟楼的演武碑**（推荐，流程中随时可练手），还是直接复用并整合进 **星纹石庭**？
4. **推进顺序**：是否按 **Wave 1 → Wave 2 → Wave 3** 顺序，先从 **Wave 1**（破韧 + 元素共鸣 + 地脉护符）启动？
