extends RefCounted
## The scene owns the controls, including the reduced HUD used by arena matches.
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const MartialArts = preload("res://scripts/scenes/fudi_martial_arts.gd")
const Interiors = preload("res://scripts/scenes/fudi_interiors.gd")

const Hotbar = preload("res://scripts/scenes/fudi_hotbar.gd")
var game
var run_button: Button
var modal_shade: ColorRect
var trail: ProgressBar
var companion_badge: Label
var trail_time := 0.0
var sample_time := 0.0
var sample_frames := 0
var slow_seconds := 0

func _init(scene) -> void:
	game = scene

func build_hud() -> void:
	game.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.tip.add_theme_stylebox_override("normal", UI.hud_panel(Color("#102129ef")))
	game.tip.hide()
	game.world_view.add_child(game.tip)
	var header := Control.new()
	header.position = Vector2(16, 14)
	header.size = Vector2(318, 90)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.draw.connect(_draw_scroll.bind(header))
	game.add_child(header)
	game.status = UI.label("", 20, Color("#f5d690"))
	game.status.position = Vector2(34, 19)
	if game.arena.active:
		game.status.size.x = 147
		game.status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	game.add_child(game.status)
	game.bag = UI.label("", 13, Color("#cde2ce"))
	game.bag.position = Vector2(186 if game.arena.active else 151, 24)
	game.bag.size = Vector2(133 if game.arena.active else 170, 20)
	game.bag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	game.add_child(game.bag)
	game.health_label = UI.label("", 15, Color("#ffd7b7"))
	game.health_label.position = Vector2(34, 48)
	game.add_child(game.health_label)
	game.mana_label = UI.label("", 15, Color("#96d8ed"))
	game.mana_label.position = Vector2(34, 72)
	game.add_child(game.mana_label)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#091821")
	track.set_corner_radius_all(3)
	trail = _bar(track, Color("#fff2c5"), 55)
	game.health_bar = _bar(StyleBoxEmpty.new(), Color("#da6350"), 55)
	game.mana_bar = _bar(track, Color("#4ab8d3"), 79)
	game.skills = Hotbar.new(game)
	game.add_child(game.skills)
	var x := 826.0
	for resource: String in Catalog.SUPPLY_LABELS:
		var button := Button.new()
		button.flat = true
		button.z_index = 5
		button.focus_mode = Control.FOCUS_NONE
		button.size = Vector2(50, 67)
		button.position = Vector2(x, 641)
		button.tooltip_text = "使用一份%s补给（优先使用恢复量较少的）" % Catalog.SUPPLY_LABELS[resource]
		button.pressed.connect(func() -> void: game.supplies.use_quick(resource))
		game.add_child(button)
		game.potion_buttons[resource] = button
		x += 60
	game.hud_actions = HBoxContainer.new()
	game.hud_actions.position = Vector2(1048, 171)
	game.hud_actions.add_theme_constant_override("separation", 4)
	game.add_child(game.hud_actions)
	game.menu_button = UI.button("菜单 Esc", toggle_menu)
	_nav_button(game.menu_button, 13)
	game.hud_actions.add_child(game.menu_button)
	game.add_child(game.minimap)
	game.hint = UI.label("", 15, Color("#e7d9aa"))
	game.hint.position = Vector2(16, 660)
	game.hint.size = Vector2(306, 36)
	game.hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game.hint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.hint.add_theme_stylebox_override("normal", Hotbar.panel(Rect2(162, 36, 154, 18), 14))
	_build_run_button()
	game.hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	game.add_child(game.hint)
	# The exploration fog is above all world sprites. Keep the floating HUD above it.
	for item: Control in [header, game.status, game.bag, game.health_label, game.mana_label, trail, game.health_bar, game.mana_bar, game.skills, game.hud_actions, game.hint, game.tip]:
		item.z_index = 5
	if game.arena.active: return
	companion_badge = UI.label("", 15, Color("#f9dfa6"))
	companion_badge.position = Vector2(16, 110)
	companion_badge.z_index = 5
	companion_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_skin := UI.hud_panel(Color("#0d2930e3"))
	badge_skin.border_color = Color("#af9669")
	badge_skin.set_corner_radius_all(15)
	badge_skin.content_margin_top = 4
	badge_skin.content_margin_bottom = 4
	companion_badge.add_theme_stylebox_override("normal", badge_skin)
	companion_badge.hide()
	game.add_child(companion_badge)
	var layer := CanvasLayer.new()
	layer.layer = 100
	game.add_child(layer)
	modal_shade = ColorRect.new()
	modal_shade.color = Color(0.01, 0.03, 0.04, 0.65)
	modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(modal_shade)
	game.outcome = PanelContainer.new()
	game.outcome.position = Vector2(360, 210)
	game.outcome.size = Vector2(560, 300)
	game.outcome.add_theme_stylebox_override("panel", UI.panel(Color("#142b38")))
	layer.add_child(game.outcome)
	var end_layout := VBoxContainer.new()
	end_layout.add_theme_constant_override("separation", 12)
	game.outcome.add_child(end_layout)
	game.result = UI.label("", 21, Color("#f4daa0"))
	game.result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_layout.add_child(game.result)
	game.continue_button = UI.button("继续自由探索", game.resume_exploration)
	end_layout.add_child(game.continue_button)
	game.recover_button = UI.button("重整再战 · 回到本区休息点", game.recover_from_defeat)
	end_layout.add_child(game.recover_button)
	end_layout.add_child(UI.button("重新开始一轮", game.request_restart))
	end_layout.add_child(UI.button("保存并返回游戏选择", game.leave_expedition))
	game.outcome.hide()
	game.dialogue = PanelContainer.new()
	game.dialogue.position = Vector2(210, 250)
	game.dialogue.size = Vector2(860, 280)
	game.dialogue.add_theme_stylebox_override("panel", UI.panel(Color("#142e35")))
	layer.add_child(game.dialogue)
	var talk_layout := VBoxContainer.new()
	talk_layout.add_theme_constant_override("separation", 18)
	game.dialogue.add_child(talk_layout)
	game.dialogue_text = UI.label("", 22, Color("#f0dfb5"))
	game.dialogue_text.custom_minimum_size = Vector2(810, 160)
	game.dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talk_layout.add_child(game.dialogue_text)
	talk_layout.add_child(UI.button("收起记录  E / Esc", func() -> void: game.dialogue.hide()))
	game.play_button = UI.button("休息点小游戏   F", game.camp_games.open)
	var camp_row := HBoxContainer.new()
	talk_layout.add_child(camp_row)
	camp_row.add_child(game.play_button)
	game.companion.build(camp_row, game.dialogue_text)
	camp_row.hide()
	game.play_button.hide()
	game.dialogue.hidden.connect(camp_row.hide)
	game.dialogue.hidden.connect(game.companion.description.hide)
	game.dialogue.hidden.connect(game.play_button.hide)
	game.dialogue.hide()
	game.journal = PanelContainer.new()
	game.journal.position = Vector2(180, 100)
	game.journal.size = Vector2(920, 520)
	game.journal.add_theme_stylebox_override("panel", UI.panel())
	layer.add_child(game.journal)
	var book_layout := VBoxContainer.new()
	game.journal.add_child(book_layout)
	book_layout.add_child(UI.button("继续探索  B / Esc", func() -> void: game.journal.hide()))
	game.journal.hide()
	game.menu = Control.new()
	game.menu.name = "ExplorationMenu"
	game.menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(game.menu)
	var menu_shade := ColorRect.new()
	menu_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_shade.color = Color(0.01, 0.03, 0.04, 0.65)
	game.menu.add_child(menu_shade)
	var menu_panel := PanelContainer.new()
	menu_panel.position = Vector2(850, 27)
	menu_panel.custom_minimum_size = Vector2(398, 460)
	menu_panel.add_theme_stylebox_override("panel", UI.panel())
	game.menu.add_child(menu_panel)
	var menu_layout := VBoxContainer.new()
	menu_layout.add_theme_constant_override("separation", 8)
	menu_panel.add_child(menu_layout)
	menu_layout.add_child(UI.label("探索菜单", 24, Color("#f4daa0")))
	game.menu_info = UI.label("", 16)
	game.menu_info.custom_minimum_size.x = 355
	game.menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_layout.add_child(game.menu_info)
	game.menu_actions = VBoxContainer.new()
	game.menu_actions.add_theme_constant_override("separation", 5)
	menu_layout.add_child(game.menu_actions)
	game.menu_actions.add_child(UI.button("继续探索  Esc", close_menu))
	game.menu_actions.add_child(UI.button("保存探索进度", func() -> void: game.persistence.save_now()))
	game.graphics_button = UI.button("画面性能：标准", func() -> void: set_smooth_graphics(not game.smooth_graphics))
	game.menu_actions.add_child(game.graphics_button)
	var bindings := UI.label(_bindings(), 15, Color("#9eb8b0"))
	bindings.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bindings.custom_minimum_size.x = 355
	game.mouse_button = UI.button("鼠标辅助出招：关", func() -> void:
		game.mouse_combat = not game.mouse_combat
		game.mouse_button.text = "鼠标辅助出招：开 · 指针瞄准" if game.mouse_combat else "鼠标辅助出招：关"
		bindings.text = _bindings()
		game.skills.queue_redraw())
	game.menu_actions.add_child(game.mouse_button)
	game.menu_actions.add_child(UI.button("重新开始一轮…", game.request_restart))
	menu_layout.add_child(bindings)
	game.menu.hide()
	game.hard_mode_check = CheckBox.new()
	game.hard_mode_check.text = "开启险境试炼（天气陷阱 · 首领生命 ×1.25 · 异变箱与灵晶收益提升）"
	game.restart_confirm = UI.confirm("重新开始福地", "确认重新开始", "保留进度", game.hard_mode_check)
	game.restart_confirm.dialog_text = "将清空当前福地的装备、武学、主线、委托和地图进度。\n确认重新开始？"
	game.restart_confirm.confirmed.connect(game.restart)
	layer.add_child(game.restart_confirm)
	game.unsaved_confirm = UI.confirm("福地进度未保存", "确认离开", "留在福地")
	game.unsaved_confirm.confirmed.connect(func() -> void:
		game.unsaved_confirm.hide()
		game.finish_leaving(game.unsaved_action))
	layer.add_child(game.unsaved_confirm)
	game.menu.visibility_changed.connect(func() -> void:
		if game.menu.visible:
			bindings.text = _bindings()
			UI.unfold(menu_panel)
			game.sound_requested.emit("ui_scroll"))
	var update_shade := func() -> void: modal_shade.visible = game.outcome.visible or game.dialogue.visible or game.journal.visible
	for panel: Control in [game.outcome, game.dialogue, game.journal]:
		panel.visibility_changed.connect(update_shade)
		panel.visibility_changed.connect(UI.unfold.bind(panel))
	update_shade.call()

func _bindings() -> String:
	return "WASD 移动 · Shift 跑 · E 交互 · V 学武换位\n%s\n1 / 2 快捷补给 · M 地图 · B 行囊 · C 装备" % game.skills.text

func _bar(track: StyleBox, color: Color, y: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = Vector2(150, y)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.border_width_top = 2
	fill.border_color = color.lightened(0.42)
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	game.add_child(bar)
	bar.size = Vector2(164, 11)
	return bar

func _draw_scroll(header: Control) -> void:
	header.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header.draw_texture_rect_region(Hotbar.SKIN, Rect2(Vector2.ZERO, header.size), Rect2(0, 0, 159, 45))

func _build_run_button() -> void:
	run_button = Button.new()
	run_button.name = "RunToggle"
	run_button.z_index = 5
	run_button.focus_mode = Control.FOCUS_NONE
	run_button.toggle_mode = true
	run_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	run_button.position = Vector2(1125, 648)
	run_button.size = Vector2(136, 50)
	run_button.text = "步行"
	run_button.tooltip_text = "点击切换常跑或步行，按住 Shift 临时奔跑"
	run_button.add_theme_font_size_override("font_size", 18)
	run_button.add_theme_color_override("font_color", Color("#ffe4a0"))
	run_button.add_theme_color_override("font_pressed_color", Color("#9bffe1"))
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var skin := Hotbar.panel(Rect2(70 if state.ends_with("pressed") else 0, 47, 68, 25))
		skin.content_margin_left = 36
		run_button.add_theme_stylebox_override(state, skin)
	run_button.toggled.connect(func(on: bool) -> void:
		run_button.text = "奔跑" if on else "步行")
	game.add_child(run_button)

func _nav_button(button: Button, icon: int) -> void:
	button.tooltip_text = button.text
	button.text = button.text.get_slice(" ", button.text.count(" "))
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.icon = Hotbar.icon(icon)
	button.custom_minimum_size = Vector2(51, 38)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_constant_override("h_separation", 1)
	button.add_theme_color_override("font_color", Color("#f5da9f"))
	for state: String in ["normal","hover","pressed"]:
		var skin := Hotbar.panel(Rect2(204 if state == "normal" else 233, 56, 27, 19), 2)
		button.add_theme_stylebox_override(state, skin)

func style_hud_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(104, 36)
	button.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed"]:
		var skin: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
		skin.set_content_margin_all(8)
		button.add_theme_stylebox_override(state, skin)

func register_hud_action(button: Button) -> void:
	button.reparent(game.hud_actions, false)
	_nav_button(button, 10 if button.text.begins_with("地图") else 12)
	button.size = button.custom_minimum_size
	game.hud_actions.move_child(game.menu_button, -1)

func configure_exploration_actions(bar: HBoxContainer) -> void:
	var map_button := bar.get_child(0) as Button
	var exit_button := bar.get_child(1) as Button
	register_hud_action(map_button)
	register_menu_action(exit_button)
	game.menu_exit = exit_button
	bar.hide()
	var journal_button := UI.button("行囊 B", func() -> void:
		if not game._paused() and not game.finished:
			game.open_journal())
	game.hud_actions.add_child(journal_button)
	_nav_button(journal_button, 11)
	game.hud_actions.move_child(game.menu_button, -1)

func register_menu_action(button: Button) -> void:
	var actions := button.pressed.get_connections()
	for action: Dictionary in actions:
		button.pressed.disconnect(action.callable)
	button.pressed.connect(func() -> void:
		if game.persistence != null and game.persistence.blocked and button == game.menu_exit:
			game.leave_expedition()
			return
		close_menu()
		for action: Dictionary in actions:
			action.callable.call())
	button.reparent(game.menu_actions, false)
	button.custom_minimum_size.x = 0
	button.size.x = 0
	if game.menu_exit != null:
		game.menu_actions.move_child(button, game.menu_exit.get_index())

func set_smooth_graphics(enabled: bool) -> void:
	game.smooth_graphics = enabled
	sample_time = 0.0
	sample_frames = 0
	slow_seconds = 0
	game.graphics_button.text = "画面性能：流畅" if enabled else "画面性能：标准"
	game.world_canvas.queue_redraw()

func toggle_menu() -> void:
	if game.menu.visible:
		close_menu()
	elif not game._paused() and not game.finished:
		game.menu_info.text = "%s · %s\n守卫剩余 %d · 见闻 %d / %d\n行囊 %d 份 · 坐标 %d, %d" % [Maps.MAPS[game.region].npc, Maps.MAPS[game.region].chapter, game.states[game.region].enemies.size(), game._visited_total(), Maps.site_total(), inventory_total(), int(game.player_foot.x), int(game.player_foot.y)]
		game.menu.show()
		if game.persistence != null:
			game.persistence.save_now()
		game.model.update_movement(Vector2.ZERO, 0)

func close_menu() -> void:
	if game.persistence != null and game.persistence.blocked: return
	game.menu.hide()
	game.menu_button.release_focus()

func finish_hint(flag: int) -> void:
	if game.hints_seen & flag: return
	game.hints_seen |= flag
	if flag == game.Hint.EVADE: game.evade_hint_left = 5.0
	game.tip.hide()
	game.persistence.request_save()

func draw_gear_hint() -> void:
	if not game.gear_hint: return
	var button: Button = game.equipment.entry_button
	var gold := Color("#ffdb82")
	gold.a = 0.65 + 0.35 * sin(game.hint_age * 3.0)
	button.draw_rect(Rect2(Vector2.ZERO, button.size).grow(2), gold, false, 3)

func tick_hints(delta: float) -> void:
	if not game.smooth_graphics and not game.arena.active:
		sample_time += delta
		sample_frames += 1
		if sample_time >= 1.0:
			slow_seconds = slow_seconds + 1 if sample_frames / sample_time < 55.0 else 0
			sample_frames = 0
			sample_time = 0.0
			game.graphics_button.text = "画面性能：标准 · 建议流畅" if slow_seconds >= 3 else "画面性能：标准"
	trail_time = maxf(0.0, trail_time - delta)
	if trail_time <= 0:
		trail.value = move_toward(trail.value, game.health, 65 * delta)
	game.hint_age += delta
	if game.region == "grove" and not game.hints_seen & game.Hint.STOVE: game.stove_wait += delta
	if game.gear_hint: game.equipment.entry_button.queue_redraw()
	game.evade_hint_left = maxf(0.0, game.evade_hint_left - delta)
	var center := Vector2(game.ARENA.size.x / 2, game.ARENA.size.y - 134)
	if game.evade_hint_left > 0:
		game.tip.text = "空格闪身避击可触发看破反击，回复法力并强化斩击"
	elif not game.hints_seen & game.Hint.STOVE and game.region == "grove" and game.stove_wait >= 20:
		game.tip.text = "旧灶台按 E，选「接取主线」"
	elif not game.hints_seen & game.Hint.ARTS and game.hint_age < 7 and MartialArts.points(game._visited_total(), game.cooldowns.size()) > 0:
		game.tip.text = "已有武学点，按 V 学习新招"
	else:
		game.tip.hide()
		return
	game.tip.reset_size()
	game.tip.position = (center - game.tip.size * 0.5).round()
	game.tip.show()

func end_round(won: bool, restoring: bool = false) -> void:
	game.tip.hide()
	game._clear_combo()
	game.model.reset_strike()
	game.sound_requested.emit("victory" if won else "defeat")
	game.finished = true
	game.gate_boost_left = 0.0
	if won:
		game.result.text = victory_report()
	else:
		if not restoring: game.injuries += 1
		game.result.text = "重伤撤回 · 重整消耗 %d 灵晶\n恢复 60 生命、全部法力，获得 2 秒保护\n本区存活首领与未完成的守卫战重置" % mini(2, game.inventory.crystal)
	game.continue_button.visible = won
	game.recover_button.visible = not won
	game._refresh_ui()
	game.outcome.show()
	if game.persistence != null: game.persistence.request_save()

func victory_report() -> String:
	var seconds := floori(game.get_node("Weather").elapsed)
	var events: Dictionary = game.field_events.state
	var completed: int = game.routes.state.values().count(3)
	completed += int(events.runes == 4) + int(events.rescue == 2) + int(events.fires == 0) + int(events.braziers == 7)
	for id: String in Interiors.STEPS:
		if game.interiors.state[id] == Interiors.STEPS[id].size(): completed += 1
	var broken := 0
	for state: Dictionary in game.states.values():
		var mask: int = state.broken_pots
		while mask:
			broken += 1
			mask &= mask - 1
	# Worn pieces stay in inventory. Only dismantling and fusion donors reduce the total.
	var gear: int = game.consumed_gear
	for item: String in game.inventory:
		if Loot.ITEMS.has(item): gear += game.inventory[item]
	return "十域已肃清 · %s\n探索 %02d:%02d:%02d  ·  重伤 %d 次  ·  主线 %d / 30\n地方玩法 %d / %d  ·  打碎陶罐 %d  ·  收集装备 %d" % [
		"险境试炼" if game.hard_mode else "战斗目标完成", seconds / 3600, seconds / 60 % 60, seconds % 60,
		game.injuries, clampi(game.main_quest.step, 0, 30), completed, 6 + Interiors.STEPS.size(), broken, gear]

func inventory_total() -> int:
	var count := 0
	for amount: int in game.inventory.values():
		count += amount
	return count

func refresh_companion() -> void:
	var ally = game.companion
	companion_badge.visible = not ally.active.is_empty()
	if game.supplies != null:
		game.supplies.status.position.y = 146 if companion_badge.visible else 108
	if not companion_badge.visible: return
	var info: String
	match ally.active:
		"cat": info = "寻宝拾取"
		"ye-ting": info = "药花就绪" if ally.flower != Vector2.INF else "药花 %ds" % ceili(ally.heal_left)
		"luo-zhu": info = "破防追击"
		"cen-chi": info = "视野+25% 标宝"
	var text := "%s · %s" % [ally.OPTIONS[ally.active][0], info]
	if text != companion_badge.text:
		companion_badge.text = text
		companion_badge.reset_size()

func refresh_ui() -> void:
	game.status.text = Catalog.REGIONS[game.region].name
	game.health_label.text = "生命 %d / 100" % game.health
	if game.health < game.health_bar.value: trail_time = 0.22
	if game.health >= trail.value or game.finished: trail.value = game.health
	game.health_bar.value = game.health
	game.mana_label.text = "法力 %d / %d" % [floori(game.mana), game.MAX_MANA]
	game.mana_bar.value = game.mana
	if game.supplies != null:
		game.supplies.refresh_status()
		for resource: String in game.potion_buttons:
			var count: int = game.supplies.quick_count(resource)
			var button: Button = game.potion_buttons[resource]
			button.accessibility_name = "%s ×%d" % ["1 回血" if resource == "health" else "2 回蓝", count]
			button.disabled = game.finished or count == 0 or not game.supplies.needs_recovery(resource)
	var fill := game.health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color("#f23536").lerp(Color("#ffae77"), 0.5 + 0.5 * sin(game.hint_age * 6.0)) if game.health <= 30 else Color("#da6350")
	game.skills.queue_redraw()
	if game.arena.active: return
	refresh_companion()
	game.focus = game.interaction_target()
	if game.boss_room.active:
		game.status.text = game.Bosses.Catalog.EPITHETS[game.boss_room.id]
		game.hint.text = "南侧传送门   ·   E 返回" + str(Catalog.REGIONS[game.region].name)
		return
	var visited: int = game.states[game.region].visited.count(true)
	if not game.focus.is_empty() and game.focus.kind == "rest":
		game.hint.text = ("E 后按 F" if game.mouse_combat else "F") + " 小游戏   ·   B 修补休息点"
	elif not game.focus.is_empty() and game.focus.kind == "site":
		game.hint.text = "B 委托   ·   追踪与回看"
	elif visited == 3:
		game.hint.text = "本地见闻已齐   ·   M 查看地图"
	else:
		game.hint.text = "本地见闻 %d / 3   ·   M 地图" % visited
	if game.book != null: game.book.update_tracking()
