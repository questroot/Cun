extends "res://scripts/tests/fudi_progress_smoke.gd"

var events
var weather

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	game.loot_rng.seed = 271227
	events = game.world_events
	weather = game.get_node("Weather")
	await check_bounties()
	await check_lanterns()
	check_seasons()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

func check_bounties() -> void:
	game.enter_region("quarry")
	game.player_foot = Vector2(2000, 900)
	game.model.position = game.player_foot
	game._update_camera()
	events.tick(179.5)
	game.menu.show()
	events.tick(5)
	game.menu.hide()
	check(events.progress == 179.5 and events.elite.is_empty(), "悬赏仅累加有效探索时间")
	events.tick(0.5)
	var foe: Dictionary = events.elite
	check(game.can_fast_travel(foe.region) and Maps.walkable(foe.region, foe.position) and foe.affix in events.AFFIXES, "180 秒只在已解锁区域的可行走地面生成头目")
	events.tick(181)
	check(is_same(foe, events.elite) and events.progress == 0, "在途悬赏不叠加且不累计下一单")
	await tap(KEY_M)
	check(game.tools.atlas.visible and game.tools.atlas.bounty == events.bulletin() and events.play_visible().is_empty(), "地图公布悬赏区域与词条，隐藏世界目标")
	await capture("bounty_atlas")
	await tap(KEY_M)
	var foot: Vector2 = game.player_foot
	events._new_elite(game.region, foot + Vector2(125, 0), "swift")
	check(game.current_guards().has(events.elite) and is_equal_approx(events.elite.speed, 76 * 1.3), "迅捷头目加入战斗且移速加三成")
	check(game.play_visible().visible_world_events.size() == 1, "屏内精英只公布一次")
	events.elite.position = Maps.MAPS[game.region].size - Vector2(100, 100)
	check(game.play_visible().visible_world_events.is_empty(), "屏外精英不泄露位置与状态")
	events._new_elite(game.region, foot + Vector2(310, 60), "thunder")
	game._damage(events.elite, 1)
	var health: int = game.health
	game.hurt_timer = 0
	events.tick(0.5)
	game._damage(events.elite, 1)
	check(game.health == health and is_equal_approx(events.warning, 0.4) and events.bolt == foot, "雷纹受击锁定脚下，连续受击不重置预警")
	game.enemy_feedback.clear()
	game._refresh_ui()
	events.elite.flash = 0
	game.world_canvas.queue_redraw()
	await capture("bounty_thunder")
	game.player_foot += Vector2(120, 0)
	events.tick(0.5)
	check(game.health == health and events.warning == 0, "离开雷圈成功规避")
	events.tick(4.0)
	game._damage(events.elite, 1)
	events.tick(1.0)
	check(game.health == health - 18, "雷纹五秒后可再次触发并判伤")
	game.player_foot = foot
	events._new_elite(game.region, foot + Vector2(125, 0), "iron")
	game._damage(events.elite, 90)
	check(events.elite.hp == events.ELITE_HP - 10 and events.elite.shield == 0, "铁壁先消耗 80 护盾再扣血")
	events.tick(8)
	check(events.elite.shield == 80, "铁壁每 8 秒刷新")
	game._damage(events.elite, 25)
	weather.tick(162.5)
	events.tick(0.1)
	check(events.spirit.left == 18 and game.combat_targets().has(events.spirit) and not game.current_guards().has(events.spirit), "入夜出现一只 18 秒夜灯灵，可受击但不主动攻击")
	events.tick(2)
	check(events.spirit.left == 16, "夜灯灵倒计时推进")
	var snapshot: Dictionary = game.persistence.capture()
	check(game.persistence.valid(snapshot) and game.persistence.save_now(), "铁壁血量、护盾与灯灵同时存档")
	var bad: Dictionary = snapshot.duplicate(true)
	bad.bounty.elite.affix = "unknown"
	check(not game.persistence.valid(bad), "拒绝伪造悬赏词条")
	bad.bounty.elite.affix = "iron"
	bad.bounty.elite.shield = 81
	check(not game.persistence.valid(bad), "拒绝超额护盾")
	bad.bounty.elite.shield = 55
	bad.bounty.elite.region = "snowridge"
	check(not game.persistence.valid(bad), "拒绝未解锁区域悬赏")
	bad.bounty.erase("elite")
	check(not game.persistence.valid(bad), "拒绝不完整的悬赏状态")
	bad.erase("bounty")
	check(game.persistence.valid(bad), "旧档可省略 bounty")
	await open_game()
	events = game.world_events
	weather = game.get_node("Weather")
	check(events.elite.affix == "iron" and events.elite.hp == 470 and events.elite.shield == 55 and is_equal_approx(events.elite.cooldown, 5.9), "重新进入恢复悬赏词条、血量、护盾和冷却")
	check(events.spirit.position == snapshot.bounty.spirit.position and events.spirit.left == 16 and events.night == 0, "重新进入不重抽灯灵位置或刷新时限")
	game._damage(events.elite, 1000)
	var count: int = game.states[game.region].enemies.size()
	game._remove_dead()
	var mutated := 0
	for item: String in game.inventory:
		if item.ends_with("@mutated"): mutated += game.inventory[item]
	check(events.elite.is_empty() and game.states[game.region].enemies.size() == count and (mutated == 1 or (game.inventory.ore == 4 and game.inventory.crystal == 3)), "悬赏单独结算整件异变装或玄铁与灵晶，保留常驻守卫")
	var paid: Dictionary = game.inventory.duplicate()
	game._remove_dead()
	check(game.inventory == paid, "悬赏奖励不可重复领取")

func check_lanterns() -> void:
	var foot: Vector2 = game.player_foot
	events.spirit.position = foot + Vector2(260, 0)
	game.menu.show()
	events.tick(9)
	game.menu.hide()
	check(events.spirit.left == 16, "暂停时夜灯灵不逃跑")
	events.tick(0.1)
	check(events.spirit.position.distance_to(foot) > 260 and events.play_visible()[0].kind == "night_spirit", "夜灯灵受惊远离玩家并显示倒计时")
	game.enemy_feedback.clear()
	game.world_canvas.queue_redraw()
	await capture("night_spirit")
	var crystal: int = game.inventory.crystal
	var rare: int = game.inventory.ore + game.inventory.spirit_stone + game.inventory.memory_sand
	game._damage(events.spirit, 1000)
	game._remove_dead()
	events.tick(1)
	check(events.spirit.is_empty() and game.inventory.crystal == crystal + 2 and game.inventory.ore + game.inventory.spirit_stone + game.inventory.memory_sand == rare + 2, "灯灵击破掉灵晶二份与随机稀有材料二份，同夜不重复")
	weather.tick(60)
	game.enter_region("post")
	events.tick(1)
	check(events.spirit.is_empty(), "跨午夜和换区仍视为同一晚")
	for id: String in Maps.IDS:
		if id in Maps.TOWNS: continue
		game.enter_region(id)
		game.player_foot = Maps.site_position(id, 1)
		weather.tick(300)
		events.tick(0.01)
		var points: Array = events._lantern_points(id)
		check(events.spirit.region == id and events.spirit.position in points and points.all(func(foot): return Maps.walkable(id, foot)), "当地灯旁可达 · " + id)
		events.tick(18)
		check(events.spirit.is_empty(), "超时消失 · " + id)
	weather.tick(300)
	events.tick(0.01)
	weather.tick(47)
	events.tick(0.01)
	check(events.spirit.is_empty(), "清晨四点半停止夜间事件")

func check_seasons() -> void:
	game.enter_region("quarry")
	weather.tick(4050 - weather.elapsed)
	check(weather.climates.quarry == "heat", "夏季炎阳生效")
	var drops: Array = game.states.quarry.pickups
	var count := drops.size()
	game.states.quarry.enemies[0].hp = 0
	game._remove_dead()
	check(drops.size() > count and drops[count].item in events.METALS and drops[count].monster_drop, "夏季炎阳击败普通怪额外掉一份矿材")
	weather.tick(75)
	count = drops.size()
	events.summer_drop(game.player_foot)
	check(drops.size() == count, "夏季非炎阳没有额外矿材")
	weather.tick(75)
	count = drops.size()
	game._damage(game.pots.targets[0], 1, "k")
	check(drops.size() == count + 1 and drops.back().item in events.GIFTS, "秋季碎罐赠一份草药或灵晶")
	var chests = game.get_node("Chests")
	var box: Dictionary = chests.regions.quarry[0]
	chests._pay_chest(box)
	chests._pay_chest(box)
	check(drops.size() == count + 6 and drops.back().item in events.GIFTS, "秋季开箱只赠礼一次")
	game.enter_region("refuge")
	weather.tick(300)
	check(events.chilling(), "冬季霜雪开启寒气")
	for kind: String in ["l", "o"]:
		var target: Dictionary = game.Guards.create(game.player_foot, "melee")
		game._damage(target, 1, kind)
		check(game.equipment.effects.enemy_speed_scale(target) == 0.85, "霜雪轻减速 · " + kind)
	weather.tick(75)
	check(not events.chilling(), "冬季晴天无寒气")
