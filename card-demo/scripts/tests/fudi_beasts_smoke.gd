extends "res://scripts/tests/fudi_progress_smoke.gd"

const Guards := preload("res://scripts/scenes/fudi_guards.gd")
const Feedback := preload("res://scripts/scenes/fudi_enemy_feedback.gd")
const ORIGIN := Vector2(2300, 900) # 灶街东侧空地
# 初始锁定点在正前方 120，第二次试验移入各自的安全区。
const EVASION := {
	"thorn": Vector2(120, 100), "moth": Vector2(120, 110),
	"crab": Vector2(-50, 0), "jelly": Vector2(45, 0),
	"wolf": Vector2(120, 100), "drake": Vector2(120, 60),
}

func check_roster() -> void:
	var found := {}
	for id: String in Maps.IDS:
		var roles := []
		for enemy: Dictionary in game.states[id].enemies:
			roles.append(enemy.behavior)
			if enemy.behavior in Guards.BEASTS:
				found[enemy.behavior] = enemy.name
		check(roles == Guards.STONES + Guards.LOCAL[id], "原三种守卫与当地物种混编 " + id)
	check(found.size() == 6 and found.has_all(EVASION.keys()), "十域出现六种新怪")
	var sheet: Image = game.EnemyFeedback.BEAST_SHEET.get_image()
	check(sheet.get_size() == Vector2i(64 * 34, 52 * 6), "六行图集每行 34 帧")
	var cell := Rect2i(0, 0, 64, 52)
	for row in Guards.BEASTS.size():
		var kind: String = Guards.BEASTS[row]
		var name: String = Guards.NAMES[kind]
		check(found.get(kind) == name and game.EnemyFeedback._guard_row({"behavior": kind}) == row + 4, name + "名称与图集行对应")
		for frame in 34:
			var tile := sheet.get_region(Rect2i(Vector2i(frame, row) * cell.size, cell.size))
			var used := tile.get_used_rect()
			check(used.has_area() and cell.grow(-1).encloses(used), "%s 第 %d 帧非空且不触边" % [name, frame])

func check_saves() -> void:
	var data: Dictionary = game.persistence.capture()
	data.bosses.erase("H07")
	data.bosses.erase("H08")
	for id: String in Maps.IDS:
		var actors: Array = data.regions[id].enemies
		for i in actors.size():
			actors[i].behavior = Guards.STONES[i % 3]
	# 删除队首，把末位幸存者移动到别人的出生点，避免按数组下标或当前位置升级。
	var survivors: Array = data.regions.grove.enemies
	var home: Vector2 = survivors[-1].home
	var moved: Vector2 = survivors.pop_front().position
	survivors[-1].position = moved
	survivors[-1].hp = 30
	var file := FileAccess.open(Save.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 5, "data": Save.encode(data)}, "", false, true))
	file.close()
	await open_game()
	var loaded: Array = game.states.grove.enemies
	var beast: Dictionary = loaded[-1]
	check(loaded.size() == 3 and loaded[0].behavior == "ranged" and loaded[1].behavior == "charger", "v5 不复活已击杀守卫，不改变剩余普通守卫")
	check(beast.behavior == "thorn" and beast.home == home and beast.position == moved and beast.hp == 30, "v5 按出生点升级，保留当前位置和伤势")
	var tide: Dictionary = game.get_node("Bosses").bosses.H07
	check(tide.hp == tide.max_hp and tide.hp > 0 and not tide.paid and tide.position == tide.home, "v5 湿地补齐未击败的满血覆潮渊君")
	var wolf: Dictionary = game.get_node("Bosses").bosses.H08
	check(wolf.hp == 380 and not wolf.paid and wolf.position == wolf.home, "v5 炭林补齐满血蚀月狩主")
	tide.hp -= 27
	var remaining: int = tide.hp
	beast.behavior = "moth"
	check(game.persistence.save_now() and Save.parse_text(FileAccess.get_file_as_string(Save.PATH)).version == Save.VERSION, "升级后保存为当前版本")
	await open_game()
	beast = game.states.grove.enemies[-1]
	check(beast.behavior == "moth" and beast.home == home and beast.position == moved and beast.hp == 30, "按已保存物种读取，不再按出生点替换")
	check(game.get_node("Bosses").bosses.H07.hp == remaining, "重载保留渊君伤势，不重复补满")

func check_attack(kind: String, evade: bool) -> void:
	var enemy := Guards.create(ORIGIN, kind)
	enemy.guard_left = 0.0
	game.states.grove.enemies.assign([enemy])
	game.guards.shots.clear()
	game.guards.shot_impacts.clear()
	game.enemy_feedback.clear()
	game.health = 100
	game.hurt_timer = 0.0
	game.player_foot = ORIGIN + Vector2(120, 0)
	game.player_hit_left = 0.0
	game.model.modulate = Color.WHITE
	game.model.position = game.player_foot
	game._update_camera()
	var name: String = Guards.NAMES[kind]
	enemy.name = name
	game.guards.tick(0.01)
	check(enemy.guard_phase == "windup" and Guards.pose(enemy, 0) == 14 and not game.guards.play_visible().is_empty(), name + "起手预警")
	game.guards.tick(Guards.WINDUP[kind] - 0.01)
	check(game.health == 100 and Guards.pose(enemy, 0) == 17, name + "蓄力末帧未提前伤人")
	if evade:
		game.player_foot = game.move_world(game.player_foot, ORIGIN + EVASION[kind] - game.player_foot)
		check(game.player_foot.is_equal_approx(ORIGIN + EVASION[kind]), name + "安全点可达")
	else:
		game.world_canvas.queue_redraw()
		await capture("beast_" + kind + "_windup")
	game.guards.tick(0.02)
	check(Guards.pose(enemy, 0) == 18, name + "转入出招帧")
	game.guards.tick(Guards.LEAP * 0.5)
	if not evade:
		game.world_canvas.queue_redraw()
		await capture("beast_" + kind + "_attack")
	if kind == "moth":
		check(game.guards.shots.size() == 3 and game.health == 100, "妖蛾三路弹体有飞行时间")
		game.guards.tick(0.6)
	elif kind == "wolf":
		check(game.health == 100 and enemy.position.is_equal_approx(ORIGIN + Vector2(60, 0)), "狼扑在空中无接触伤害")
		game.guards.tick(Guards.LEAP * 0.5)
		check(enemy.position.is_equal_approx(ORIGIN + Vector2(120, 0)), "狼扑落在预警点")
	check(enemy.guard_phase == "recover" and game.health == (100 if evade else 90), name + ("离开预警躲避" if evade else "站在预警内命中"))

func check_damage_numbers() -> void:
	var feedback = game.enemy_feedback
	feedback.clear()
	var numbers: Array = feedback.numbers
	game.player_foot = ORIGIN + Vector2(120, 0)
	game.model.position = game.player_foot
	game._update_camera()
	var crab := Guards.create(ORIGIN - Vector2(95, 0), "crab")
	var drake := Guards.create(ORIGIN + Vector2(310, 70), "drake")
	crab.name = Guards.NAMES.crab
	drake.name = Guards.NAMES.drake
	game.states.grove.enemies.assign([crab, drake])
	game.health = 100
	game.hurt_timer = 0
	game.supplies.buffs.moss_powder = {"left": 20.0, "points": 12}
	check(game.take_enemy_hit(8) == 0 and numbers.is_empty(), "护盾完全吸收不冒伤害数字")
	game.hurt_timer = 0
	game.take_enemy_hit(17)
	check(game.health == 87 and numbers.size() == 1 and numbers[0].style == Feedback.NumberStyle.HURT and numbers[0].text == "-13", "主角护盾后实际受伤显示负数")
	check(game.take_enemy_hit(18) == 0 and numbers.size() == 1, "无敌期间不重复飘字")
	game._damage(crab, 18)
	check(crab.hp == 42 and numbers[-1].text == "18" and numbers[-1].style == Feedback.NumberStyle.HIT, "普通伤害与实际扣血一致")
	game.equipment.effects.secondary_damage(crab, 6, "烽炉灼烧", Color("#ff9e67"), "status-burn")
	check(crab.hp == 36 and numbers[-1].text == "6" and numbers[-1].style == Feedback.NumberStyle.BURN, "灼烧追加伤害使用独立字色")
	check(numbers[1].lane != numbers[2].lane, "同一目标短时间连击错开")
	game._damage(drake, 42)
	check(drake.hp == 18 and numbers[-1].text == "42" and numbers[-1].style == Feedback.NumberStyle.HEAVY, "重击使用大字")
	game.journal.show()
	game._process(0.5)
	game.journal.hide()
	check(numbers.size() == 4 and numbers[0].age == 0.0, "行囊暂停飘字")
	game._process(0.25)
	await capture("beast_damage")
	game._damage(crab, 999)
	check(crab.hp == 0 and numbers[-1].text == "36", "过量伤害只显示击杀前的剩余生命")
	game._damage(crab, 999)
	check(numbers.size() == 5, "重复击打已倒下的目标不再飘字")
	feedback.tick(Feedback.NUMBER_LIFE - 0.1)
	check(numbers.size() == 1 and numbers[0].text == "36", "较早的飘字先消退")
	feedback.tick(0.11)
	check(numbers.is_empty(), "最后一组飘字到期移除")
	game._damage(drake, 1)
	check(numbers.size() == 1, "切图前有在场飘字")
	game.enter_region("post")
	check(numbers.is_empty(), "切图清除飘字")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	check_roster()
	await check_saves()
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.get_node("Chests").regions.grove.clear()
	game.states.grove.pickups.clear()
	for kind: String in EVASION:
		await check_attack(kind, false)
		await check_attack(kind, true)
	await check_damage_numbers()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await frames()
	quit(1 if failures else 0)
