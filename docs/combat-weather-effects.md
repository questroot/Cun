# 福地攻击、天气特效与首领招式

福地有八位[地图首领](fudi-bosses.md)，每位常态轮换五招，共 40 招。覆潮渊君的倒悬海心和蚀月狩主的猎印追咬另计。

2026 年 10 月用 pixel-art-studio 绘制的八帧动画涵盖首领技能、小怪攻击、天气、武器与状态光环，制作记录见[素材说明](../pixel-art/combat-weather/README.md)、[原清单](../card-demo/assets/effects/pixel/manifest.json)及[招式描述](../pixel-art/combat-weather/prompts/)。同年 11 月福地将这些特效键切换到 pixelfx。灵伴回合战斗继续读取原状态图集。

[pixelfx 导入清单](../card-demo/assets/effects/fudi-pixelfx/manifest.json)记录效果名和源版本，带 `local/` 的效果由[福地像素特效源码](../pixel-art/combat-weather/scene-pixelfx.mjs)使用 pixelfx 绘制。素材附带上游 [MIT 许可证](../card-demo/assets/effects/fudi-pixelfx/LICENSE) 和[署名说明](../card-demo/assets/effects/fudi-pixelfx/NOTICE.md)。攻击预警与范围提示使用纹理贴合实际区域，街道传送门单独[重建](fudi-maps.md)。

在仓库根目录运行以下命令。首行参数指向[上游源码](https://github.com/patch-gg/pixelfx/tree/5294518ce7c72e48b6100a744596e0acf57f2826)的解压目录。另两行用 Pillow 和 pixel-art-studio 为[覆潮渊君](../pixel-art/fudi-bosses/tide_fx.py)和[蚀月狩主](../pixel-art/fudi-bosses/moon_fx.py)各绘制五招特效、徽纹与地面爆发。

```powershell
node pixel-art/combat-weather/import-pixelfx.mjs ../pixelfx
python -B pixel-art/fudi-bosses/tide_fx.py
python -B pixel-art/fudi-bosses/moon_fx.py
```

## 首领技能与预警

| 首领 | 技能1 | 技能2 | 技能3 | 技能4 | 技能5 |
| --- | --- | --- | --- | --- | --- |
| 残旗剑士 | 断旗斩：近身剑弧 | 破阵穿刺：直线剑气 | 血旗横扫：前方扇形 | 回身剑轮：外圈剑环 | 血旗三插：三处旗桩 |
| 荆冠鹿骑 | 荆棘践踏：近身地刺 | 地脉藤枪：直线藤刺 | 飞种围猎：三处种荚 | 森冠禁环：外圈荆棘 | 荆冠冲撞：前方扇形 |
| 沉潜重装 | 高压爆破：锁定水爆 | 深潜水炮：直线水柱 | 浮雷列阵：三处水雷 | 逆潮冲环：外圈潮浪 | 铁壁激流：前方扇形 |
| 灰翼审判者 | 落羽裁决：锁定羽雨 | 灰翼肃清：前方扇形 | 十字圣枪：交叉枪击 | 天秤终审：三处裁决 | 裁决光环：外圈光环 |
| 霜典记录者 | 霜文封印：锁定霜印 | 冰页穿心：直线冰页 | 禁典十字：交叉符文 | 零度书环：外圈冰柱 | 霜钉标记：三处霜钉 |
| 锈钟守望者 | 震钟回响：近身钟波 | 铜锤撼地：前方扇形 | 锈链贯击：直线锁链 | 暮钟禁域：外圈钟域 | 钟摆十字：交叉摆击 |
| 覆潮渊君 | 逆潮环（半径 55 至 200） | 渊戟贯流（直线） | 三重海眼（三处漩涡） | 劈浪斩（扇形） | 镜潮十字（交叉水柱） |
| 蚀月狩主 | 弦月裂爪（扇形） | 穿影疾扑（直线） | 群影围猎（三处狼影） | 残月长嗥（环形） | 夜猎封途（十字） |

常态按 1 → 2 → 3 → 4 → 5 循环，出招前检查距离和视线。预警 1.05 至 1.9 秒，基础伤害 16 至 25，恢复 3.4 至 4.8 秒。地图首领进入半血阶段后移速提高 12%，冷却缩短 15%。守箱首领只使用对应的常态五招，生命与各招伤害取普通局的 60% 并向上取整。

- **覆潮渊君**半血时取消当前预警，下一招改用「倒悬海心」。原本逆潮环的安全中心变为危险区，1.55 秒后在渊君周围半径 165 内造成 25 点伤害。三重海眼改为沿瞄准方向纵列，镜潮十字转过 45°。
- **蚀月狩主**释放穿影疾扑时沿锁定直线突进，遇墙停下。夜间 19 时至次日 6 时，或进入半血阶段后，常规招式实际扣掉玩家生命才留下猎印。0.76 秒后，若玩家距狩主不超过 380、还在领地内且视线可达，狼影锁定玩家脚下。再过 1.1 秒，半径 83 内受到 12 点伤害。追咬不会再挂猎印，也不跳过下一招。

预警在施放时锁定位置、朝向与全部落点，红色区域就是伤害区域：圆形/三点需走出，直线向侧面或身后移动，扇形绕到身后，十字进入夹角，环形贴近中心或离开外圈。命中与绘制复用同一几何配置，多个落点同次释放最多结算一次，并共享受伤无敌时间、装备减伤/护盾。0.70秒释放动画只负责表现，不重复伤害。M地图详情、B行囊列出五招/伤害/预警/闪避提示，附近首领栏显示正在施放的招式。

**首领范围预警**。红色边界从起手到出招保持固定，内侧光带和徽纹外圈显示蓄力进度。直线与十字有前进箭纹，扇形沿圆弧扫亮，圆形与多点有反向旋转的方印，环形的内外刻度之间有菱纹。十字交点和同一招的重叠落点只绘制一次，环形中心保持透明。守箱首领的招式提示移到血条上方。地图首领和守箱首领各有独立的地面图层。

命中时整片落点亮起，沿方向错开喷发剑焰、荆棘、浪柱、圣枪、霜晶、熔岩、海潮或狼影。各招动画与八帧地面爆发叠加。余波、裂纹和边界外的短暂光晕都不造成追加伤害。地面动画读取战斗计时，打开菜单时一起暂停。

[范围材质](../card-demo/scripts/scenes/fudi_boss_area.gdshader)由[技能脚本](../card-demo/scripts/scenes/boss_skills.gd)传入锁定的方向、半径、长度及各落点。运行 `python -B pixel-art/combat-weather/boss-sigils.py` 和 `python -B pixel-art/combat-weather/boss-eruptions.py` 可重建 H01 至 H06 的[徽纹与地面爆发](../card-demo/assets/effects/boss-areas)。H07、H08 使用上方各自的绘制脚本。

## 石灵与地区野怪

蓄力石灵挥出三道爪痕，叠加水花、叶刃、雾咒、旋风、火焰、雷击或冰刺。投石在出手点闪光，撞到玩家或墙时在实际接触点崩出碎片。冲锋带尘尾，停下时扬起砂土。守箱小怪接触攻击使用紫白爪痕和雾咒。飞石与近战的元素取出手时的天气。七种天气粒子随每 75 秒的气候轮换。

荆棘花妖在脚下升起藤刺，灯翅妖蛾发射三路金色飞弹，铜钳岩蟹在前方交叉挥钳，潮铃水母扩散电环，霜牙狼落地爆出冰霜，炭火蜥沿火线分段喷焰。黄色预警标出攻击范围，详见[起手时间、应对方法和伤害飘字](fudi-refinements.md#守卫招式与首领反馈)。

## 背焰、乌云与分叉落雷

锈钟守望者身后有持续燃烧的[背焰](../card-demo/scripts/scenes/fudi_fire.gd)。炎阳天气下，熔火石灵和地区野怪也有背焰。蓄力时火舌升高，前景有少量火星。主角穿烽炉四件套时，附带灼烧的招式出手即起火。持灰烬回响时，J 或 U 命中并触发余烬回响也会起火。火光照亮附近地面。重建方法、工坊版本和授权见[背焰制作说明](../pixel-art/fudi-fire/README.md)。

润雨与雷雨在画面上沿叠加两层移动的像素乌云。雷雨每 8 秒照亮云边并落下一道分叉电光，只影响画面。引雷诀按锁定落点出招，鸣雷石灵的近战、投石与冲锋使用各自的电光，仍按原攻击范围和时刻判伤。另见[水面与湿路](fudi-maps.md#岸线水面与雨后石板)和[首领血条与溅血](fudi-refinements.md#首领血条陶罐与奖励)。

在项目根目录运行 `python pixel-art/fudi-terrain/clouds.py` 和 `node pixel-art/combat-weather/lightning.mjs ../pixelfx` 可重建云层与 72 帧电光。

## 主角攻击与命中

空格沿 WASD 方向闪身，松开方向键时沿面朝方向。闪身持续 0.18 秒，前 0.14 秒可避开来袭，最多移动 156 世界单位，受地形限制，冷却 0.90 秒。闪身收势或 J 冷却的最后 0.14 秒可提前按一次 J。三段命中的停顿和冲击逐段加重，末段交叉震击，空挥不顿帧。伤害沿用原数值。

[福地动作脚本](../pixel-art/fudi-hero/bake_traveler.py)生成空手与五把武器的闪身图，每种八向、每向四帧。运行 `python -B pixel-art/fudi-hero/bake_traveler.py` 可重建行走、攻击和闪身。[角色投影](../card-demo/scripts/scenes/fudi_hero_shadow.gd)按当天光照压扁当前动作帧，进入建筑或树荫时淡出，树后保留轮廓与脚底接触影。

[主角动作](../card-demo/scripts/scenes/fudi_hero.gd)为七招绘制九组攻击动作，每组八方向，每个方向六帧。J 连按依次横斩、逆挑、交叉斩，间隔达到 0.90 秒或切图时重置。J、L、U 随装备切换[手持外观](fudi-equipment.md#手持外观)，K、O、P 各有施法手势，I 保留弓箭。

K 侧身伸手打出带螺旋彗尾的灵弹，装备棱光长刀时改为三发。L 俯身砸地，脚下向外扩散波纹与晶刺。坠岩重锤的 L 使用金色地裂，0.45 秒后随余震再扩散一波。可在[武学页](fudi-refinements.md#学习武学)学习 U 回旋斩、I 穿云箭、O 引雷诀和 P 万影化龙。飞弹和攻击短暂照亮附近地面。

U 回旋斩的[旋风](../card-demo/scripts/scenes/fudi_player_vfx.gd)分身前、身后两层，各 16 帧，与原有斩弧一起播放。出手时判伤一次，默认半径 144，持骨枝长戟时为 180。移步后余风留在原地。武学页同步展示当前武器和旋风。运行 `node pixel-art/combat-weather/whirl.mjs ../pixelfx` 可[重建图集](../pixel-art/combat-weather/whirl.mjs)。

P 万影化龙起手时，24 道暗影分前后两层，绕主角盘旋 0.84 秒，汇成黑色核心。主角出指时锁定落点，墨龙扑出 0.32 秒，合颌时判伤一次并震开地面波纹。运行 `node pixel-art/combat-weather/ink-vortex.mjs ../pixelfx` 重建[聚影图集](../pixel-art/combat-weather/ink-vortex.mjs)，运行 `python -B pixel-art/combat-weather/ink_dragon.py` 重建[龙首与咬合动画](../pixel-art/combat-weather/ink_dragon.py)。

命中时短暂停住动作和特效，镜头按受力方向回弹，敌人闪亮并播放受击动作。普通目标受 J、K、L 攻击分别停顿约 42、24、60 毫秒。空挥不触发，群体命中共用一次震动。角色碰撞坐标、基础招式的伤害和战斗计时保持原有规则。

守卫、首领和守箱怪物被近战击中时迸出定向火花，被震荡击中时在脚边扬起碎尘。致死时叠加烟尘和倒伏残影。余烬回响、破墟斩、骨枝缚根在原有结算时刻分别播放火爆、重击星芒和根须。玩家实际扣血时，上身显示冲击火花并短暂染红，护盾完全吸收时显示护盾反馈。攻击与受击动画随游戏暂停，跨图清除。普通守卫的四帧出招持续 0.32 秒，冲锋和狼扑随位移动作推进。首领出招持续 0.49 秒。

通用状态光环为治疗、护盾、增益、灼烧、中毒、冰冻、麻痹七种，按 `status-<状态>` 取图集，与天气同为每帧120毫秒循环播放，由 `PixelVFX.draw(..., loop=true)` 绘制。回合战斗的眩晕、护盾、增伤、减攻由 `PixelVFX.status_for()` 映射到对应光环。

福地里镜潮护盾和追归回血使用各自的光环。烽炉灼烧、骨枝缚根期间，火焰和冰霜随目标移动，灼烧每跳扣血额外闪出火光，包含最后一跳。火、冰、雷属性守卫与霜典记录者造成实际伤害时，对应动画在玩家身上播放约1秒。飞石沿用出手时的属性，护盾完全吸收或受伤保护挡下时跳过动画。随机陷阱仅在[险境试炼](fudi-progress.md#险境试炼与成绩单)开启，孢子、地裂、电涌和薄冰会随减速时长显示对应效果。异常动画随战斗暂停，切图清除，伤害与控制仍由原规则结算。

模态与结算暂停动画计时。旅行清空预警及战斗残留，小怪回图不播放旧攻击，死亡取消该首领剩余特效。重开重置五招轮换与所有短期状态，灵伴存档保持独立。运行代码见[首领](../card-demo/scripts/scenes/fudi_bosses.gd)、[守箱敌人](../card-demo/scripts/scenes/fudi_chests.gd)、[天气](../card-demo/scripts/scenes/fudi_weather.gd)、[像素绘制](../card-demo/scripts/scenes/pixel_vfx.gd)。

## 验证命令

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests/pixel-vfx.tests.ps1 -Render
powershell -NoProfile -ExecutionPolicy Bypass -File tests/boss.tests.ps1 -Render
powershell -NoProfile -ExecutionPolicy Bypass -File tests/weather.tests.ps1 -Render
powershell -NoProfile -ExecutionPolicy Bypass -File tests/chests.tests.ps1 -Render
powershell -NoProfile -ExecutionPolicy Bypass -File tests/exploration.tests.ps1 -Render
```

所有检查使用独立工程与存档。[特效专项](../card-demo/scripts/tests/pixel_vfx_smoke.gd)检查 40 招常态和 40 招弱化守箱的锁定、命中及轮换。加 `-Render` 时在透明视口采样常态预警和渊君终态的三种变化，对照伤害区域，另测两位首领同时施放和独立消退。[进度测试](fudi-progress.md#实现与验证)另有[两位新首领的阶段变化和追咬](../card-demo/scripts/tests/fudi_tide_smoke.gd)与[六种地区野怪和飘字](../card-demo/scripts/tests/fudi_beasts_smoke.gd)专项。

其他检查覆盖五把武器、七种状态光环、七属性攻击、天气暂停、旅行与死亡清理、实际 JKL 输入、沿道路闪避、天气生态、E 开箱、掉落及重开。专项使用指定站位与冷却，连续通关手感与平衡待试玩。最新检查结果与证据路径见[共享状态](../PROJECT_STATUS.md)。
