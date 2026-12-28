extends "res://scripts/tests/fudi_progress_smoke.gd"

const ORIGIN := Vector2(2300, 900)

func prepare(items: Array) -> void:
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies.clear()
	game.charms.equipped.assign(items)
	game.player_foot = ORIGIN
	game.facing = Vector2.RIGHT
	game.mana = game.MAX_MANA
	game.hurt_timer = 0.0
	for kind: String in ["j", "l", "u", "i"]: game.cooldowns[kind] = 0.0

func check_soup() -> void:
	prepare(["grove"])
	game.health = 99
	game.inventory.berry_tonic = 2
	game.supplies.use_quick("health")
	game.supplies.use_quick("health")
	game.supplies.refresh_status()
	check(game.health == 100 and game.inventory.berry_tonic == 1 and game.charms.shield == 30, "热汤印溢疗转盾封顶30，满生命不误耗")
	check(game.supplies.status.text.contains("热汤盾30"), "状态栏显示热汤护盾")
	game.menu.show()
	game._process(2.0)
	game.menu.hide()
	check(game.charms.shield == 30, "暂停冻结热汤盾")
	game.charms.tick(game, 6.0)
	check(game.charms.shield == 15 and game.incoming_damage(16) == 1 and game.charms.shield == 0, "热汤盾按12秒线性衰减后吸伤")
	game.health = 70
	game.supplies.use_quick("health")
	check(game.charms.shield == 15, "仅溢出部分转化护盾")
	game.charms.tick(game, 12.0)
	check(game.charms.shield == 0, "热汤盾自然到期")

func check_dash() -> void:
	prepare(["post", "refuge", "causeway"])
	var enemy: Dictionary = game.Guards.create(ORIGIN + Vector2(90, 0), "melee")
	game.states.kilnwood.enemies.assign([enemy])
	game._dodge()
	game.take_enemy_hit(1)
	game._process(0.18)
	check(game.charms.marks.size() == 1 and game.charms.wakes.size() == 1, "长帧闪避跨过目标也能留印及风刃")
	game._process(0.02)
	game._process(0.02)
	check(enemy.hp == 48 and game.charms.marks.size() == 1, "尾流每敌只伤一次，追加伤害不引爆急递印")
	var age: float = game.dodge_age
	game._damage(enemy, 1, "k")
	check(enemy.hp == 35 and game.charms.marks.is_empty() and is_equal_approx(game.dodge_age, age + 0.36), "直击引爆急递印并返还闪避冷却")
	game.charms.tick(game, 1.5)
	check(game.charms.wakes.is_empty(), "风刃持续1.5秒后消失")
	var front: Dictionary = game.Guards.create(game.player_foot + Vector2(65, 0), "melee")
	var back: Dictionary = game.Guards.create(game.player_foot + Vector2(145, 0), "melee")
	game.states.kilnwood.enemies.assign([front, back])
	game._damage(front, 1, "j")
	check(game.projectiles.size() == 1 and game.projectiles[0].secondary == "聚光刃", "看破反击触发一枚聚光刃")
	game.combat.tick_projectiles(0.2)
	check(front.hp == 34 and back.hp == 36 and game.projectiles.size() == 1, "聚光刃贯穿两敌且不递归触发反击")

func check_full_mana() -> void:
	prepare(["ruins"])
	var enemy: Dictionary = game.Guards.create(ORIGIN + Vector2(281, 0), "melee")
	game.states.kilnwood.enemies.assign([enemy])
	check(game.attack("l") and is_equal_approx(game.mana, 90.4) and enemy.hp == 18, "泉韵满蓝施法返还40%并扩大震荡半径")
	game.cooldowns.l = 0
	check(game.attack("l") and is_equal_approx(game.mana, 74.4) and enemy.hp == 18, "未回满前不重复扩大范围或返蓝")
	game.mana = game.MAX_MANA
	game.attack("i")
	game._dodge()
	check(is_equal_approx(game.mana, 96.4), "泉韵取消穿云箭仅退还实际消耗的一半")

func check_echo() -> void:
	for kind: String in ["j", "u", "i"]:
		prepare(["archive"])
		game._dodge()
		game._process(0.18)
		var enemy: Dictionary = game.Guards.create(ORIGIN + Vector2(-90 if kind == "u" else 70, 0), "melee")
		game.states.kilnwood.enemies.assign([enemy])
		check(game.attack(kind) and enemy.hp == 60, "本体招式未打中镜影附近的敌人 " + kind)
		if kind == "i":
			check(game.charms.replica.is_empty(), "蓄力中不提前复刻")
			game.combat.tick_attacks(0, 0.4)
		game.charms.tick(game, 0.24)
		check(enemy.hp == 60, "镜影等待0.25秒 " + kind)
		game.charms.tick(game, 0.011)
		if kind == "i": game.combat.tick_projectiles(0.15)
		check(enemy.hp == 60 - ceili(game.ATTACKS[kind].damage * 0.6), "镜影在原地复刻60%威力 " + kind)
		game.charms.tick(game, 0.3)
		check(not game.charms.mirror_ready and enemy.hp == 60 - ceili(game.ATTACKS[kind].damage * 0.6), "每道镜影只跟招一次 " + kind)
	prepare(["archive"])
	game._dodge()
	game.take_enemy_hit(1)
	game._process(0.18)
	var front: Dictionary = game.Guards.create(ORIGIN + Vector2(230, 0), "melee")
	var rear: Dictionary = game.Guards.create(ORIGIN + Vector2(60, 0), "melee")
	game.states.kilnwood.enemies.assign([front, rear])
	game.attack("j")
	game.charms.tick(game, 0.25)
	check(front.hp == 23 and rear.hp == 38, "看破反击消耗窗口后，镜影仍保留本次反击倍率")
	game.enter_region("post")
	check(game.charms.replica.is_empty() and game.charms.mirror_left == 0 and game.projectiles.is_empty(), "旅行清除镜影及在途箭矢")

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
		game.interiors.state.merge({"grove": 6, "post": 4, "quarry": 5, "archive": 3}, true)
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
		game.show_player_ailment("status-burn", 4)
		var hp: int = game.health
		check(game.health == hp and not game.player_ailments.has("status-burn"), "阻燃印消除灼烧")
		game.enter_region("kilnwood")
		charms.equipped.assign(["causeway", "refuge"])
		game.hurt_timer = 0
		game.dodge_age = 0.16
		game.mana = 0
		game.dodge_success = false
		game.take_enemy_hit(20)
		check(game.health == hp and game.counter_left == 2.0 and game.mana == 25, "跨渊延长无敌，聚光增强看破")
		check_soup()
		check_dash()
		check_full_mana()
		check_echo()
		storage.apply(saved)
		check(storage.save_now(), "跨进程复验前保存")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
