extends "res://scripts/tests/fudi_progress_smoke.gd"

const Guards := preload("res://scripts/scenes/fudi_guards.gd")
const Feedback := preload("res://scripts/scenes/fudi_enemy_feedback.gd")
const ORIGIN := Vector2(2300, 900) # 采石场东侧空地
# 初始锁定点在正前方 120，第二次试验移入各自的安全区。
const EVASION := {
	"thorn": Vector2(120, 100), "moth": Vector2(120, 110),
	"crab": Vector2(-50, 0), "jelly": Vector2(45, 0),
	"wolf": Vector2(120, 100), "drake": Vector2(120, 60),
}

func check_roster() -> void:
	var found := {}
	for id: String in Maps.IDS:
		if id in Maps.TOWNS:
			check(game.states[id].enemies.is_empty(), "纯城镇无守卫 " + id)
			continue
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
	var survivors: Array = data.regions.quarry.enemies
	var home: Vector2 = survivors[-1].home
	var moved: Vector2 = survivors.pop_front().position
	survivors[-1].position = moved
	survivors[-1].hp = 30
	var file := FileAccess.open(Save.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 5, "data": Save.encode(data)}, "", false, true))
	file.close()
	await open_game()
	var loaded: Array = game.states.quarry.enemies
	var beast: Dictionary = loaded[-1]
	check(loaded.size() == 4 and loaded[0].behavior == "ranged" and loaded[1].behavior == "charger", "v5 不复活已击杀守卫，不改变剩余普通守卫")
	check(beast.behavior == "drake" and beast.home == home and beast.position == moved and beast.hp == 30, "v5 按出生点升级，保留当前位置和伤势")
	var tide: Dictionary = game.get_node("Bosses").bosses.H07
	check(tide.hp == tide.max_hp and tide.hp > 0 and not tide.paid and tide.position == tide.home, "v5 湿地补齐未击败的满血覆潮渊君")
	var wolf: Dictionary = game.get_node("Bosses").bosses.H08
	check(wolf.hp == 4000 and not wolf.paid and wolf.position == wolf.home, "v5 炭林补齐满血蚀月狩主")
	tide.hp -= 27
	var remaining: int = tide.hp
	beast.behavior = "moth"
	check(game.persistence.save_now() and Save.parse_text(FileAccess.get_file_as_string(Save.PATH)).version == Save.VERSION, "升级后保存为当前版本")
	await open_game()
	beast = game.states.quarry.enemies[-1]
	check(beast.behavior == "moth" and beast.home == home and beast.position == moved and beast.hp == 30, "按已保存物种读取，不再按出生点替换")
	check(game.get_node("Bosses").bosses.H07.hp == remaining, "重载保留渊君伤势，不重复补满")

func check_attack(kind: String, evade: bool) -> void:
	var enemy := Guards.create(ORIGIN, kind)
	enemy.guard_left = 0.0
	game.states.quarry.enemies.assign([enemy])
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

func check_interrupts() -> void:
	game.player_foot = ORIGIN - Vector2(75, 0)
	for kind: String in Guards.BEASTS + ["ranged"]:
		var enemy := Guards.create(ORIGIN, kind)
		game.states.quarry.enemies.assign([enemy])
		enemy.guard_phase = "windup"
		game.slash_step = 1
		game._damage(enemy, 1, "j")
		check(enemy.guard_phase == "windup" and enemy.hitstun_left == 0, Guards.NAMES[kind] + "轻斩不打断蓄力")
		game.slash_step = 2
		game._damage(enemy, 1, "j")
		check(enemy.guard_phase == "idle" and enemy.hitstun_left == 0.28, Guards.NAMES[kind] + "重收尾打断蓄力")
		game.guards.tick(0.14)
		check(enemy.position.is_equal_approx(ORIGIN + Vector2(31.5, 0)) and enemy.guard_left == 0.45, "硬直期间只击退，不推进攻击")
		game.guards.tick(0.2)
		check(enemy.position.is_equal_approx(ORIGIN + Vector2(42, 0)) and enemy.knockback_vel == Vector2.ZERO, "长帧击退减速归零")
		enemy.guard_phase = "windup"
		game._damage(enemy, 1, "k")
		check(enemy.guard_phase == "idle" and enemy.hitstun_left > 0, Guards.NAMES[kind] + "灵弹打断蓄力")

	game.states.quarry.enemies.clear()
	game.world_events._new_elite("quarry", ORIGIN, "swift")
	for kind: String in ["melee", "charger", "elite"]:
		var enemy: Dictionary = game.world_events.elite if kind == "elite" else Guards.create(ORIGIN, kind)
		if kind != "elite": game.states.quarry.enemies.assign([enemy])
		enemy.guard_phase = "windup"
		for skill: String in ["j", "k", "i"]:
			game._damage(enemy, 1, skill)
			check(enemy.guard_phase == "windup" and enemy.hitstun_left == 0, kind + "抵抗 " + skill)
		for skill: String in ["l", "o", "u", "p", "j"]:
			Guards.reset(enemy)
			enemy.guard_phase = "windup"
			if skill == "j": game.counter_left = 1.0
			game._damage(enemy, 1, skill)
			check(enemy.guard_phase == "idle" and enemy.hitstun_left > 0, kind + "被打断 " + skill)
	game.world_events.elite = {}
	game.slash_step = 0

func check_knockback() -> void:
	var dummy := Guards.create(ORIGIN, "melee")
	game.states.quarry.enemies.assign([dummy])
	game.player_foot = ORIGIN - Vector2(75, 0)
	game.equipment.effects.secondary_damage(dummy, 1, "烽炉灼烧", Color.WHITE)
	check(dummy.hitstun_left == 0 and dummy.alert_left == 0, "追加伤害不重复击退或惊动同伙")
	for step in 3:
		game.slash_step = step
		dummy.position = ORIGIN
		game._damage(dummy, 1, "j")
		game.guards.tick(0.3)
		check(dummy.position.is_equal_approx(ORIGIN + Vector2([6.3, 13.0, 42.0][step], 0)), "斩击第 %d 段击退距离" % (step + 1))
	game.slash_step = 0

	var edge := Vector2(Maps.MAPS.quarry.size.x, 900)
	while not Maps.walkable("quarry", edge): edge.x -= 1
	var enemy := Guards.create(edge - Vector2(8, 0), "charger")
	game.states.quarry.enemies.assign([enemy])
	game.player_foot = enemy.position - Vector2(75, 0)
	game.guards.release(enemy)
	game._damage(enemy, 1, "l")
	check(enemy.guard_phase == "charge" and enemy.hitstun_left == 0, "已经释放的冲锋不被推离预警轨迹")
	Guards.reset(enemy)
	game._damage(enemy, 1, "l")
	game.journal.show()
	game.guards.tick(0.4)
	game.journal.hide()
	check(enemy.hitstun_left == 0.28 and enemy.position == enemy.home, "暂停冻结硬直与击退")
	game.guards.tick(0.4)
	check(enemy.hitstun_left == 0 and Maps.walkable("quarry", enemy.position) and not Maps.walkable("quarry", enemy.position + Vector2.RIGHT * 12), "采石场东侧贴墙击退不穿模")

	game.player_foot = ORIGIN + Vector2(475, 0)
	var victim := Guards.create(ORIGIN + Vector2(220, 0), "ranged")
	var near := Guards.create(ORIGIN, "melee")
	var far := Guards.create(ORIGIN - Vector2(1, 0), "melee")
	game.states.quarry.enemies.assign([victim, near, far])
	game._damage(victim, 999, "k")
	game.guards.tick(0.1)
	check(near.position.x > ORIGIN.x and far.position == far.home, "同伙阵亡时 220px 内警戒靠近，221px 外不连锁")
	game.player_foot += Vector2(215, 0)
	for frame in 25: game.guards.tick(0.1)
	var point: Vector2 = near.position
	game.guards.tick(0.1)
	check(near.alert_left == 0 and near.position == point, "警戒结束后恢复常规索敌距离")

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
	game.states.quarry.enemies.assign([crab, drake])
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
	game.enter_region("quarry")
	game.get_node("Chests").regions.quarry.clear()
	game.states.quarry.pickups.clear()
	for kind: String in EVASION:
		await check_attack(kind, false)
		await check_attack(kind, true)
	check_interrupts()
	check_knockback()
	await check_damage_numbers()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
