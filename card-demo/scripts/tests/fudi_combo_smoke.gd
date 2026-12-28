extends "res://scripts/tests/fudi_progress_smoke.gd"

const START := Vector2(1720, 1670)

func hold(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.enter_region("quarry")
	game.get_node("Weather").tick(80)
	await check_poses()
	await check_counter()
	await check_spin_counter()
	await check_limits()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)

func check_poses() -> void:
	var hero = game.model
	var pixels: Image = hero.DODGE_ART.get_image()
	var row := 0
	for item: String in [""] + hero.GEAR.WEAPONS.keys():
		if item != "":
			game.inventory[item] = 1
			game.equipment.equip_item(item)
		var valid := true
		for sector in 8:
			hero.strike("dodge", Vector2.RIGHT.rotated(sector * PI / 4), 0)
			for step in 4:
				var index := row * 32 + sector * 4 + step
				var rect := Rect2i(Vector2i(index % 16, index / 16) * Vector2i(224, 160), Vector2i(224, 160))
				var ink := pixels.get_region(rect).get_used_rect()
				valid = valid and ink.has_area() and Rect2i(Vector2i.ZERO, rect.size).grow(-1).encloses(ink)
				valid = valid and hero.texture == hero.DODGE_ART and hero.frame == index and hero.get_rect().position == -hero.DODGE_FOOT
				hero.update_movement(Vector2.ZERO, [0.04, 0.06, 0.05, 0.04][step])
			valid = valid and hero.action == ""
		check(valid, "闪避八向四帧、透明边界与脚底锚点 " + item)
		row += 1
	game.equipment.unequip_slot("weapon")

func check_counter() -> void:
	game.player_foot = START
	game.model.position = START
	game._update_camera()
	game.facing = Vector2.UP
	game.hurt_timer = 0
	game.mana = 40
	var enemy: Dictionary = game.Guards.create(START + Vector2(78, 0), "melee")
	enemy.hp = 89
	enemy.max_hp = 89
	game.states.quarry.enemies.assign([enemy])
	enemy.guard_phase = "windup"
	enemy.guard_direction = Vector2.LEFT
	enemy.guard_target = enemy.position + Vector2.LEFT * 45
	enemy.guard_left = 0.035
	enemy.weather = "heat"
	game.equipment.effects.shield_points = 5
	hold(KEY_D, true)
	await tap(KEY_SPACE)
	hold(KEY_D, false)
	check(game.model.action == "dodge" and game.facing == Vector2.RIGHT, "空格按 WASD 输入方向闪身")
	game._process(0.04)
	check(enemy.guard_phase == "recover" and game.health == 100 and game.hurt_timer == 0 and game.dodge_success, "在已锁定的拳击判定内精准闪避")
	check(is_equal_approx(game.mana, 55.16) and game.counter_left == 1.2, "首次看破回蓝15并开启1.2秒反击窗")
	check(game.player_ailments.is_empty() and game.enemy_feedback.splatters.is_empty() and game.equipment.effects.shield_points == 5, "不受灼烧，不溅血，不消耗护盾")
	game.equipment.effects.shield_points = 0
	var paused: Vector2 = game.player_foot
	game.menu.show()
	game._process(1.2)
	game.menu.hide()
	check(game.counter_left == 1.2, "暂停冻结看破窗口")
	check(game.player_foot == paused and game.dodge_age == 0.04 and game.model.frame == 1, "菜单冻结闪避位移、姿势和免伤窗")
	game._process(0.05)
	check(game.dodge_trail.size() >= 3 and game.take_enemy_hit(10) == 0, "拖影随实际位移生成，连续来袭仍免伤")
	check(is_equal_approx(game.mana, 55.36) and is_equal_approx(game.counter_left, 1.15), "同一次闪身不重复回蓝或延长反击")
	await capture("dodge")
	await tap(KEY_J)
	check(game.queued_skill == "j" and enemy.hp == 89, "闪身中提前按 J 不立即判伤")
	hold(KEY_A, true)
	game._process(0.10)
	hold(KEY_A, false)
	check(game.player_foot.distance_to(START + Vector2.RIGHT * (156 - 14)) < 0.01 and game.facing == Vector2.LEFT, "闪避 156 后反向首斩垫步 14")
	check(game.slash_step == 0 and game.queued_skill == "" and enemy.hp == 52 and game.cooldowns.j == 0 and game.counter_left == 0, "看破斩击造成37伤害并立即刷新 J")
	check(game.enemy_feedback.hitstop > 3.5 * 0.012 and game.equipment.effects.notice == "看破反击", "看破触发加强顿帧与金色浮字")
	await capture("counter")
	await tap(KEY_SPACE)
	check(game.model.action == "j", "闪避冷却不得重复施放")
	game._process(0.1)
	await tap(KEY_J)
	check(game.slash_step == 1 and enemy.hp == 23, "立即衔接第二斩，1.1 倍基伤取整为 29")
	await tap(KEY_J)
	check(game.queued_skill == "", "过早按键不会储存下一刀")
	var force: float = game.enemy_feedback.hitstop
	game._process(0.22)
	await tap(KEY_J)
	await tap(KEY_J)
	check(game.queued_skill == "j" and game.slash_step == 1, "冷却末段可缓存一刀")
	game._process(0.11)
	check(game.slash_step == 2 and game.queued_skill == "" and enemy.hp == 0, "预输入连斩不重复判伤")
	check(game.enemy_feedback.hitstop > force and game.enemy_feedback.finishing, "末段触发交叉冲击")
	await capture("finisher")
	game._process(1.0)
	check(game.attack("j") and game.slash_step == 0 and game.enemy_feedback.hitstop == 0, "连击超时重置，空挥不顿帧")

func check_spin_counter() -> void:
	game.enter_region("quarry")
	game.cooldowns.u = 0.0
	game.hurt_timer = 0.0
	game.mana = 99
	await tap(KEY_SPACE)
	game.take_enemy_hit(20)
	check(game.mana == 100, "看破回蓝不越过上限")
	game._process(0.2)
	game.cooldowns.j = 0.2
	var first: Dictionary = game.Guards.create(game.player_foot + Vector2.RIGHT * 50, "melee")
	var second: Dictionary = game.Guards.create(game.player_foot + Vector2.LEFT * 50, "melee")
	game.states.quarry.enemies.assign([first, second])
	await tap(KEY_U)
	check(first.hp == 15 and second.hp == 28 and game.cooldowns.j == 0 and game.counter_left == 0, "回旋斩只强化首个命中目标并刷新 J")
	game.counter_left = 1.2
	game.states.quarry.enemies.clear()
	game.attack("j")
	check(game.counter_left == 1.2 and game.cooldowns.j > 0, "空挥保留看破且不刷新冷却")
	game._process(1.21)
	var guard: Dictionary = game.Guards.create(game.player_foot + game.facing * 50, "melee")
	game.states.quarry.enemies.append(guard)
	game.attack("j")
	check(game.counter_left == 0 and guard.hp == 34 and game.cooldowns.j > 0, "看破到期后斩击恢复普通伤害与冷却")
	game.states.quarry.enemies.clear()
	game.enter_region("quarry")
	game.cooldowns.j = 0.0
	game.attack("j")

func check_limits() -> void:
	game._process(0.22)
	await tap(KEY_J)
	game.menu.show()
	game._process(0.5)
	game.menu.hide()
	game._process(0.21)
	check(game.queued_skill == "" and game.cooldowns.j == 0, "菜单取消待出招，关闭后不自动补刀")
	game.cooldowns.i = 0.0
	game.attack("i")
	await tap(KEY_SPACE)
	check(game.model.action == "dodge" and game.dodge_age == 0 and not game._casting() and is_equal_approx(game.cooldowns.i, 1.2), "闪身取消拉弓并退还半段冷却")
	game.enter_region("quarry")
	var edge: Vector2 = game.Buildings.Catalog.entrance("quarry") + Vector2.UP * 50
	game.player_foot = edge
	game.facing = Vector2.UP
	game.hurt_timer = 0.0
	await tap(KEY_SPACE)
	game._process(0.15)
	check(game.player_foot.y < edge.y and game.player_foot.y > edge.y - 145 and Maps.walkable("quarry", game.player_foot), "无方向键时按朝向闪身，受铸造大殿外墙阻挡")
	check(game.take_enemy_hit(11) == 11, "闪身末段已可受伤")
	check(game.counter_left == 0, "普通闪身不触发反击")
	await tap(KEY_J)
	game.counter_left = 1.0
	game.enter_region("post")
	check(game.counter_left == 0, "过图清除看破")
	check(game.queued_skill == "" and not game.dodge_success and game.dodge_trail.is_empty() and game.dodge_age == game.DODGE_COOLDOWN and game.model.action == "", "旅行清除瞬态，保留武学点数")
	await tap(KEY_SPACE)
	game.counter_left = 1.0
	game._end_round(false)
	check(game.counter_left == 0, "结算清除看破")
	check(game.dodge_trail.is_empty() and game.model.action == "", "结算时清除闪身")
