extends "res://scripts/tests/fudi_progress_smoke.gd"

const Harvest := preload("res://scripts/scenes/fudi_harvest.gd")

func stand(point: Vector2, direction := Vector2.RIGHT) -> void:
	game.facing = direction
	game.player_foot = point
	game.model.position = point
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()

func reload_state() -> void:
	var snapshot: Dictionary = game.persistence.capture()
	var raw := {"version": Save.VERSION, "data": Save.encode(snapshot)}
	var saved: Dictionary = game.persistence.decode_snapshot(JSON.parse_string(JSON.stringify(raw)))
	game.persistence.apply(saved)

func check_felling() -> void:
	var counts := {}
	for id: String in Maps.IDS:
		for pickup: Dictionary in game.states[id].pickups:
			if pickup.item == "wood" and pickup.has("hp"):
				counts[id] = counts.get(id, 0) + 1
	check(counts == {"grove": 8, "refuge": 4, "wetland": 4, "kilnwood": 10}, "仅四处林地的木料变为可砍伐树木")
	var foot: Vector2 = Harvest.SITES.grove.wood[4]
	stand(foot)
	game._collect_nearby()
	check(game.focus.kind == "chop" and game.inventory.wood == 0, "走过树根不能自动砍树")
	stand(foot - Vector2(92, 0))
	await capture("tree")
	await tap(KEY_J)
	var tree: Dictionary = game.states.grove.pickups.filter(func(item): return item.position == foot)[0]
	check(tree.hp == 16 and game.harvest.impacts.back().has("tree"), "斩击使树摇动、飞溅木屑")
	game._process(0.15)
	await capture("tree_cut")
	reload_state()
	tree = game.states.grove.pickups.filter(func(item): return item.position == foot)[0]
	check(tree.hp == 16, "砍痕读档后保留")
	stand(foot - Vector2(92, 0))
	game._process(0.24)
	await tap(KEY_J)
	check(tree.hp == 0 and not game._attack_targets().has(tree) and game.inventory.wood == 0, "树倒后掉落木料，不再受到攻击")
	game._process(0.31)
	await capture("tree_fall")
	reload_state()
	check(game.remaining_resources("grove").wood == 8 and not game._attack_targets().any(func(item): return item.position == foot), "未捡木料读档后仍在地上")
	stand(foot)
	game._collect_nearby()
	game._collect_nearby()
	reload_state()
	check(game.inventory.wood == 1 and game.remaining_resources("grove").wood == 7, "一棵树结算一份木料，读档不复生")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var kinds := {}
	for id: String in Maps.IDS:
		for pickup: Dictionary in game.states[id].pickups:
			if pickup.has("hp") and pickup.item != "wood": kinds[pickup.item] = pickup.hp
	check(kinds.size() == 4 and kinds.has_all(Harvest.MINERALS.keys()), "四类矿脉使用独立模型")
	var point: Vector2 = Harvest.SITES.grove.ore[0]
	var vein: Dictionary = game.states.grove.pickups.filter(func(item): return item.position == point)[0]
	stand(point)
	game._collect_nearby()
	check(game.inventory.ore == 0 and game.focus.kind == "mine", "不能走过直接拾取未开采矿脉")
	check(game._attack_targets().has(vein) and not game.combat_targets().has(vein), "矿脉只挡直接攻击，不计入敌人与自动瞄准")
	var initial: Dictionary = game.persistence.capture()
	stand(point - Vector2(92, 0))
	await capture("vein")
	await tap(KEY_J)
	check(vein.hp == 16 and game.harvest.impacts.size() == 1, "实际斩击使玄铁矿开裂，并飞散碎屑")
	check(game.enemy_feedback.hitstop > 0 and game.enemy_feedback.splatters.is_empty(), "敲矿停顿，不溅血")
	game.menu.show()
	game._process(0.7)
	game.menu.hide()
	check(game.harvest.impacts[0].age == 0, "暂停冻结飞屑")
	game._process(0.16)
	await capture("vein_crack")
	reload_state()
	vein = game.states.grove.pickups.filter(func(item): return item.position == point)[0]
	check(vein.hp == 16, "重载保留矿脉裂损")
	stand(point - Vector2(92, 0))
	game._process(0.21)
	await tap(KEY_J)
	check(vein.hp == 0 and not game._attack_targets().has(vein) and game.inventory.ore == 0, "第二斩碎矿，原地掉落未自动入包")
	check(game.remaining_resources("grove").ore == 2 and game.harvest.impacts[-1].broken, "碎矿只改变当前物资形态，不复制产出")
	game._process(0.19)
	await capture("vein_break")
	reload_state()
	check(not game._attack_targets().any(func(item): return item.position == point), "未拾取矿石读档后仍是散落物")
	stand(point)
	game._collect_nearby()
	game._collect_nearby()
	check(game.inventory.ore == 1 and game.remaining_resources("grove").ore == 1, "碎矿仅能拾取一次")
	reload_state()
	check(game.inventory.ore == 1 and game.remaining_resources("grove").ore == 1, "已拾取矿点读档不重生")
	var crystal: Vector2 = Harvest.SITES.grove.crystal[0]
	# A chest can spawn 76 px from a mine, inside both E prompts.
	var chest: Dictionary = game.get_node("Chests").regions.grove[0]
	chest.position = crystal + Vector2(88, 0)
	stand(chest.position)
	check(game.focus.get("kind") == "chest", "贴近宝箱时先开箱")
	stand(crystal)
	check(game.focus.get("kind") == "mine", "贴近矿脉时优先开采")
	await tap(KEY_E)
	check(game.inventory.crystal == 1 and game.remaining_resources("grove").crystal == 0, "E 手动开采灵晶，库存 %d 地图剩余 %d" % [game.inventory.crystal, game.remaining_resources("grove").crystal])
	game.persistence.apply(initial)
	stand(point - Vector2(240, 0))
	await tap(KEY_K)
	game._tick_projectiles(0.5)
	vein = game.states.grove.pickups.filter(func(item): return item.position == point)[0]
	check(vein.hp == 22, "灵弹实际碰撞矿体并停下")
	stand(point - Vector2(120, 0))
	await tap(KEY_L)
	check(vein.hp == 0, "震荡可范围开矿")
	var old: Dictionary = initial.duplicate(true)
	old.erase("harvest_layout")
	for pickup: Dictionary in old.regions.grove.pickups:
		if pickup.has("hp"):
			pickup.erase("hp")
			pickup.position = Maps.site_position("grove", 0)
	old.regions.grove.pickups.append({"item": "ore", "position": point, "monster_drop": true})
	var migrated: Dictionary = game.persistence.decode_snapshot({"version": 6, "data": Save.encode(old)})
	var items: Array = migrated.regions.grove.pickups
	check(items.any(func(item): return item.position == point and item.get("hp") == Harvest.HARDNESS) and not items.back().has("hp"), "旧档仅固定矿点变为矿体，怪物掉落保留拾取状态")
	game.persistence.apply(initial)
	await check_felling()
	game.persistence.apply(migrated)
	game.boss_room.enter("H02")
	check(not game._attack_targets().any(func(item): return item.has("item")), "首领场地不会攻击外界矿物")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
