extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var storage = game.persistence
	var charms = game.charms
	var gear = game.equipment
	if "--verify-relaunch" in OS.get_cmdline_user_args():
		check(charms.equipped == ["post", "quarry", "archive"], "新进程按槽序恢复三枚护符")
		check(game.companion.active == "cen-chi" and game.fog.radius == 24, "跨进程恢复同行与视野")
	else:
		var blank: Dictionary = storage.capture()
		for key: String in ["equipped_charms", "companion", "arena_records", "bounty"]: blank.erase(key)
		for version in range(1, 7):
			var old: Dictionary = storage.decode_snapshot({"version": version, "data": Save.encode(blank)})
			check(not old.is_empty() and old.inventory == blank.inventory, "四个可选字段缺省兼容 v%d" % version)
		for id: String in charms.DETAILS:
			check(not charms.available(id, game), "新局尚未解锁 " + id)
		var bad := blank.duplicate(true)
		bad.equipped_charms = ["grove"]
		check(not storage.valid(bad), "拒绝佩戴未解锁护符")
		game.interiors.state = {"grove": 6, "post": 4, "quarry": 5, "archive": 3}
		game.field_events.state.merge({"rescue": 2, "runes": 4, "fires": 0, "soaked": 63, "braziers": 7}, true)
		game.routes.state = {"wetland": 3, "causeway": 3}
		game.npcs.tasks["cen-chi"] = "complete"
		game.companion.active = "cen-chi"
		for id: String in charms.DETAILS:
			check(charms.available(id, game), "地方进度解锁 " + id)
		var full: Dictionary = storage.capture()
		full.erase("equipped_charms")
		storage.apply(full)
		check(charms.equipped.is_empty() and charms.available("post", game), "旧进度自动解锁，不自动佩戴")
		for items: Variant in [["post", "post"], ["grove", "post", "quarry", "ruins"], ["bad"], [8], {}]:
			bad = full.duplicate(true)
			bad.equipped_charms = items
			check(not storage.valid(bad), "拒绝非法槽位 " + str(items))
		await tap(KEY_C)
		await click(gear.charm_button)
		for id: String in ["grove", "post", "quarry"]: await click(gear.charm_buttons[id])
		check(gear.charm_view.visible and gear.charm_buttons.archive.disabled and charms.equipped.size() == 3, "三槽已满，第四枚不可选")
		check(Rect2(0, 0, 1280, 720).encloses(gear.panel.get_global_rect()), "护符面板完整入屏")
		await capture("charms")
		await click(gear.charm_buttons.grove)
		await click(gear.charm_buttons.archive)
		await tap(KEY_ESCAPE)
		check(charms.equipped == ["post", "quarry", "archive"], "卸下一枚后可以重新混搭")
		check(storage.save_now(), "保存槽位与阶段")
		var saved: Dictionary = storage.capture()
		game.enter_region("post", true)
		check(game.gate_boost_left == 24 and is_equal_approx(game.dodge_cooldown(), 0.72), "急递印过门轻身与闪避")
		game._dodge()
		check(charms.mirror_left == 2.0 and charms.mirror_foot == game.player_foot, "镜影留在闪避起点")
		var origin: Vector2 = game.player_foot
		var guard := {"position": origin}
		game._process(0.2)
		check(game.player_foot != origin and charms.guard_target(game, guard) == origin, "守卫改为追逐镜影")
		game.menu.show()
		var left: float = charms.mirror_left
		game._process(0.5)
		check(charms.mirror_left == left, "暂停冻结镜影")
		game.menu.hide()
		game._process(2.0)
		check(charms.guard_target(game, guard) == game.player_foot, "镜影两秒后消失")
		charms.equipped.assign(["grove", "ruins", "kilnwood"])
		game.enter_region("grove")
		game.gate_boost_left = 0.0
		game.health = 30
		game.mana = 0.0
		game.inventory.field_bandage = 1
		await tap(KEY_1)
		check(game.mana == 20, "热汤印回蓝")
		game._process(1.0)
		check(is_equal_approx(game.mana, 26.5), "泉韵印每秒额外回蓝")
		game.mailbox.burn_left = 4
		var hp: int = game.health
		game.mailbox.tick(game, 1.0)
		check(game.health == hp and game.mailbox.burn_left == 0, "阻燃印消除灼烧")
		charms.equipped.assign(["causeway", "refuge"])
		game.hurt_timer = 0
		game.dodge_age = 0.16
		game.mana = 0
		game.dodge_success = false
		game.take_enemy_hit(20)
		check(game.health == hp and game.counter_left == 2.0 and game.mana == 25, "跨渊延长无敌，聚光增强看破")
		storage.apply(saved)
		check(storage.save_now(), "跨进程复验前保存")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
