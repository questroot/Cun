extends "res://scripts/tests/fudi_progress_smoke.gd"

const Pots = preload("res://scripts/scenes/fudi_pots.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")

func verify_placements() -> void:
	for id: String in Maps.IDS:
		var grid: AStarGrid2D = game.npcs._grid(id)
		var start: Vector2i = game.npcs._cell(id, game.states[id].foot)
		var clear := true
		for foot: Vector2 in Pots.POINTS[id]:
			var cell: Vector2i = game.npcs._cell(id, foot)
			var accessible := Maps.walkable(id, foot) and grid.get_point_position(cell).distance_to(foot) < 90 and not grid.get_id_path(start, cell).is_empty()
			var overlap: bool = game.NPCs.reserved(id, foot) or game.Routes.reserved(id, foot) or game.FieldEvents.reserved(id, foot)
			for i in 3:
				if foot.distance_to(Maps.site_position(id, i)) < 100: overlap = true
			for chest: Dictionary in game.get_node("Chests").regions[id]:
				if foot.distance_to(chest.position) < 95: overlap = true
			if not accessible or overlap or foot.distance_to(Buildings.entrance(id)) < 100:
				print("POT_LOCATION ", id, foot, " accessible=", accessible, " overlap=", overlap)
				clear = false
		check(clear, "陶罐可达，避开固定交互与宝箱 " + id)

func stand(point: Vector2, facing: Vector2) -> void:
	game.facing = facing
	game.player_foot = point
	game.model.position = point
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	verify_placements()
	var before: Dictionary = game.persistence.capture()
	var jar: Vector2 = Pots.POINTS.grove[0]
	stand(jar - Vector2(92, 0), Vector2.LEFT)
	game.attack("j")
	check(game.pots.targets.size() == 3, "背向斩击不命中")
	game.enter_region("grove")
	game.cooldowns.j = 0.0
	stand(jar - Vector2(92, 0), Vector2.RIGHT)
	await capture("pots_ready")
	await tap(KEY_J)
	check(game.pots.targets.size() == 2 and game.states.grove.broken_pots == 1, "正面斩击击碎一只陶罐")
	check(game.enemy_feedback.hitstop > 0 and game.pots.breaks.size() == 1 and game.enemy_feedback.splatters.is_empty(), "打罐停顿与碎片，无生物溅血")
	check(game.inventory == before.inventory and game.loot_rng.state == int(before.rng.loot), "打罐不改变库存或掉落随机序列")
	await capture("pots_contact")
	game.menu.show()
	game._process(0.3)
	game.menu.hide()
	check(game.pots.breaks[0].age == 0.0, "菜单暂停碎片")
	game._process(0.30)
	await capture("pots_flight")
	game._process(0.29)
	await capture("pots_bounce")
	game.cooldowns.j = 0.0
	game.attack("j")
	check(game.pots.breaks.size() == 1, "同一点不可重复打碎")
	game.enter_region("post")
	check(game.pots.breaks.is_empty() and game.pots.targets.size() == 3, "切图移除碎片，其他区独立")
	game.enter_region("grove")
	check(game.pots.targets.size() == 2 and game.persistence.save_now(), "返回原地图并保存")
	await open_game()
	check(game.states.grove.broken_pots == 1 and game.pots.targets.size() == 2, "真实存档重开保留破损")
	var old := before.duplicate(true)
	for id: String in Maps.IDS: old.regions[id].erase("broken_pots")
	var migrated: Dictionary = game.persistence.decode_snapshot({"version": 5, "data": Save.encode(old)})
	game.persistence.apply(migrated)
	check(game.pots.targets.size() == 3, "未记录陶罐的旧档默认完整")
	migrated.regions.grove.chests[0].position = jar
	game.persistence.apply(migrated)
	check(game.pots.targets.size() == 2 and game.states.grove.broken_pots == 0, "旧档宝箱占位时只隐藏重叠陶罐")
	old.regions.grove.broken_pots = 8
	check(not game.persistence.valid(old), "拒绝不存在的陶罐位")
	for kind: String in ["k", "l", "u", "i", "o"]:
		game.persistence.apply(before)
		game.cooldowns[kind] = 0.0
		var shot := kind in ["k", "i"]
		stand(jar - Vector2(240 if shot or kind == "o" else 130, 0), Vector2.RIGHT)
		if shot: game.pots.targets[1].position = jar + Vector2(82, 0)
		game.attack(kind)
		if kind in ["i", "o"]:
			check(game.pots.breaks.is_empty(), "蓄力时不提前碎裂 " + kind)
			game._process(0.26)
		if shot: game._tick_projectiles(0.6)
		check(game.states.grove.broken_pots == (3 if kind == "i" else 1), "按武技命中与穿透规则破罐 " + kind)
	game._process(1.3)
	check(game.pots.breaks.is_empty(), "落地淡出后释放碎片")
	game.enter_region("snowridge")
	var corner: Vector2 = Maps.obstacles("snowridge")[0].position
	game.pots.targets[0].position = corner + Vector2(-28, 90)
	stand(corner + Vector2(90, -28), Vector2(-1, 1).normalized())
	for kind: String in ["l", "k"]:
		game.cooldowns[kind] = 0.0
		check(game.attack(kind), "释放隔墙测试招式 " + kind)
		game._tick_projectiles(0.5)
		check(game.pots.targets.size() == 3, "隔墙未命中 " + kind)
	game.queue_free()
	await create_timer(0.3).timeout
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
