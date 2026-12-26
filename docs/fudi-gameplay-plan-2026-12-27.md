# 《福地》下一阶段玩法优化实施计划 · 2026-12-27

> [!IMPORTANT]
> **2026-12-27 已按推荐方案实施三个阶段。** 下文保留实施前的规则、对照基线和备选设计。验证范围与实际状态见[共享项目状态](../PROJECT_STATUS.md)。

本轮采用棱光长刀两侧各 0.10 弧度的半基础伤害箭、灶街生成序号为 0 的普通箱无武器保底、内环默认快传与外环逐域探索解锁。融合仍可升至 +10，本轮暂缓额外的 +5 和 +10 里程碑。旧档沿用 v5 的兼容读取方式，具体规则见[战斗](fudi-refinements.md)、[装备](fudi-equipment.md)、[委托](fudi-npcs.md)、[宝箱](fudi-chests.md)、[地图](fudi-maps.md)、[首领](fudi-bosses.md)和[试炼与存档](fudi-progress.md)。

## 基线说明

本计划基于 2026-12-27 复测通过后的工作区版本（详见 [2026-12-26 试玩问题记录](fudi-playtest-2026-12-26.md)）。该版本已完成重伤重整与替身符、闲置材料秘药、商人回收换灵晶、建筑风险契约与门侧石碑、战败当帧血量刷新及斜路缘轻滑，并通过 2,293 项 `-Render` 回归与普通玩家复测。

在此基础上，本计划聚焦**战斗操作反馈、Build 联动深度、NPC 实质回报与中后期探索/首领节奏**，拆分为三批可独立交付与回归验证的阶段。

---

## 总览排期与依赖

| 阶段 | 核心目标 | 主要涉及文件 | 存档兼容性 | 验收入口 |
| --- | --- | --- | --- | --- |
| **Phase 1**<br>战斗操作与反馈 | 完美闪避「看破反击」、`1/2` 快捷补给键、远程 `K/I` 轻度锥形吸附 | [fudi.gd](../card-demo/scripts/scenes/fudi.gd) | 沿用 `v5`，**无需新增字段**（均为局内瞬态） | `fudi-refinements`、`exploration`、`boss` |
| **Phase 2**<br>Build 与 NPC 闭环 | 5 把武器与 `U/I/O` 联动（含可选融合 `+5/+10` 里程碑）、10 位 NPC 回报与长祷者行踪、灶街首把武器保底 | [equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)、[equipment_catalog.gd](../card-demo/scripts/scenes/equipment_catalog.gd)、[equipment_fusion.gd](../card-demo/scripts/scenes/equipment_fusion.gd)、[fudi_npcs.gd](../card-demo/scripts/scenes/fudi_npcs.gd)、[fudi_supplies.gd](../card-demo/scripts/scenes/fudi_supplies.gd)、[world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd)、[fudi_chests.gd](../card-demo/scripts/scenes/fudi_chests.gd)、[npc_shop_catalog.gd](../card-demo/scripts/scenes/npc_shop_catalog.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd) | 沿用 `user://fudi_expedition_v1.json` `v5`，仅按需新增可选字段，向下兼容 v1–v5 旧档 | `equipment`、`fudi-npcs`、`npc-exchange`、`chests`、`fudi-progress` |
| **Phase 3**<br>探索节奏与首领高潮 | `M` 键外环快传分级解锁 + 过门轻身增益、6 位首领半血转阶段、胜利成绩单与可选「险境试炼」（复用陷阱） | [fudi.gd](../card-demo/scripts/scenes/fudi.gd)、[world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)、[fudi_traps.gd](../card-demo/scripts/scenes/fudi_traps.gd)、[trap_catalog.gd](../card-demo/scripts/scenes/trap_catalog.gd)、[fudi_chests.gd](../card-demo/scripts/scenes/fudi_chests.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd) | 沿用 `v5`；探索解锁复用既有 `explored`，其余（`enraged`、`stats`、`hard_mode`）均为可选字段 | `boss`、`chests`、`traps`、`fudi-progress`、`exploration` |

**推荐执行顺序**：Phase 1 → Phase 2 → Phase 3。三批彼此解耦，每批完成后独立跑对应回归并更新 [共享项目状态](../PROJECT_STATUS.md)。

---

## Phase 1：战斗操作与反馈升级（最高性价比，先落地）

### 1.1 完美闪避「看破反击」

- **现状与入口**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd) 的 `take_enemy_hit()` 在 `dodge_age < DODGE_SAFE` 时已置 `dodge_success = true` 并通过 `PlayerVFX.draw_evade` 播放闪光特效，但无任何战斗数值回报。
- **具体规则**：
  - 单次闪避**首次**触发 `dodge_success` 时：
    - 立即回复 **`15` 点法力**（不超过 `MAX_MANA`）；
    - 开启 **`counter_left = 1.2` 秒**的反击窗口（受游戏暂停冻结，切图与战败时清空）。
  - 反击窗口内，下一次 **`J`（斩击）或 `U`（回旋斩）命中敌人**触发「看破反击」：
    - 本次直接伤害 **`×1.4`（向上取整）**；
    - 立即清零 `cooldowns.j`（方便衔接三段斩）；
    - 弹出金色浮字与加强顿帧，并消耗 `counter_left`（单次窗口最多触发一次）。
- **改动点（[fudi.gd](../card-demo/scripts/scenes/fudi.gd)）**：
  - 新增常量与状态：`COUNTER_MANA := 15.0`、`COUNTER_WINDOW := 1.2`、`COUNTER_SCALE := 1.4`、`var counter_left := 0.0`；
  - `take_enemy_hit()`：在 `if not dodge_success:` 分支内回蓝并置 `counter_left = COUNTER_WINDOW`；
  - `_process()`：非暂停、非结算状态下递减 `counter_left`；
  - `_clear_combo()`：归零 `counter_left`（同步覆盖切图与结算清理）；
  - `attack()` / `_damage()`：标记本次 `J/U` 是否消耗看破，命中敌人时按 `COUNTER_SCALE` 向上取整增伤、清零 `cooldowns.j` 并触发浮字与强顿帧；
  - `_draw_player_feedback()`：当 `counter_left > 0.0` 时在角色脚下绘制金环提示。
- **风险与测试**：
  - 在 [fudi_combo_smoke.gd](../card-demo/scripts/tests/fudi_combo_smoke.gd) 与 [fudi_refinements_smoke.gd](../card-demo/scripts/tests/fudi_refinements_smoke.gd) 新增断言：完美闪避回复 15 法力、1.2s 内 `J/U` 伤害 `×1.4` 且 `cooldowns.j == 0`、窗口过期不触发、暂停冻结、切图清空、同一闪避不重复回蓝。
  - 确认普通闪避（未避开伤害）不触发 `counter_left`，避免影响 [boss_smoke.gd](../card-demo/scripts/tests/boss_smoke.gd) 与 [equipment_effects_smoke.gd](../card-demo/scripts/tests/equipment_effects_smoke.gd) 的精确伤害断言。

### 1.2 快捷补给键盘快捷键（`1` / `2`）

- **现状与入口**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd) 的 `_build_hud()` 中 `potion_buttons` 仅支持鼠标点击；[项目游玩工具](../tools/play_mcp/README.md) 的按键白名单已放行 `1/2/3/4`。
- **具体规则**：
  - `_unhandled_input()` 在非暂停、非结算状态下监听：
    - `KEY_1` → `supplies.use_quick("health")`；
    - `KEY_2` → `supplies.use_quick("mana")`。
  - `_refresh_ui()` 中按钮文案更新为 **`1 回血 ×N`** 与 **`2 回蓝 ×N`**；
  - `_build_hud()` 中 `Esc` 菜单操作说明同步补充 **`1 / 2 快捷补给`**。
- **改动点**：仅 [fudi.gd](../card-demo/scripts/scenes/fudi.gd)（`_unhandled_input()`、`_refresh_ui()`、`_build_hud()` 菜单提示文案）。
- **风险与测试**：
  - 检查 [fudi_refinements_smoke.gd](../card-demo/scripts/tests/fudi_refinements_smoke.gd) 是否对 `potion_buttons` 文案做了精确字符串匹配，如有则同步适配为新文案或包含匹配。
  - 新增真实按键 `KEY_1` / `KEY_2` 消耗低恢复量补给、满血/满蓝不扣、暂停/战败禁用断言。

### 1.3 远程技能 `K` / `I` 轻度锥形瞄准吸附

- **现状与入口**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd) 的 `attack()` 中 `O`（引雷诀）已有前方 `420` 像素索敌，而 `K`（灵弹）与 `I`（穿云箭）严格沿 8 向 `facing` 发射，斜角敌人命中容错较低。
- **具体规则**：
  - 新增辅助函数 `_aim_direction(max_range: float, half_angle_deg: float) -> Vector2`：
    - 仅在 `combat_targets()`（不含陶罐，避免无意抢锁）的存活目标中筛选；
    - 要求距离 `<= max_range`、与 `facing` 夹角 `<= half_angle_deg`，且 `get_node("Bosses").visible_path(player_foot, enemy.position)` 通畅（不隔墙吸附）；
    - 优先选夹角最小的目标（夹角相近时取距离最近）；无合适目标时原样返回 `facing`。
  - 调用参数：
    - `K`（灵弹）：`max_range = 500.0`，`half_angle_deg = 18.0`。装备 `棱光长刀` 时，三向灵弹以吸附后的中心角向左右各偏 `±0.18 rad`；
    - `I`（穿云箭）：`max_range = 700.0`，`half_angle_deg = 18.0`。在 `_release_spell()` 放箭瞬间按当时位置与朝向重新吸附一次（兼容拉弓期间移动）。
- **改动点**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd)（新增 `_aim_direction()`，调整 `attack()` 的 `k` 分支与 `_release_spell()` 的 `i` 分支）。
- **风险与测试**：
  - 正前方、背向敌人及无敌人场景下返回值严格等于原 `facing`，兼容所有旧弹道测试；
  - 在 [fudi_refinements_smoke.gd](../card-demo/scripts/tests/fudi_refinements_smoke.gd) 与 [fudi_martial_arts_smoke.gd](../card-demo/scripts/tests/fudi_martial_arts_smoke.gd) 补充：`12°` 偏移目标自动命中、`25°` 偏移不吸附、障碍墙后目标不吸附。

---

## Phase 2：Build 联动、NPC 实质回报与开荒武器保底

### 2.1 五把武器与 `U / I / O` 新武学联动 + 融合 `+5 / +10` 里程碑

- **现状与入口**：[equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)（`attack_radius()`、`direct_damage()`、`after_hit()`、`after_attack()`）、[equipment_catalog.gd](../card-demo/scripts/scenes/equipment_catalog.gd)、[equipment_fusion.gd](../card-demo/scripts/scenes/equipment_fusion.gd)。当前武器特效与烽炉 5 件套均只覆盖早期 `J/K/L`，新武学 `U/I/O` 基本游离在配装之外。
- **武器与套装联动规则**（保留全部既有 `J/K/L` 效果不变，向下兼容旧回归）：

| 装备 | 新增联动（面向 `U / I / O` 及击杀） |
| --- | --- |
| `w01-ashen-echo` 灰烬回响 | `J` 或 `U` 命中均触发 `0.35s` 延迟余烬（共享 `2.0s` 内置冷却 `echo_ready`） |
| `w02-ruinsplitter` 裂墟重刃 | `direct_damage()` 已覆盖所有 `kind != ""` 的斩杀增伤；补充：对生命 `<= 35%` 目标完成斩杀击杀时返还 **`8` 点法力**（不超过 `MAX_MANA`） |
| `w03-prism-saber` 棱光长刀 | `I` 穿云箭额外在两侧发射两支窄角（`±0.10 rad`）折射光箭（伤害为 `ATTACKS.i.damage` 的 `50%`，向上取整；或二选一改为命中首目标后扇形折射 2 颗小灵弹，见文末拍板项） |
| `w05-bone-halberd` 骨枝长戟 | `U` 回旋斩半径 **`+36`**，且命中同样附加 `2.0s` 的 `35%` 减速 |
| `w06-falling-crag` 坠岩重锤 | `O` 引雷诀落地释放后 `0.45s`，在落点追加一次半径 **`110`**、伤害 **`14`** 的范围余震 |
| `s2` 烽炉 5 件套 | `U` 回旋斩直接伤害额外 **`+8`** |

- **融合 `+5 / +10` 里程碑（可选）**：
  - **`+5`**：该件武器特效数值（回响/余震/斩杀加成）或防具单件套装效果贡献提升 **`20%`**；
  - **`+10`**：穿戴 `+10` 武器时，该武器关联招式冷却额外 **`-10%`**。
  - **重要同步要求**：若启用融合 `+5 / +10` 数值变化，必须同步更新 [离线试剑台](../tools/fudi-duel/index.html) 的配装试算公式及其 Node 核对脚本，保持与引擎一致。
- **改动点**：[equipment_effects.gd](../card-demo/scripts/scenes/equipment_effects.gd)、[equipment_catalog.gd](../card-demo/scripts/scenes/equipment_catalog.gd)、[fudi.gd](../card-demo/scripts/scenes/fudi.gd)（`_release_spell()` 联动三向箭/引雷余震），以及（若启用里程碑）[equipment_fusion.gd](../card-demo/scripts/scenes/equipment_fusion.gd) 和 [离线试剑台](../tools/fudi-duel/index.html)。

### 2.2 十位 NPC 委托补实质回报 + 长祷者行踪提示

- **现状与入口**：[fudi_npcs.gd](../card-demo/scripts/scenes/fudi_npcs.gd) 的 `talk()` 在状态由 `ready → complete` 时仅改任务状态与播对话，无物资或功能奖励；巡游商人长祷者在十图间随机走动，玩家攒够灵晶后难以定位。
- **回报设计**（在 `talk()` 首次由 `ready → complete` 时发放一次，依赖 `tasks[id]` 存档天然幂等防重领，并调用 `game.rewards.announce("完成委托", ...)`）：
  - **一次性物资回报**（10 位均发放 `灵晶 ×2` + 符合职责的特色材料）：
    - `lu-yan` 路盐：`灵晶 ×2`、`木料 ×3`、`松脂 ×2`
    - `jin-suanpan` 金算盘：`灵晶 ×3`、`细铜丝 ×2`
    - `shen-heng` 沈衡：`灵晶 ×2`、`止血草 ×3`、`旧铁片 ×2`
    - `luo-zhu` 洛铸：`灵晶 ×2`、`玄铁 ×3`
    - `ye-ting` 叶汀：`灵晶 ×2`、`甘露莓 ×3`、`青露叶 ×3`
    - `qiao-huang` 乔簧：`灵晶 ×2`、`细铜丝 ×3`、`磨石砂 ×2`
    - `cen-chi` 岑尺：`灵晶 ×2`、`凝灵石 ×2`
    - `xie-tingzhou` 谢停舟：`灵晶 ×2`、`安息花 ×3`、`灯芯草 ×2`
    - `wen-zhou` 闻昼：`灵晶 ×2`、`记忆晶砂 ×3`
    - `changdaozhe` 长祷者：`灵晶 ×2`、`凝灵石 ×1`、`记忆晶砂 ×2`
  - **轻量常驻特性**（3 位核心 NPC）：
    - **洛铸**：完成后，所有金属融合消耗各减 **`1` 份**（最低 **`1`**）；
    - **叶汀**：完成后，制作回血/回蓝/秘药采用确定性计数规则——每制满 **`2` 份**额外多得 **`+1` 份**（计数存入 `fudi_save.gd` 可选字段 `craft_bonus_counter`，避免随机波动难测）；
    - **长祷者**：**接取或完成**委托后，在 [world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd) 地图详情页显示「巡游传闻：长祷者近来现身于〈区域名〉」，并在舆图上以蓝色小菱形标出其当前区域（未接取前保持神秘，不破坏原有探索遮挡规则）。
- **改动点**：[fudi_npcs.gd](../card-demo/scripts/scenes/fudi_npcs.gd)、[equipment_fusion.gd](../card-demo/scripts/scenes/equipment_fusion.gd)、[fudi_supplies.gd](../card-demo/scripts/scenes/fudi_supplies.gd)、[world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)。
- **风险与测试**：在 [fudi_npcs_smoke.gd](../card-demo/scripts/tests/fudi_npcs_smoke.gd) 核对十位回报唯一发放、重复交谈不重领、洛铸减耗最低为 1、叶汀每 2 次多赠 1 份、长祷者接取前后舆图显隐一致；同步复核 [npc_exchange_smoke.gd](../card-demo/scripts/tests/npc_exchange_smoke.gd) 与 [equipment_fusion_smoke.gd](../card-demo/scripts/tests/equipment_fusion_smoke.gd)。

### 2.3 青岚灶街开荒首把武器保底

- **现状与入口**：[fudi_chests.gd](../card-demo/scripts/scenes/fudi_chests.gd) 与 [npc_shop_catalog.gd](../card-demo/scripts/scenes/npc_shop_catalog.gd)。如 [2026-12-26 试玩记录](fudi-playtest-2026-12-26.md) 所示，青岚灶街首领掉落池武器仅占 1/6，开荒击败首领仍大概率无武器可用。
- **方案（推荐主方案 + 备选）**：
  - **主方案（推荐）**：青岚灶街（`grove`）开局生成的第 1 个普通宝箱（数组索引 `0`）在开启时，若玩家装备栏与行囊**尚未持有任何武器**（无 `w*` 物品），**保底掉出 `w05-bone-halberd`（骨枝长戟）**；若已持有武器，则维持原随机池抽取。
  - **备选**：在早期商人（如路盐或洛铸）货架增加 1 把 `3` 灵晶普通武器。
- **风险与测试**：保底条件严格限定为 `region == "grove" and chest_index == 0 and not has_any_weapon()`，确保不破坏其他 9 域及已有武器夹具下 [chests_smoke.gd](../card-demo/scripts/tests/chests_smoke.gd) 的随机分布断言，并新增“零武器开首箱必出骨枝长戟、已有武器走原随机池”两条专项断言。

---

## Phase 3：探索节奏、首领转阶段与二周目险境试炼

### 3.1 `M` 键快传分级解锁 + 传送门跨区增益

- **规则设计**：
  - **内环 5 域**默认解锁 `M` 键快传；**外环 5 域**需亲身通过辐射传送门抵达至少一次（直接复用 `fog.memory.has(id)`，**零存档结构变更**），否则在 `M` 面板中禁用 `travel_button` 并提示「请先经辐射传送门探索一次后解锁快传」。
  - `F8` GM 面板传送不受此限制，便于调试与复现问题。
  - 经由真实街道传送门（`via_gate == true`）跨区时，给予 **`12` 秒「轻身」状态**：移速 **`+15%`**、法力自然回复 **`+4/s`**（暂停冻结，不叠加、重复过门刷新时间）。
- **改动点**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd)（`enter_region()` 过门增益与提供 `can_fast_travel(id)`）、[world_atlas.gd](../card-demo/scripts/scenes/world_atlas.gd)（`select_region()` 禁用未解锁外环按钮并展示提示）。
- **风险与测试**：
  - [exploration_smoke.gd](../card-demo/scripts/tests/exploration_smoke.gd)、[boss_smoke.gd](../card-demo/scripts/tests/boss_smoke.gd)、[building_smoke.gd](../card-demo/scripts/tests/building_smoke.gd) 等现有回归部分用例会通过 `M` 直传外环；实施时需在测试夹具中显式前置已解锁列表（或提供仅测试使用的内存开关），避免大规模改写与本需求无关的断言。
  - 补充专项断言：未踏足外环时 `M` 按钮禁用、通过真实传送门抵达后解锁、读档保持解锁、`via_gate` 正确触发 12 秒轻身效果。

### 3.2 六位首领半血（`<= 50%`）转阶段

- **现状与入口**：[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)（`tick()`、`record_hit()`、`reset_region_alive()`）与 [boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)。当前六位首领从满血到残血均为 `1→2→3→4→5` 固定节奏。
- **规则设计**：
  - 仅作用于**六位地图常驻首领**（守箱弱化首领不转阶段，控制宝箱战难度）；
  - 当首领血量首次降至 **`<= max_hp * 0.5`** 且未转阶段（`not boss.get("enraged", false)`）时：
    - 置 `boss["enraged"] = true`；
    - 播放一次震屏、专属徽纹光环脉冲与横幅提示（在 `boss_catalog.gd` 为每只首领配置短称号，如「残旗剑士 · 血旗沸腾」）；
    - 后续**技能冷却 `×0.85`**、**移速 `×1.12`**，并立即将下一次冷却缩短至 `min(cooldown, 0.8)`（仍走完整预警时长，禁止瞬发偷袭）。
  - 玩家重伤点击「重整再战」调用 `reset_region_alive()` 时，同步将 `enraged` 清零。
- **改动点**：[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[boss_catalog.gd](../card-demo/scripts/scenes/boss_catalog.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)（可选布尔字段 `enraged`，缺省旧档若 `hp <= max_hp * 0.5` 自动推导为 `true` 且不重复播横幅）。

### 3.3 胜利成绩单 + 可选「险境试炼」模式（复用既有陷阱系统）

- **胜利成绩单**：
  - 在 `_end_round(true)` 的胜利面板展示本轮摘要：有效探索用时、重伤次数、主线进度（`X / 30`）、十域地方玩法/室内完成数、陶罐打碎数、装备收集数。
- **可选「险境试炼」模式**（复用已完整实现但默认关闭的 [fudi_traps.gd](../card-demo/scripts/scenes/fudi_traps.gd) / [trap_catalog.gd](../card-demo/scripts/scenes/trap_catalog.gd)）：
  - 在 `restart_confirm`「重新开始一轮」确认框中提供勾选项 **`开启险境试炼（天气陷阱启用 · 首领血量 ×1.25 · 异变箱与灵晶收益提升）`**；
  - 开启时：
    - 该轮启用十域天气增强陷阱（通过本局 `hard_mode` 覆写全局停用开关，默认普通局仍关闭陷阱）；
    - 六位地图首领开局 `max_hp` 与 `hp` 乘以 **`1.25`**（向上取整）；
    - 回报：异变宝箱生成概率 **`35% → 60%`**，首领击败与开启宝箱额外 **`+1` 灵晶**。
- **改动点**：[fudi.gd](../card-demo/scripts/scenes/fudi.gd)（成绩单与重开勾选项）、[fudi_traps.gd](../card-demo/scripts/scenes/fudi_traps.gd)（读取 `game.hard_mode`）、[fudi_chests.gd](../card-demo/scripts/scenes/fudi_chests.gd)、[fudi_bosses.gd](../card-demo/scripts/scenes/fudi_bosses.gd)、[fudi_save.gd](../card-demo/scripts/scenes/fudi_save.gd)（可选字段 `stats` 与 `hard_mode`，缺省旧档视为 `hard_mode = false`）。

---

## 统一回归验收与文档维护清单

每完成一个 Phase，均须在独立工程副本与隔离 UUID 用户目录下执行对应测试（均不触碰正式存档）：

1. **自动化回归（PowerShell）**：
   - Phase 1：`tests/fudi-refinements.tests.ps1 -Render`、`tests/exploration.tests.ps1 -Render`、`tests/boss.tests.ps1 -Render`
   - Phase 2：`tests/equipment.tests.ps1 -Render`、`tests/fudi-npcs.tests.ps1 -Render`、`tests/npc-exchange.tests.ps1 -Render`、`tests/chests.tests.ps1 -Render`、`tests/fudi-progress.tests.ps1 -Render`
   - Phase 3：`tests/boss.tests.ps1 -Render`、`tests/chests.tests.ps1 -Render`、`tests/traps.tests.ps1 -Render`、`tests/fudi-progress.tests.ps1 -Render`、`tests/exploration.tests.ps1 -Render`
2. **文档与工具检查**：
   - 运行 `tools/check_docs.py`，保持 `0 errors`；
   - 若启用融合 `+5 / +10` 里程碑，同步运行 [离线试剑台](../tools/fudi-duel/index.html) 对应的 Node 公式校验脚本；
   - 按事实回写受影响的说明文档（[fudi-refinements.md](fudi-refinements.md)、[fudi-equipment.md](fudi-equipment.md)、[fudi-npcs.md](fudi-npcs.md)、[fudi-maps.md](fudi-maps.md)、[fudi-bosses.md](fudi-bosses.md)、[fudi-chests.md](fudi-chests.md)）与 [共享项目状态](../PROJECT_STATUS.md)。
3. **玩家视角走查**：
   - 每阶段收尾使用 [项目游玩工具](../tools/play_mcp/README.md) 做一次普通键鼠短流程走查，重点验证完美闪避反击手感、`1/2` 补给按键、`K/I` 吸附命中、开荒首箱与过门增益。

---

## 4 个方案选择（本轮采用推荐项）

以下为原计划的选项与权衡。

1. **融合 `+5 / +10` 里程碑（Phase 2.1）**：是否本期一起做并同步更新 [离线试剑台](../tools/fudi-duel/index.html)？（推荐：**先只做 5 把武器与 `U/I/O` 联动**，融合里程碑单独评估，避免扩大试剑台同步面。）
2. **棱光长刀 `I` 穿云箭联动（Phase 2.1）**：采用**发射两侧 `±0.10 rad` 弱化光箭（50% 伤）**（推荐，实现简洁且直观），还是命中首目标后向后扇形折射 2 颗小灵弹？
3. **青岚灶街首把武器保底（Phase 2.3）**：采用**第 1 个普通箱零武器保底出骨枝长戟**（推荐，零消费门槛），还是在早期商人货架加售 1 把 `3` 灵晶基础武器？
4. **外环 `M` 键快传门槛（Phase 3.1）**：是否同意**内环默认开放、外环须走辐射传送门抵达一次后解锁快传**（推荐），还是保持十域全开放、仅保留过门 12 秒轻身增益？
