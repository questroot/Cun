extends "res://scripts/tests/fudi_progress_smoke.gd"

const Skills := preload("res://scripts/scenes/boss_skills.gd")
const Feedback := preload("res://scripts/scenes/fudi_enemy_feedback.gd")
var bosses
var boss: Dictionary

func stand(point: Vector2) -> void:
	check(game.boss_room.id == boss.id and game.boss_room.BOUNDS.grow(-22).has_point(point), "战场站位可通行 %s %s" % [boss.id, point])
	game.player_foot = point
	game.model.position = point
	game._update_camera()

func step(delta: float) -> void:
	game._process(delta)
	bosses.tick(delta)

func shot(label: String) -> void:
	bosses.refresh()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await capture(boss.id + "_" + label)

func encounter(id: String) -> void:
	bosses = game.get_node("Bosses")
	boss = bosses.bosses[id]
	var region: String = bosses.Catalog.DEFINITIONS[id].region
	game.states[region].enemies.clear()
	game.enter_region(region)
	game.player_foot = boss.home
	game._update_camera()
	check(game.fog.visible and game.fog.in_sight(boss.home) and Maps.walkable(region, boss.home), id + " 野外入口可见且可达")
	game.boss_room.enter(id)
	stand(boss.home + Vector2(-215, 0))
	check(not game.fog.visible and game.visible_world().has_point(boss.home) and game.visible_world().has_point(boss.home - Vector2(0, 240)), id + " 战场无雾，脚点与头顶均在视野内")
	check(Feedback.boss_sheet(boss) == id and not boss.enraged, id + " 初态")
	await shot("idle")

func start_move(index: int, offset := Vector2(-155, 0), origin: Vector2 = boss.home) -> void:
	# 各场单独起手，保留当前阶段。预警、锁定和判伤均由首领逻辑推进。
	bosses.enter_region()
	game.enemy_feedback.clear()
	game.health = 100
	game.hurt_timer = 0.0
	boss.position = origin
	boss.cooldown = 0.0
	stand(origin + offset)
	bosses.begin_move(boss, index)
	check(boss.skill_index == index and boss.windup == Skills.current(boss).windup, "完整预警 " + Skills.current(boss).name)

func defeat(sheet: String) -> void:
	game._damage(boss, boss.hp)
	game._remove_dead()
	var burst: Dictionary = game.enemy_feedback.bursts.back()
	check(burst.fallen and burst.id == sheet, "倒地保留终态 " + sheet)
	check(boss.windup == 0 and bosses.casts.is_empty() and not boss.has("hunt_left") and not boss.has("shadow_bite"), boss.id + " 死亡清除攻击和猎印")
	var drops: int = game.boss_room.pickups.size()
	var hp: int = game.health
	step(2.0)
	check(game.health == hp and boss.paid and boss.equipment_paid and drops > 0 and game.boss_room.pickups.size() == drops, boss.id + " 死亡后不再伤人或重复掉落")

func check_tide() -> void:
	await encounter("H07")
	start_move(0)
	var edge: Vector2 = boss.home + Vector2.LEFT * 235
	check(not Skills.hits(boss, boss.home) and Skills.hits(boss, edge), "逆潮环内圈安全、外圈危险")
	step(boss.windup - 0.2)
	await shot("ring")
	game._damage(boss, boss.max_hp / 2)
	check(boss.enraged and boss.windup == 0 and boss.skill_index == 0 and Feedback.boss_sheet(boss) == "H07-tide", "半血破壳取消旧环形预警")
	stand(game.move_world(game.player_foot, Vector2.LEFT * 92))
	step(0.4)
	check(game.health == 100 and bosses.casts.is_empty() and boss.phase_left > 0, "超过旧预警时限也无残留命中")
	await shot("phase")
	stand(game.move_world(game.player_foot, Vector2.RIGHT * 62))
	step(boss.phase_left + 0.01)
	check(Skills.current(boss) == Skills.INVERTED_TIDE and boss.windup == Skills.INVERTED_TIDE.windup, "倒悬海心重新给出完整预警")
	check(Skills.hits(boss, boss.position) and not Skills.hits(boss, boss.position + Vector2.LEFT * 235), "真身圆形中心危险、原外圈安全")
	step(boss.windup - 0.25)
	await shot("heart_warning")
	step(boss.windup)
	check(game.health == 75, "倒悬海心命中一次")
	step(0.16)
	await shot("heart_hit")
	game.enter_region("grove")
	game.enter_region("wetland")
	game.boss_room.enter("H07")
	check(boss.hp * 2 == boss.max_hp and boss.enraged and boss.phase_left == 0 and boss.skill_index == 0, "切图保留渊君阶段、伤势和上一招")
	check(game.persistence.save_now(), "保存真身阶段")
	await open_game()
	bosses = game.get_node("Bosses")
	boss = bosses.bosses.H07
	check(game.region == "wetland" and game.boss_room.id == "H07" and boss.hp * 2 == boss.max_hp and boss.phase_left == 0 and boss.skill_index == 0 and Feedback.boss_sheet(boss) == "H07-tide", "读档保留战场、真身与上一招，不重播转阶段")
	start_move(2)
	var target: Vector2 = game.player_foot
	check(boss.zones == [target, target + Vector2.LEFT * 169, target + Vector2.RIGHT * 169], "真身海眼沿出招方向纵列排开")
	check(Skills.hits(boss, target + Vector2.LEFT * 169) and not Skills.hits(boss, target + Vector2.UP * 169), "海眼判伤跟随纵列")
	start_move(4)
	check(boss.direction.is_equal_approx(Vector2.LEFT.rotated(PI/4)), "镜潮十字转过 45 度")
	check(Skills.hits(boss, target + Vector2(90, 90)) and not Skills.hits(boss, target + Vector2(110, 0)), "旋转后斜线命中、正侧安全")
	step(1.2)
	await shot("mirror")
	defeat("H07-tide")

func mark() -> void:
	start_move(0)
	step(boss.windup)
	check(game.health == 81 and boss.has("hunt_left") and not boss.has("shadow_bite"), "裂爪实伤留下猎印，追咬未锁定")

func check_wolf() -> void:
	await encounter("H08")
	var weather = game.get_node("Weather")
	check(Feedback.MOONS.get_size() == Vector2(505,202), "金月、赤月各五档")
	for sheet: String in ["H08", "H08-eclipse"]:
		var poses: Array = Feedback.boss_layers(sheet).poses
		var anchored := true
		for pose: Array in poses:
			anchored = anchored and pose[1][0] == "moon_face" and pose[1][5] == 41 and pose[1][6] == 41 and pose[2][0] == "orbit"
		check(anchored, "月面在底盘上方、弧刃与星位下方 " + sheet)
	start_move(0)
	var duration: float = boss.windup
	for i in 5:
		step(duration * (0.1 if i == 0 else 0.2))
		var power: float = 1.0 - boss.windup / duration
		check(Feedback.moon_phase(boss, power) == i, "裂爪蓄力依次盈月 " + str(i))
		await shot("moon_" + str(i))
	step(boss.windup)
	check(weather.hour() == 7 and game.health == 81 and not boss.has("hunt_left"), "白天初态裂爪命中无印")
	var corner: Vector2 = game.boss_room.BOUNDS.grow(-22).position
	start_move(1, Vector2(-75, -75), corner + Vector2(120, 120))
	step(boss.windup)
	check(boss.position.is_equal_approx(corner), "疾扑斜向撞墙时停在战场边界")
	weather.tick(175)
	check(weather.hour() == 21, "入夜")
	game.supplies.buffs.moss_powder = {"left": 20.0, "points": 19}
	start_move(0)
	step(boss.windup)
	check(game.health == 100 and not boss.has("hunt_left"), "夜间盾全吸收无猎印")
	mark()
	var previous: Vector2 = game.player_foot
	stand(game.move_world(previous, Vector2.LEFT * 140))
	step(0.63)
	check(Feedback.moon_phase(boss, 0.0) == 3, "夜猎盯梢维持盈凸月")
	await shot("mark")
	step(boss.hunt_left - 0.01)
	check(boss.windup == 0 and not boss.has("shadow_bite"), "猎印倒计时内跟随玩家")
	step(0.02)
	var locked: Vector2 = boss.target
	check(locked == game.player_foot and locked != previous and Skills.current(boss) == Skills.SHADOW_BITE and boss.windup == 1.1, "猎印结束才锁定新脚点并给足追咬预警")
	step(0.8)
	check(Feedback.moon_phase(boss, 0.0) == 4, "锁定追咬为满月")
	await shot("shadow_warning")
	stand(game.move_world(locked, Vector2.RIGHT * 140))
	step(boss.windup)
	check(boss.target == locked and game.health == 81 and boss.skill_index == 0, "移出追咬无伤且不改变上一招")
	mark()
	game.enter_region("wetland")
	game.enter_region("kilnwood")
	game.boss_room.enter("H08")
	check(not boss.has("hunt_left") and not boss.has("shadow_bite") and boss.windup == 0, "切图清除猎印")
	weather.tick(125)
	stand(boss.home + Vector2(-290, 0))
	game._damage(boss, boss.max_hp / 2)
	step(0.35)
	check(weather.hour() == 7 and boss.enraged and Feedback.boss_sheet(boss) == "H08-eclipse", "白天半血转蚀月")
	await shot("phase")
	check(Feedback.moon_phase(boss, 0.0) == 2, "半血赤月不低于半月")
	step(1.5)
	start_move(2, Vector2(-220, 0))
	stand(game.move_world(game.player_foot, Vector2.DOWN * 50))
	step(1.2)
	await shot("pack_warning")
	step(boss.windup)
	check(game.health == 79 and boss.has("hunt_left"), "半血后白天狼群命中也有猎印")
	step(0.22)
	await shot("pack_hit")
	step(boss.hunt_left + 0.01)
	step(boss.windup)
	check(game.health == 67 and not boss.has("hunt_left") and not boss.has("shadow_bite") and boss.skill_index == 2, "追咬扣 12，不递归挂印，不改变上一招")
	step(0.2)
	await shot("shadow_hit")
	mark()
	check(game.persistence.save_now(), "猎印生效时保存")
	defeat("H08-eclipse")
	await open_game()
	bosses = game.get_node("Bosses")
	boss = bosses.bosses.H08
	check(game.boss_room.id == "H08" and boss.hp * 2 == boss.max_hp and boss.enraged and not boss.has("hunt_left") and boss.windup == 0, "读档保留战场与蚀月，不恢复临时猎印")
	check(bosses.bosses.H07.hp == 0 and bosses.bosses.H07.paid and bosses.bosses.H07.equipment_paid, "湿地已结算的首领不复活")
	mark()
	step(boss.hunt_left + 0.01)
	check(boss.has("shadow_bite"), "击杀前狼影已锁定")
	step(boss.windup)
	game._damage(boss, boss.max_hp / 4)
	step(0.2)
	check(not boss.has("shadow_bite") and Feedback.moon_phase(boss, 0.0) == 4, "四分之一血量常驻赤色满月")
	await shot("blood_moon")
	mark()
	step(boss.hunt_left + 0.01)
	defeat("H08-eclipse")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	await check_tide()
	await check_wolf()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
