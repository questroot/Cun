extends "res://scripts/tests/fudi_progress_smoke.gd"

const START := Vector2(1220, 1670)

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
	game.get_node("Weather").tick(80)
	await check_poses()
	await check_counter()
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
	var enemy: Dictionary = game.Guards.create(START + Vector2(78, 0), "melee")
	game.states.grove.enemies.assign([enemy])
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
	check(game.player_ailments.is_empty() and game.enemy_feedback.splatters.is_empty() and game.equipment.effects.shield_points == 5, "不受灼烧，不溅血，不消耗护盾")
	game.equipment.effects.shield_points = 0
	var paused: Vector2 = game.player_foot
	game.menu.show()
	game._process(1.2)
	game.menu.hide()
	check(game.player_foot == paused and game.dodge_age == 0.04 and game.model.frame == 1, "菜单冻结闪避位移、姿势和免伤窗")
	game._process(0.05)
	check(game.dodge_trail.size() >= 3 and game.take_enemy_hit(10) == 0, "拖影随实际位移生成，连续来袭仍免伤")
	await capture("dodge")
	await tap(KEY_J)
	check(game.slash_queued and enemy.hp == 60, "闪身中提前按 J 不立即判伤")
	hold(KEY_A, true)
	game._process(0.10)
	hold(KEY_A, false)
	check(game.player_foot.distance_to(START + Vector2.RIGHT * 156) < 0.01 and game.facing == Vector2.LEFT, "固定距离，收势时可转向反击")
	check(game.slash_step == 0 and not game.slash_queued and enemy.hp == 34, "只在收势后出一刀")
	await tap(KEY_SPACE)
	check(game.model.action == "j", "闪避冷却不得重复施放")
	await tap(KEY_J)
	check(not game.slash_queued, "过早按键不会储存下一刀")
	var force: float = game.enemy_feedback.hitstop
	for step in [1, 2]:
		game._process(0.22)
		await tap(KEY_J)
		await tap(KEY_J)
		check(game.slash_queued and game.slash_step == step - 1, "冷却末段可缓存一刀 %d" % step)
		game._process(0.11)
		check(game.slash_step == step and not game.slash_queued and enemy.hp == maxi(0, 60 - (step+1)*26), "预输入连斩不重复判伤 %d" % step)
		check(game.enemy_feedback.hitstop > force and game.enemy_feedback.finishing == (step == 2), "连招逐段加重，仅末段触发交叉冲击 %d" % step)
		force = game.enemy_feedback.hitstop
	await capture("finisher")
	game._process(1.0)
	check(game.attack("j") and game.slash_step == 0 and game.enemy_feedback.hitstop == 0, "连击超时重置，空挥不顿帧")

func check_limits() -> void:
	game._process(0.22)
	await tap(KEY_J)
	game.menu.show()
	game._process(0.5)
	game.menu.hide()
	game._process(0.21)
	check(not game.slash_queued and game.cooldowns.j == 0, "菜单取消待出招，关闭后不自动补刀")
	game.cooldowns.i = 0.0
	game.attack("i")
	await tap(KEY_SPACE)
	check(game.model.action == "i" and game.dodge_age == game.DODGE_COOLDOWN, "闪身不能跳过蓄力")
	game.enter_region("grove")
	var edge := START + Vector2.UP * 60
	game.player_foot = edge
	game.facing = Vector2.UP
	game.hurt_timer = 0.0
	await tap(KEY_SPACE)
	game._process(0.15)
	check(game.player_foot.y < edge.y and game.player_foot.y > edge.y - 145 and Maps.walkable("grove", game.player_foot), "无方向键时按朝向闪身，受路沿阻挡")
	check(game.take_enemy_hit(11) == 11, "闪身末段已可受伤")
	await tap(KEY_J)
	game.enter_region("post")
	check(not game.slash_queued and not game.dodge_success and game.dodge_trail.is_empty() and game.dodge_age == game.DODGE_COOLDOWN and game.model.action == "", "旅行清除瞬态，保留武学点数")
	await tap(KEY_SPACE)
	game._end_round(false)
	check(game.dodge_trail.is_empty() and game.model.action == "", "结算时清除闪身")
