extends "res://scripts/tests/fudi_progress_smoke.gd"

# A SubViewport uses the injected mouse position for native drops, independent of the desktop pointer.
var screen := SubViewport.new()

func tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		screen.push_input(event, true)
		await frames(1)

func slot(i: int) -> Vector2:
	return game.skills.global_position + Vector2(30 + i * 60, 30)

func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	screen.push_input(event, true)
	await frames(1)

func drag(from: Vector2, to: Vector2) -> void:
	var hover := InputEventMouseMotion.new()
	hover.position = from
	hover.global_position = from
	screen.push_input(hover, true)
	await mouse(from, true)
	var previous := from
	for point: Vector2 in [from + Vector2(16, 0), to]:
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		motion.relative = point - previous
		motion.screen_relative = motion.relative
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		screen.push_input(motion, true)
		previous = point
		await frames(1)
	await mouse(to, false)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	screen.size = Vector2i(1280, 720)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	current_scene = screen
	game = load("res://scenes/Fudi.tscn").instantiate()
	screen.add_child(game)
	game.set_process(false)
	await frames()
	var bar = game.skills
	var arts = game.martial_arts
	var original: Dictionary = game.persistence.capture()
	check(not bar.text.contains("回旋斩") and bar._get_tooltip(Vector2(210, 30)).is_empty(), "未学武技不出现在技能栏说明和悬停提示")
	for bad: Variant in [[], 1, ["j", "j", "l", "u", "i", "o", "p"], ["j", "k", "l", "u", "i", "o", "bad"]]:
		var data := original.duplicate(true)
		data.skill_order = bad
		check(not game.persistence.valid(data), "拒绝非法槽位 " + str(bad))
	await drag(slot(3), slot(0))
	check(bar.order == bar.DEFAULT_ORDER, "不能从空槽拖出未学武技")
	game.cooldowns.j = 0.27
	await drag(slot(0), slot(1))
	check(bar.order[0] == "k" and bar.order[1] == "j" and bar.text.contains("J 灵弹") and game.cooldowns.j == 0.27, "底栏对调，招式冷却不变")
	await drag(slot(1), slot(6))
	check(bar.order[6] == "j" and bar.binding("j") == "P" and bar._get_tooltip(Vector2(90, 30)).is_empty(), "移入空槽并腾出原位")
	var previous: Array = bar.order.duplicate()
	await drag(slot(6), slot(7))
	await drag(slot(6), Vector2(550, 400))
	check(bar.order == previous, "闪避格及栏外拒收，原位保留")
	await tap(KEY_V)
	check(game.journal.get_global_rect().end.y < bar.global_position.y, "武学页让出完整底栏")
	await click(arts.buttons.u)
	await drag(arts.cards.u.get_global_rect().get_center(), slot(0))
	check(bar.order[0] == "u" and bar.order[3] == "k" and arts.buttons.u.text.contains("按 J"), "从已学卡片拖入占用格，自动交换并刷新提示")
	await drag(slot(0), slot(2))
	check(bar.order[0] == "l" and bar.order[2] == "u" and arts.titles.u.text.begins_with("L"), "武学页打开时底栏也可直接交换")
	if DisplayServer.get_name() != "headless":
		await frames()
		await RenderingServer.frame_post_draw
		var path := "user://fudi_progress_hotbar_drag.png"
		check(screen.get_texture().get_image().save_png(path) == OK, "武学页换位截图")
		print("FUDI_PROGRESS_CAPTURE: " + ProjectSettings.globalize_path(path))
	await tap(KEY_ESCAPE)
	game.equipment.refresh()
	check(game.equipment.stats_label.text.contains("P 26") and game.equipment.synergy_buttons.fire.tooltip_text.contains("L 聚拢"), "装备伤害与联动提示使用新键位")
	check(game.hud._bindings().contains("L 回旋斩") and game.journal_help().contains("P 斩击"), "菜单和行囊说明使用新键位")
	await tap(KEY_L)
	check(game.cooldowns.u > 0 and game.cooldowns.l == 0 and game.mana == 90, "键盘按新位置释放回旋斩")
	game.mouse_combat = true
	await mouse(Vector2(770, 350), true)
	await mouse(Vector2(770, 350), false)
	check(game.cooldowns.l > 0 and bar.text.contains("左键 震荡"), "鼠标左键与技能栏一致")
	await tap(KEY_F)
	check(game.cooldowns.k > 0 and not game.camp_games.visible, "休息点鼠标模式的 F 仍可出招")
	await drag(slot(0), slot(2))
	check(game.effects.size() == 3 and bar.order[0] == "u", "鼠标战斗模式拖动不会误出招")
	game.mouse_combat = false
	var saved: Array = bar.order.duplicate()
	check(game.persistence.save_now(), "保存技能顺序")
	await open_game()
	check(game.skills.order == saved and game.cooldowns.u > 0, "重进福地保留键位和冷却")
	game.boss_room.enter("H02")
	check(game.skills.order == saved, "进入首领房保留配置")
	game.boss_room.leave()
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	boss.hp = 0
	boss.paid = true
	game.player_foot = game.arena.MONUMENT
	game.arena.open()
	game.arena.start("H02")
	var fight = game.arena.match_game
	fight.set_process(false)
	fight.control(KEY_J)
	check(fight.skills.order == saved and fight.cooldowns.u > 0, "演武使用同样键位和独立冷却")
	game.arena.finish(false)
	game.arena.panel.hide()
	original.erase("skill_order")
	game.persistence.apply(original)
	check(game.skills.order == game.skills.DEFAULT_ORDER and game.cooldowns.size() == 3, "旧档沿用原键序，不提前解锁招式")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
