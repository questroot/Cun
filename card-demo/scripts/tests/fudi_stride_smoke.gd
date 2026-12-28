extends "res://scripts/tests/fudi_progress_smoke.gd"

const ORIGIN := Vector2(2300, 900)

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
	game.states.quarry.enemies.clear()
	game.pots.targets.clear()
	game.mouse_combat = false
	reset_position()
	await check_stride()
	reset_position()
	await check_buffer()
	reset_position()
	check_targets()
	reset_position()
	await check_contacts()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

func reset_position() -> void:
	game.player_foot = ORIGIN
	game.facing = Vector2.RIGHT
	game._reset_arrival()

func check_stride() -> void:
	var button: Button = game.hud.run_button
	check(button.is_visible_in_tree() and not button.button_pressed and button.text == "步行", "常跑按钮默认步行")
	hold(KEY_D, true)
	game._process(0.1)
	check(game.player_foot.distance_to(ORIGIN + Vector2(26, 0)) < 0.01 and game.model.walking and not game.model.running, "步行 260 像素每秒")
	hold(KEY_SHIFT, true)
	var start: Vector2 = game.player_foot
	game._process(0.1)
	check(absf(game.player_foot.x - start.x - 40.3) < 0.01 and not button.button_pressed, "Shift 临时奔跑 403 像素每秒")
	check(game.model.running and game.model.texture == game.model.motion_art and game.model.frame_coords.y in range(7, 15), "奔跑时使用独立前倾疾跑帧")
	hold(KEY_SHIFT, false)
	start = game.player_foot
	game._process(0.1)
	check(absf(game.player_foot.x - start.x - 26.0) < 0.01 and not game.model.running, "松开 Shift 恢复步行")
	hold(KEY_D, false)
	await click(button)
	check(button.button_pressed and button.text == "奔跑", "真实点击开启常跑")
	hold(KEY_D, true)
	start = game.player_foot
	game._process(0.1)
	check(absf(game.player_foot.x - start.x - 40.3) < 0.01 and game.model.running, "不按 Shift 也能持续奔跑")
	hold(KEY_D, false)
	await capture("run_button")
	hold(KEY_D, true)
	hold(KEY_SHIFT, true)
	hold(KEY_W, true)
	start = game.player_foot
	game._process(0.1)
	var step: Vector2 = game.player_foot - start
	check(absf(step.length() - 40.3) < 0.01 and absf(step.x + step.y) < 0.01, "常跑和 Shift 不叠加，斜向速度归一")
	hold(KEY_SHIFT, false)
	hold(KEY_W, false)
	await tap(KEY_SPACE)
	start = game.player_foot
	game._process(0.2)
	check(absf(game.player_foot.x - start.x - 156.0) < 0.01 and not game.model.running, "奔跑不延长闪身")
	hold(KEY_D, false)
	start = game.player_foot
	game._process(0.1)
	check(game.player_foot == start and not game.model.running and button.button_pressed, "停步时保留常跑开关")
	await click(button)
	check(not button.button_pressed and button.text == "步行", "再次点击切回步行")

func check_buffer() -> void:
	game.cooldowns.k = 0.2
	await tap(KEY_K)
	check(game.queued_skill == "", "超过预输入窗口的技能不排队")
	game.cooldowns.k = 0.1
	game.mana = 0
	await tap(KEY_K)
	check(game.queued_skill == "", "法力不足不排队")
	game.mana = 100
	await tap(KEY_K)
	check(game.queued_skill == "k" and game.projectiles.is_empty(), "冷却末段按键缓存技能")
	game.cooldowns.l = 0.1
	await tap(KEY_L)
	check(game.queued_skill == "l", "只保留最后一次预输入")
	game._request_attack("k", Vector2.UP)
	game._process(0.11)
	check(game.queued_skill == "" and game.projectiles.size() == 1 and game.projectiles[0].velocity == Vector2.UP * 620, "冷却完成按记忆方向发射一次")
	game.cooldowns.l = 0.1
	await tap(KEY_L)
	check(game.queued_skill == "l", "暂停前已缓存下一击")
	game.menu.show()
	game._process(0.3)
	game.menu.hide()
	check(game.cooldowns.l == 0.1 and game.queued_skill == "", "暂停冻结冷却并清空预输入")
	game._process(0.11)
	check(game.cooldowns.l == 0 and game.projectiles.size() == 1, "恢复游戏不补放旧技能")

func check_targets() -> void:
	var near: Dictionary = game.Guards.create(ORIGIN + Vector2(80, 40), "melee")
	var far: Dictionary = game.Guards.create(ORIGIN + Vector2(320, 0), "melee")
	var behind: Dictionary = game.Guards.create(ORIGIN - Vector2(20, 0), "melee")
	var dead: Dictionary = game.Guards.create(ORIGIN + Vector2(40, 0), "melee")
	dead.hp = 0
	game.states.quarry.enemies.assign([far, dead, behind, near])
	check(game.combat.spell_target(Vector2.RIGHT, 500, 240) == near.position, "键盘选择前方最近活敌")
	game.mouse_combat = true
	check(game.combat.spell_target(Vector2.RIGHT, 500, 240) == far.position, "鼠标优先准星方向的敌人")
	check(game.combat.spell_target(Vector2.RIGHT, 200, 240) == near.position, "鼠标不会锁定射程外的敌人")
	near.position = ORIGIN + Vector2(30, 60)
	check(game.combat.spell_target(Vector2.RIGHT, 200, 240) == ORIGIN + Vector2(240, 0), "准星扇区外不吸附，空放按瞄向落地")
	game.mouse_combat = false
	game.states.quarry.enemies.assign([near, far])
	game.cooldowns.o = 0.0
	check(game.attack("o") and game.effects[-1].position == near.position, "引雷诀按实际目标锁定落点")
	game.states.quarry.enemies.clear()

func check_contacts() -> void:
	var feedback = game.enemy_feedback
	await tap(KEY_J)
	check(feedback.hitstop == 0 and feedback.kick_left == 0, "空挥不震屏、不顿帧")
	reset_position()
	var foe: Dictionary = game.Guards.create(ORIGIN + Vector2(88, 0), "melee")
	foe.hp = 200
	foe.max_hp = 200
	game.states.quarry.enemies.assign([foe])
	game.cooldowns.j = 0.0
	await tap(KEY_J)
	check(game.player_foot == ORIGIN + Vector2(14, 0) and foe.hp == 174, "首斩垫步 14 并命中一次")
	check(feedback.contact == foe.position - Vector2(0, 34) and feedback.impulse.x > 0 and feedback.kick_left > 0, "震动方向与命中点对齐")
	check(feedback.numbers.size() == 1 and feedback.numbers[0].text == "26" and feedback.splatters.size() == 1, "受击显示伤害数字和溅血")
	var light: float = feedback.impulse.length()
	var pause: float = feedback.hitstop
	check(feedback.tick(0.01) == 0 and feedback.splatters[0].age == 0, "命中顿帧同步冻结粒子")
	for i in 2:
		game.cooldowns.j = 0.0
		await tap(KEY_J)
	check(foe.hp == 106 and game.player_foot == ORIGIN + Vector2(54, 0), "二、三段逐次推进并加重伤害")
	check(feedback.finishing and feedback.impulse.length() > light and feedback.hitstop > pause and feedback.hitstop <= 0.095, "终结斩加强震动和顿帧且有上限")
	await capture("stride_hit")
