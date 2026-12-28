extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	await check_view()
	await open_game()
	await check_combat()
	await check_controls()
	await open_game()
	check_synergies()
	current_scene.free()
	current_scene = null
	await create_timer(0.25).timeout
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check_view() -> void:
	var screen := Rect2(0, 0, 1280, 720)
	check(game.world_view.get_global_rect() == screen and game.visible_world().size == Vector2(1600, 900), "全窗口地图精确覆盖 1280×720")
	for id: String in Maps.IDS:
		game.enter_region(id)
		var extent: Vector2 = Maps.MAPS[id].size
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			game.player_foot = extent * corner
			game._update_camera()
			var view: Rect2 = game.visible_world()
			check(view.position == (extent - view.size) * corner and game.world_to_screen(game.player_foot) == screen.size * corner, id + " 边界投影 " + str(corner))
	game.enter_region("grove")
	game.player_foot = Maps.MAPS.grove.spawn * Maps.MAPS.grove.size
	game._update_camera()
	game._refresh_ui()
	check(game.focus.kind == "rest" and game.player_foot.distance_to(game.arena.MONUMENT) == 176.0, "灶街出生点聚焦休息点，演武碑在提示边界之外")
	game.player_foot = game.arena.MONUMENT
	game._refresh_ui()
	check(game.focus.kind == "arena", "碑前只保留演武交互")
	var bosses = game.get_node("Bosses")
	for id: String in game.arena.PAIRS["林与刃"]: bosses.bosses[id].hp = 0
	game.arena.open()
	game.arena.start("林与刃")
	var fight = game.arena.match_game
	fight.set_process(false)
	fight.bosses.refresh()
	await frames()
	var top: Rect2 = fight.bosses.meter.get_global_rect()
	var second: Rect2 = fight.bosses.second_meter.get_global_rect()
	check(fight.bosses.second_meter.is_visible_in_tree() and not top.intersects(second) and not fight.clock.get_global_rect().intersects(top), "双首领血条与计时区分离")
	check(screen.encloses(second) and not fight.skills.get_global_rect().intersects(second), "双首领预警与技能栏均在视口内且不重叠")
	await capture("overhaul_duo")
	game.arena.finish(false)
	await frames()

const FIELD := Vector2(1220, 1670)

func field_setup() -> void:
	game.enter_region("kilnwood")
	game.player_foot = FIELD
	game.model.position = FIELD
	game.facing = Vector2.RIGHT
	game.states.kilnwood.enemies.clear()
	game.mana = 100.0
	for kind in game.ATTACKS: game.cooldowns[kind] = 0.0
	game._update_camera()

func check_combat() -> void:
	field_setup()
	var group: Array = game.states.kilnwood.enemies
	for x in [82, 96]:
		var guard: Dictionary = game.Guards.create(FIELD + Vector2(x, 0), "melee")
		guard.hp = 300
		guard.max_hp = 300
		group.append(guard)
	game.mana = 40.0
	for i in 3:
		game.cooldowns.j = 0.0
		game.attack("j")
		check(game.player_foot == FIELD + Vector2([14, 30, 54][i], 0) and group[0].hp == [274, 245, 206][i] and group[1].hp == group[0].hp, "连斩段伤与垫步 " + str(i + 1))
	check(game.mana == 48.0, "重斩命中多人只回一次蓝")
	group.clear()
	for i in 3:
		game.cooldowns.j = 0.0
		game.attack("j")
	check(game.mana == 48.0, "重斩空挥不回蓝")
	game.enter_region("grove")
	game.boss_room.enter("H02")
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	game.player_foot = boss.position - Vector2(92, 0)
	game.facing = Vector2.RIGHT
	for i in 3:
		var poise: int = boss.poise
		game.cooldowns.j = 0.0
		game.attack("j")
		check(boss.poise == poise - (16 if i == 2 else 8), "战场实战第三斩双倍削韧 " + str(i + 1))
	game.boss_room.leave()
	for kind in ["i", "o", "p"]:
		field_setup()
		game.attack(kind)
		game.combat.dodge()
		check(game.effects.is_empty() and game.projectiles.is_empty() and game.dodge_age == 0.0, "未出手取消 " + kind)
		check(game.mana == 100.0 - game.ATTACKS[kind].mana * 0.5 and is_equal_approx(game.cooldowns[kind], game.ATTACKS[kind].cooldown * 0.5), "返实际耗蓝与冷却各半 " + kind)
		field_setup()
		game.attack(kind)
		game.combat.tick_attacks(0.0, {"i": 0.13, "o": 0.25, "p": 0.95}[kind])
		game.combat.dodge()
		check(game.effects.size() == 1 and game.cooldowns[kind] == game.ATTACKS[kind].cooldown and game.mana == 100 - game.ATTACKS[kind].mana, "箭矢、落雷或飞龙出手后闪避不退款 " + kind)
	field_setup()
	game.hurt_timer = 0.0
	await tap(KEY_SPACE)
	game.take_enemy_hit(5)
	check(game.combat.perfect_left == 0.08 and is_equal_approx(game.combat.enemy_delta(0.1), 0.04) and Engine.time_scale == 1.0, "看破仅放缓前 80ms 敌方动作")
	game.menu.show()
	game._process(0.3)
	game.menu.hide()
	check(game.combat.perfect_left == 0.08, "暂停冻结金芒")
	await capture("overhaul_dodge")
	game._process(0.08)
	check(game.combat.perfect_left == 0.0 and game.dodge_age == 0.08, "80ms 后敌方恢复，玩家正常计时")

func check_controls() -> void:
	for mouse in [false, true]:
		game.mouse_combat = mouse
		var keys := [KEY_Q, KEY_R, KEY_F, KEY_3, KEY_4, KEY_5] if mouse else [KEY_K, KEY_L, KEY_U, KEY_I, KEY_O, KEY_P]
		for i in keys.size():
			field_setup()
			await tap(keys[i])
			var kind: String = ["k", "l", "u", "i", "o", "p"][i]
			check(game.cooldowns[kind] > 0 and game.effects[-1].kind == kind, "键位切换 " + OS.get_keycode_string(keys[i]))
	field_setup()
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var event := InputEventMouseButton.new()
		event.position = game.world_to_screen(FIELD) + Vector2.DOWN * 100
		event.button_index = button
		event.pressed = true
		game.get_viewport().push_input(event, true)
		event = event.duplicate()
		event.pressed = false
		game.get_viewport().push_input(event, true)
	check(game.cooldowns.j > 0 and game.facing == Vector2.DOWN and game.dodge_age == 0.0, "鼠标左键指向斩击，右键取消后摇")
	game.enter_region("grove")
	game.player_foot = Maps.MAPS.grove.spawn * Maps.MAPS.grove.size
	await tap(KEY_E)
	check(game.dialogue.visible and game.play_button.visible, "篝火旁 E 交互保留小游戏入口")
	await tap(KEY_F)
	check(game.camp_games.visible and game.cooldowns.u == 0, "篝火 F 不误触回旋斩")

func check_synergies() -> void:
	field_setup()
	var fx = game.equipment.effects
	var enemy: Dictionary = game.Guards.create(FIELD + Vector2(90, 32), "melee")
	var other: Dictionary = game.Guards.create(FIELD + Vector2(205, 110), "melee")
	game.states.kilnwood.enemies.assign([enemy, other])
	game.mouse_combat = true
	game.facing = Vector2.UP
	game.attack("i")
	game.facing = Vector2.RIGHT
	game.combat.tick_attacks(0.0, 0.13)
	check(game.projectiles[0].velocity == Vector2.UP * 920.0, "键鼠穿云箭保留起手指向，不随移动改向")
	game.projectiles.clear()
	game.charms.equipped.assign(["ruins", "archive", "post"])
	game.mana = 99
	game.attack("k")
	game._tick_projectiles(0.15)
	check(enemy.hp == 60 and game.mana == 91, "未满蓝时灵弹擦过32像素外的敌人")
	game.cooldowns.k = 0
	game.mana = 100
	game.attack("k")
	game._tick_projectiles(0.15)
	check(enemy.hp == 37 and is_equal_approx(game.mana, 95.2), "满蓝时灵弹判定从28扩至35，实际扣4.8蓝")
	for item: String in game.Loot.SETS.s2.slice(0, 4) + ["w03-prism-saber"]:
		game.inventory[item] = 1
		game.equipment.equip_item(item)
	game.facing = Vector2.RIGHT
	game.combat.dodge()
	game.player_foot = FIELD + Vector2(150, 30)
	game.charms.dash(game, FIELD)
	game.counter_left = 1.0
	var poise: int = game.get_node("Bosses").bosses.H02.poise
	fx.secondary_damage(enemy, 7, "追伤", Color.WHITE)
	fx.secondary_damage(game.get_node("Bosses").bosses.H02, 7, "追伤", Color.WHITE)
	check(enemy.hp == 30 and other.hp == 60 and fx.burns.is_empty() and fx.pending.is_empty(), "派生伤害不触发火环、灼烧或雷链")
	check(game.charms.marks.size() == 1 and game.charms.mirror_ready and game.counter_left == 1.0 and game.get_node("Bosses").bosses.H02.poise == poise, "派生伤害不引爆急递印、不复制、不消耗看破、不削韧")
