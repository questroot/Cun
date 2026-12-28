extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var ally = game.companion
	var storage = game.persistence
	var badge: Label = game.hud.companion_badge
	check(not badge.visible, "无伙伴时隐藏同行状态")
	var fresh: Dictionary = storage.capture()
	for id: Variant in ["cat", "ye-ting", "luo-zhu", "cen-chi", "bad", 1]:
		var bad := fresh.duplicate(true)
		bad.companion = id
		check(not storage.valid(bad), "拒绝未解锁或非法伙伴 " + str(id))
	await tap(KEY_E)
	check(game.dialogue.visible and ally.buttons.cat.disabled, "休息点展示未解锁伙伴")
	game.field_events.state.beacon = 16
	for id: String in ["ye-ting", "luo-zhu", "cen-chi"]: game.npcs.tasks[id] = "complete"
	ally.refresh()
	await click(ally.buttons.cat)
	check(ally.active == "cat" and storage.valid(storage.capture()), "橘猫由归航转镜解锁")
	check(ally.description.is_visible_in_tree() and "96" in ally.description.text, "休息点显示当前同行效果")
	await capture("companion")
	await tap(KEY_ESCAPE)
	check(badge.visible and badge.text == "橘猫 · 寻宝拾取" and badge.position == Vector2(16, 110) and badge.z_index == 5, "橘猫同行胶囊位于卷轴下方")
	game.gate_boost_left = 5.0
	game._refresh_ui()
	check(game.supplies.status.visible and not badge.get_global_rect().intersects(game.supplies.status.get_global_rect()), "同行状态与轻身图标不重叠")
	game.gate_boost_left = 0.0
	game.evade_hint_left = 1.0
	game._tick_hints(0.01)
	check(game.tip.visible and absf(game.tip.get_global_rect().get_center().y - 586) <= 0.5 and not game.tip.get_global_rect().intersects(game.skills.get_global_rect()), "看破提示上移至586，技能栏无重叠")
	game.evade_hint_left = 0.0
	game.tip.hide()
	var foot: Vector2 = game.player_foot
	var wood: int = game.inventory.wood
	game.states.grove.pickups.append({"item": "wood", "position": foot + Vector2(90, 0)})
	game._collect_nearby()
	check(game.inventory.wood == wood + 1, "橘猫拾取 90 像素外物资")
	game.pots.targets.append({"position": foot + Vector2(100, 0), "pot_bit": 1, "hp": 1})
	ally.tick(0.1)
	check(ally.last_find != Vector2.INF and ally.cat.foot != foot, "橘猫奔向视野内陶罐")
	check(ally.cat_lift() > 0 and "宝" in ally.bubble_text and ally.bubble_left == 2.2 and ally.bubble_cd == 6.0, "橘猫发现宝物轻跃并弹出短句")
	ally.say("重复")
	check("宝" in ally.bubble_text, "冷却期间不重复出声")
	game.pots.targets.pop_back()
	ally.tick(2.2)
	check(ally.bubble_left == 0 and is_equal_approx(ally.bubble_cd, 3.8), "2.2 秒收起气泡，冷却独立计时")
	ally.tick(3.79)
	ally.say("重复")
	check(ally.bubble_left == 0, "六秒前仍不重复触发")
	ally.tick(0.02)
	ally.say("再走走")
	check(ally.bubble_text == "再走走" and ally.bubble_left == 2.2, "冷却满六秒可再次出声")
	var visible := []
	ally.describe(visible)
	check(visible.size() == 1, "仅报告可见同行")
	ally.cat.foot = Vector2(-999, -999)
	visible.clear()
	ally.describe(visible)
	check(visible.is_empty(), "屏外伙伴不暴露")
	await tap(KEY_E)
	await click(ally.buttons["ye-ting"])
	await tap(KEY_ESCAPE)
	check(ally.bubble_left == 0 and ally.bubble_cd == 0 and badge.text == "叶汀 · 药花 25s", "换人重置短句与同行提示")
	game.enter_region("kilnwood")
	foot = game.player_foot
	var guard: Dictionary = game.states.kilnwood.enemies[0]
	guard.position = foot + Vector2(90, 0)
	game.menu.show()
	ally.tick(25)
	check(ally.flower == Vector2.INF, "暂停不出药花")
	game.menu.hide()
	ally.cat.foot = foot - Vector2(62, 0)
	ally.tick(25)
	check(ally.flower != Vector2.INF and ally.active == "ye-ting", "战斗 25 秒出药花，替换上一名伙伴")
	check(ally.SKILLS.get_size() == Vector2(256, 64), "药花与飞锤各八帧像素动画")
	check(ally.flower_flight == 0.38 and "清露花" in ally.bubble_text and ally.flower_origin == ally.cat.foot - Vector2(0, 66), "叶汀从手中抛花，落点即时可拾")
	check(ally.flower_point(0.5).y < ally.flower_origin.y and ally.flower_point(1) == ally.flower - Vector2(0, 12), "药花沿弧线飞往拾取点")
	game.menu.show()
	ally.tick(1.0)
	game.menu.hide()
	check(ally.flower_flight == 0.38 and ally.bubble_left == 2.2 and ally.bubble_cd == 6.0, "暂停冻结抛物线、气泡与防刷屏计时")
	ally.tick(0.19)
	game._refresh_ui()
	check(is_equal_approx(ally.flower_flight, 0.19) and badge.text == "叶汀 · 药花就绪", "药花飞行不阻塞就绪状态")
	game.world_canvas.queue_redraw()
	await capture("companion_flower")
	game.health = 70
	game.show_player_ailment("status-burn", 4)
	game.player_foot = ally.flower
	ally.tick(0.1)
	check(game.health == 88 and not game.player_ailments.has("status-burn") and ally.flower == Vector2.INF, "拾花恢复生命并解除灼烧")
	game._refresh_ui()
	check(ally.flower_flight == 0 and "火退" in ally.bubble_text and badge.text == "叶汀 · 药花 25s", "飞行中即时拾花，解除灼烧更新短句并显示冷却")
	game.enter_region("grove")
	foot = game.player_foot
	await tap(KEY_E)
	await click(ally.buttons["luo-zhu"])
	await tap(KEY_ESCAPE)
	game.boss_room.enter("H02")
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	var hp: int = boss.hp
	var poise: int = boss.poise
	ally.hammer(boss)
	check(boss.hp == hp - 24 and boss.poise == poise - 20, "飞锤命中且额外削韧")
	ally.hammer_end = game.player_foot + Vector2(180, -45)
	ally.tick(0.0625)
	check(ally.hammer_angle() > 0 and "锤" in ally.bubble_text and badge.text == "洛铸 · 破防追击", "洛铸掷锤前倾与追击提示")
	ally.tick(0.0625)
	game.world_canvas.queue_redraw()
	await capture("companion_hammer")
	ally.tick(0.0625)
	check(ally.hammer_angle() < 0, "掷锤后身体回弹")
	ally.tick(0.0625)
	check(ally.hammer_left == 0 and boss.hp == hp - 24, "飞锤轨迹结束不重复结算")
	game.boss_room.leave()
	await tap(KEY_E)
	await click(ally.buttons["cen-chi"])
	check(game.fog.radius == 24, "岑尺扩大野外视野")
	await tap(KEY_ESCAPE)
	var chest: Dictionary = game.get_node("Chests").regions.grove[0]
	var original: Vector2 = chest.position
	chest.position = foot + Vector2(50, 0)
	ally.tick(1.0)
	check(ally.survey_pulse == 0.9 and "宝箱" in ally.bubble_text and badge.text == "岑尺 · 视野+25% 标宝", "岑尺发现宝箱触发标记、气泡与探测环")
	ally.tick(0.45)
	chest.position = original
	check(is_equal_approx(ally.survey_pulse, 0.45), "探测脉冲随游玩时间推进")
	game.boss_room.enter("H02")
	boss.enraged = true
	boss.ultimate_in = 0
	boss.cooldown = 0
	game.player_foot = boss.home
	game.get_node("Bosses").tick(0.01)
	check(boss.has("ultimate") and ally.survey_pulse == 0.9 and "红圈" in ally.bubble_text, "半血绝技锁定时岑尺重发探测环并优先预警")
	game.enter_region("post")
	check(ally.survey_pulse == 0.9 and ally.bubble_left == 0 and ally.bubble_cd == 0, "切图重置短句与探测环")
	check(ally.cat.foot == game.player_foot and ally.active == "cen-chi", "切图同行伙伴归位")
	await tap(KEY_E)
	await click(ally.buttons["cen-chi"])
	check(not badge.visible and ally.survey_pulse == 0 and game.supplies.status.position.y == 108, "离队隐藏胶囊、收起脉冲并复原补给位置")
	check(ally.active == "" and game.fog.radius == 19, "伙伴离队恢复视野")
	await click(ally.buttons["ye-ting"])
	await tap(KEY_ESCAPE)
	check(not ally.description.visible, "离开休息点隐藏同行提示")
	game.enter_region("kilnwood")
	game.world_events._new_elite("kilnwood", game.player_foot + Vector2(140, 0), "thunder")
	game._damage(game.world_events.elite, 1)
	game.hurt_timer = 0
	game.health = 1
	ally.flower = game.player_foot
	game._process(1.0)
	check(game.finished and game.health == 0 and game.injuries == 1, "雷纹致命时先判定重伤，药花不会同帧复活")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
