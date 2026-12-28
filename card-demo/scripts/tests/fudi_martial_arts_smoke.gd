extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await frames()
	await open_game()
	if "--verify-relaunch" in OS.get_cmdline_user_args():
		check(game.cooldowns.has_all(["u", "i", "o"]) and game.cooldowns.o > 0, "跨进程保留武学和冷却")
		check(game.model.action == "" and game.projectiles.is_empty() and game.effects.is_empty(), "读档不会重放攻击或重复造成伤害")
	else:
		await learn_moves()
		await check_moves()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)

func learn_moves() -> void:
	var arts = game.martial_arts
	check(not game.attack("i") and game.mana == 100, "未学招式不生效")
	game._refresh_ui()
	var data: Dictionary = game.persistence.capture()
	data.erase("main_step")
	var old: Dictionary = game.persistence.decode_snapshot({"version": 3, "data": Save.encode(data)})
	check(old.main_step == -1 and old.cooldowns.size() == 3, "旧版本保留原招式，主线从未接取开始")
	old.cooldowns.merge({"u": 0, "o": 0})
	check(not game.persistence.valid(old), "存档拒绝超出可学数量的招式")
	await tap(KEY_V)
	check(arts.is_visible_in_tree() and game._paused() and arts.progress.text.contains("可学 1 招"), "V 打开武学并暂停战斗")
	await capture("martial-arts")
	for key: String in arts.buttons:
		check(game.journal.get_global_rect().encloses(arts.buttons[key].get_global_rect()), "学习按钮完整可见 " + key)
	await click(arts.buttons.i)
	check(game.cooldowns.has("i") and arts.buttons.i.disabled and arts.buttons.u.disabled, "可先学穿云箭且仅消耗一次机会")
	arts.learn("u")
	check(not game.cooldowns.has("u"), "次数不足不能多学")
	await tap(KEY_V)
	check(not game.journal.visible and game.skills.text.contains("穿云箭"), "关闭武学后技能栏显示新招")
	for id: String in ["grove", "post"]:
		game.enter_region(id)
		for index in range(3):
			game.player_foot = Maps.site_position(id, index)
			await tap(KEY_E)
			await tap(KEY_E)
		await tap(KEY_B)
		check(game.book.tabs.current_tab == 0 and game.book.craft_buttons.field_bandage.is_visible_in_tree(), "学武后 B 重开物品，可直接制药 " + id)
		await tap(KEY_V)
		check(arts.is_visible_in_tree(), "B 行囊内 V 直达武学 " + id)
		check(arts.progress.text.contains("可学 1 招"), "实地调查获得一次学习机会 " + id)
		await click(arts.buttons.u if id == "grove" else arts.buttons.o)
		await tap(KEY_ESCAPE)
	check(game.cooldowns.size() == 6 and game.skills.get_global_rect() == Rect2(341, 635, 598, 75) and not game.skills.get_global_rect().intersects(game.hint.get_global_rect()), "六招共存且底栏不遮挡提示")
	check(game.persistence.save_now(), "学会三招后正常存档")

func check_moves() -> void:
	game.enter_region("kilnwood")
	game.facing = Vector2.RIGHT
	var start := Vector2(1220, 1670)
	var original: Array = game.states.kilnwood.enemies
	var enemies: Array[Dictionary] = []
	game.states.kilnwood.enemies = enemies
	game.player_foot = start
	var frames_used := {}
	for kind: String in ["j", "j", "j", "k", "l", "u", "i", "o"]:
		game.cooldowns[kind] = 0.0
		game.mana = 100
		check(game.attack(kind) and game.model.action == kind and not frames_used.has(game.model.frame), "起手动作独立 " + kind)
		frames_used[game.model.frame] = true
		game._process(0.31)
	game.player_foot = start
	game.enter_region("kilnwood")
	check(game.model.action == "" and game.effects.is_empty(), "换图清除动作和蓄力")
	game.mana = 9
	game.cooldowns.u = 0
	check(not game.attack("u") and game.mana == 9 and game.cooldowns.u == 0, "法力不足时不耗蓝、不触发冷却")
	game.mana = 100
	# Use three stationary targets on open ground, independent of the local roster and weather.
	game.facing = Vector2.RIGHT
	for offset in [-80, 86, 190]:
		var enemy: Dictionary = game.Guards.create(start + Vector2(offset, 0), "melee")
		enemy.speed = 0
		enemies.append(enemy)
	await tap(KEY_U)
	check(enemies[0].hp == 28 and enemies[1].hp == 28 and enemies[2].hp == 60, "回旋斩同时击中前后，圈外无伤")
	check(game.mana == 90 and not game.attack("u"), "真实 U 按键消耗十点法力，冷却中不能重复释放")
	game._process(0.55)
	enemies[1].hp = 60
	game.cooldowns.i = 0
	await tap(KEY_I)
	game._process(0.09)
	check(game.projectiles.is_empty() and not game.attack("j"), "拉弓时不会提前射箭或被斩击覆盖")
	game._process(0.04)
	check(game.projectiles.size() == 1, "放弦帧生成一支箭")
	game._tick_projectiles(0.09)
	game._tick_projectiles(0.01)
	game._tick_projectiles(0.13)
	check(enemies[1].hp == 24 and enemies[2].hp == 24, "箭穿透两个目标，对同一目标只命中一次")
	game._process(0.55)
	var weather = game.get_node("Weather")
	var sky: String = weather.climates.kilnwood
	weather.climates.kilnwood = "clear"
	game.cooldowns.o = 0
	await tap(KEY_O)
	var target: Vector2 = game.effects[-1].position
	check(target == enemies[1].position and game.model.action == "o", "举手锁定前方最近目标")
	enemies[1].position += Vector2(0, 166)
	game.menu.show()
	game._process(0.5)
	game.menu.hide()
	game._process(0.22)
	check(enemies[2].hp == 24 and game.effects[-1].position == target, "暂停冻结蓄力，雷圈不追踪移动目标")
	var escaped: Dictionary = enemies[1]
	var hit: Dictionary = enemies[2]
	game._process(0.03)
	check(escaped.hp == 24 and hit.hp == 0, "晴天落雷仅伤害落点范围内敌人")
	weather.climates.kilnwood = sky
	escaped.hp = 60
	escaped.position = start + Vector2(220, 0).rotated(deg_to_rad(12))
	game.facing = Vector2.LEFT
	game.cooldowns.i = 0
	await tap(KEY_I)
	game.facing = Vector2.RIGHT
	game._process(0.2)
	game._tick_projectiles(0.27)
	check(escaped.hp == 24, "穿云箭在放弦时按最新朝向吸附12度目标")
	game.cooldowns.i = 0
	check(game.attack("i"), "再次开始拉弓")
	game.states.kilnwood.enemies = original
	game.enter_region("post")
	game._process(0.2)
	check(game.effects.is_empty() and game.projectiles.is_empty() and game.model.action == "", "切图中止蓄力，不在新区域放箭")
	check(game.persistence.save_now(), "战斗后可保存剩余冷却")
