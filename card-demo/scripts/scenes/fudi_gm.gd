extends CanvasLayer
## Round-local developer controls; the player-only MCP bridge cannot use these operations.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const Gems = preload("res://scripts/scenes/fudi_gems.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const SPEEDS := [1.0, 2.0, 3.0, 5.0, 10.0]
const GOLD := Color("#f4daa0")
var game
var multiplier := 1.0
var entry_button: Button
var modal: Control
var panel: PanelContainer
var speed_picker: OptionButton
var map_picker: OptionButton
var quest_picker: OptionButton
var feedback: Label
var progress: Label
var close_button: Button
var travel_button: Button
var complete_button: Button
var complete_all_button: Button
var rough_button: Button
var gems_button: Button
var jeweler_button: Button
var slot_picker: OptionButton
var item_picker: OptionButton
var equipment_button: Button
var restore_button: Button
var gem_count: Label
var item_count: Label

func _ready() -> void:
	game = get_parent()
	layer = 130
	set_meta("cun_play_blocked", true)
	entry_button = UI.button("GM · F8", open)
	entry_button.name = "FudiGMButton"
	entry_button.set_meta("cun_play_blocked", true)
	entry_button.position = Vector2(1076, 28)
	entry_button.size.x = 160
	entry_button.visible = allowed()
	add_child(entry_button)
	_build()
	modal.hide()
	if game.has_method("register_menu_action"):
		game.register_menu_action(entry_button)

func allowed() -> bool:
	return OS.get_environment("CUN_PLAY_TOKEN").length() < 32

func is_open() -> bool:
	return modal != null and modal.visible

func speed_multiplier() -> float:
	return multiplier if allowed() else 1.0

func _picker(row: Container) -> OptionButton:
	var picker := OptionButton.new()
	picker.custom_minimum_size.y = 42
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.add_theme_font_size_override("font_size", 18)
	picker.add_theme_stylebox_override("normal", UI.hud_panel(Color("#0e242a")))
	row.add_child(picker)
	return picker

func _build() -> void:
	modal = Control.new()
	modal.name = "FudiGMPanel"
	modal.set_meta("cun_play_blocked", true)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.03, 0.04, 0.85)
	modal.add_child(shade)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -476
	panel.offset_right = 476
	panel.offset_top = -296
	panel.offset_bottom = 296
	panel.add_theme_stylebox_override("panel", UI.panel())
	modal.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)
	var heading := HBoxContainer.new()
	layout.add_child(heading)
	var title := UI.label("福地 GM 工具", 26, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	close_button = UI.button("关闭 · Esc", close)
	heading.add_child(close_button)
	layout.add_child(UI.label("传送、调查、物品和恢复会保存到本轮福地。退出福地后移速恢复正常。", 17, Color("#b4d7c8")))
	layout.add_child(HSeparator.new())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(columns)
	var travel := VBoxContainer.new()
	var supplies := VBoxContainer.new()
	columns.add_child(travel)
	columns.add_child(VSeparator.new())
	columns.add_child(supplies)
	for column: VBoxContainer in [travel, supplies]:
		column.add_theme_constant_override("separation", 10)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel.add_child(UI.label("地图与移速", 21, GOLD))
	speed_picker = _picker(travel)
	for speed: float in SPEEDS:
		speed_picker.add_item("%d 倍移速%s" % [int(speed), " · 正常速度" if speed == 1.0 else ""])
	speed_picker.item_selected.connect(func(index: int) -> void: set_speed_multiplier(SPEEDS[index]))
	map_picker = _picker(travel)
	travel_button = UI.button("传送至所选地图出生点", _travel_selected)
	travel.add_child(travel_button)
	travel.add_child(HSeparator.new())
	travel.add_child(UI.label("人物调查", 21, GOLD))
	quest_picker = _picker(travel)
	quest_picker.item_selected.connect(func(_index: int) -> void: _refresh_progress())
	progress = UI.label("", 17)
	travel.add_child(progress)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	travel.add_child(actions)
	complete_button = UI.button("补齐所选人物", _complete_selected)
	complete_all_button = UI.button("补齐全部调查", func() -> void: _show_completion(complete_questline("", true)))
	for button: Button in [complete_button, complete_all_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
	_build_supplies(supplies)
	layout.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	layout.add_child(footer)
	restore_button = UI.button("回满生命与法力，重置招式冷却", _supply.bind("restore"))
	footer.add_child(restore_button)
	feedback = UI.label("", 17, GOLD)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(feedback)

func _build_supplies(column: VBoxContainer) -> void:
	column.add_child(UI.label("原石与宝石", 21, GOLD))
	var stones := HBoxContainer.new()
	stones.add_theme_constant_override("separation", 12)
	column.add_child(stones)
	rough_button = UI.button("原石 +10", _supply.bind("rough"))
	gems_button = UI.button("五种宝石各 +1", _supply.bind("gems"))
	rough_button.icon = game.equipment.gem_view.icons.rough
	gems_button.icon = game.equipment.gem_view.icons.ruby
	for button: Button in [rough_button, gems_button]:
		button.expand_icon = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stones.add_child(button)
	gem_count = UI.label("", 17)
	gem_count.custom_minimum_size.y = 40
	gem_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(gem_count)
	jeweler_button = UI.button("直达赤岩钟楼 · 找琢玉切割", _travel_jeweler)
	column.add_child(jeweler_button)
	column.add_child(HSeparator.new())
	column.add_child(UI.label("基础装备", 21, GOLD))
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 12)
	column.add_child(choices)
	slot_picker = _picker(choices)
	for slot: String in Gear.SLOTS:
		slot_picker.add_item(Gear.NAMES[slot])
	slot_picker.item_selected.connect(_list_items)
	item_picker = _picker(choices)
	item_picker.size_flags_stretch_ratio = 2
	item_picker.item_selected.connect(func(_index: int) -> void: _refresh_items())
	item_count = UI.label("", 17)
	column.add_child(item_count)
	equipment_button = UI.button("放入行囊 ×1", _supply.bind("equipment"))
	equipment_button.expand_icon = true
	column.add_child(equipment_button)
	_list_items(slot_picker.selected)

func _list_items(index: int) -> void:
	item_picker.clear()
	for id: String in Gear.Loot.BASE_ITEMS:
		if Gear.slot(id) != Gear.SLOTS[index]: continue
		item_picker.add_item(Gear.Loot.BASE_ITEMS[id].name)
		item_picker.set_item_metadata(item_picker.item_count - 1, id)
	_refresh_items()

func _refresh_items() -> void:
	var gems: Gems = game.equipment.gems
	var total := 0
	for id: String in gems.bag: total += gems.bag[id]
	gem_count.text = "原石 ×%d    未镶嵌宝石 ×%d" % [gems.rough, total]
	var item: String = item_picker.get_selected_metadata()
	item_count.text = "持有 ×%d    ·    按 C 穿戴或镶嵌" % game.inventory[item]
	equipment_button.icon = Gear.Loot.BASE_ITEMS[item].icon

func _supply(action: String) -> void:
	if not allowed() or not is_open() or game.finished: return
	var gems: Gems = game.equipment.gems
	match action:
		"rough":
			gems.rough += 10
			feedback.text = "原石 ×10 已放入宝石袋。"
		"gems":
			for id: String in Gems.TYPES:
				gems.bag[id] = gems.bag.get(id, 0) + 1
			feedback.text = "五种宝石各 1 枚已放入宝石袋。"
		"equipment":
			var item: String = item_picker.get_selected_metadata()
			game.inventory[item] += 1
			feedback.text = "%s ×1 已放入行囊。" % Gear.Loot.BASE_ITEMS[item].name
		"restore":
			game.health = 100
			game.mana = game.MAX_MANA
			for key: String in game.cooldowns: game.cooldowns[key] = 0.0
			feedback.text = "生命、法力已回满，已学招式冷却已清除。"
	_refresh_items()
	game._refresh_ui()
	game.persistence.request_save()

func open() -> void:
	if not allowed() or game.finished or game._paused():
		return
	feedback.text = "按 B 可回看调查见闻，主线剧情仍需逐章推进。"
	_refresh_items()
	speed_picker.select(SPEEDS.find(multiplier))
	map_picker.clear()
	quest_picker.clear()
	var characters: Array[String] = []
	for id: String in Maps.IDS:
		map_picker.add_item(Catalog.REGIONS[id].name)
		map_picker.set_item_metadata(map_picker.item_count - 1, id)
		if id == game.region:
			map_picker.select(map_picker.item_count - 1)
		var npc: String = Maps.MAPS[id].npc
		if not characters.has(npc):
			characters.append(npc)
			quest_picker.add_item(npc)
			quest_picker.set_item_metadata(quest_picker.item_count - 1, npc)
	quest_picker.select(characters.find(str(Maps.MAPS[game.region].npc)))
	_refresh_progress()
	game.set_meta("fudi_gm_open", true)
	modal.show()
	game.model.update_movement(Vector2.ZERO, 0)
	close_button.grab_focus()

func close() -> void:
	modal.hide()
	game.set_meta("fudi_gm_open", false)
	entry_button.release_focus()

func set_speed_multiplier(value: float) -> bool:
	if not allowed() or game.finished or not SPEEDS.has(value):
		return false
	multiplier = value
	speed_picker.select(SPEEDS.find(value))
	entry_button.text = "GM ×%d · F8" % int(value) if value > 1.0 else "GM · F8"
	feedback.text = "移动速度已设为 %d 倍。" % int(value)
	return true

func teleport(id: String, to_jeweler := false) -> bool:
	if not allowed() or game.finished or not Maps.IDS.has(id) or not game.states.has(id):
		return false
	var spawn: Vector2 = game.jeweler.FOOT + Vector2(68, 0) if to_jeweler else Maps.MAPS[id].spawn * Maps.MAPS[id].size
	if not Maps.walkable(id, spawn):
		return false
	# Reuse travel's encounter/projectile cleanup, then use spawn even when travelling in-place.
	game.enter_region(id)
	game.player_foot = spawn
	game.states[id].foot = spawn
	game.model.position = spawn
	game.model.update_movement(Vector2.ZERO, 0)
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	return true

func complete_questline(npc: String, all_lines: bool = false) -> int:
	if not allowed() or game.finished:
		return -1
	var ids: Array[String] = []
	for id: String in Maps.IDS:
		if all_lines or str(Maps.MAPS[id].npc) == npc:
			if not game.states.has(id) or game.states[id].visited.size() != Maps.MAPS[id].sites.size():
				return -1
			ids.append(id)
	if ids.is_empty():
		return -1
	var changed := 0
	for id: String in ids:
		for index in range(game.states[id].visited.size()):
			if not game.states[id].visited[index]:
				game.states[id].visited[index] = true
				changed += 1
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()
	_refresh_progress()
	if changed > 0: game.persistence.request_save()
	return changed

func _refresh_progress() -> void:
	if quest_picker.selected < 0:
		return
	var npc: String = str(quest_picker.get_item_metadata(quest_picker.selected))
	var completed := 0
	var total := 0
	for id: String in Maps.IDS:
		if str(Maps.MAPS[id].npc) == npc:
			total += Maps.MAPS[id].sites.size()
			for visited: bool in game.states[id].visited:
				if visited:
					completed += 1
	progress.text = "%s：调查见闻 %d / %d  ·  全部人物 %d / %d" % [npc, completed, total, game._visited_total(), Maps.site_total()]

func _travel_selected() -> void:
	if map_picker.selected >= 0 and teleport(str(map_picker.get_item_metadata(map_picker.selected))):
		close()
	else:
		feedback.text = "传送失败，请确认地图与出生点有效。"

func _travel_jeweler() -> void:
	if teleport("quarry", true): close()

func _complete_selected() -> void:
	if quest_picker.selected >= 0:
		_show_completion(complete_questline(str(quest_picker.get_item_metadata(quest_picker.selected))))

func _show_completion(changed: int) -> void:
	feedback.text = "已补齐 %d 条调查见闻，可关闭面板后按 B 回看。" % changed if changed > 0 else "任务线已经完成，无需重复操作。" if changed == 0 else "任务线无效，未修改进度。"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if is_open():
			if key in [KEY_ESCAPE, KEY_F8]:
				close()
			if key not in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
				get_viewport().set_input_as_handled()
		elif key == KEY_F8 and allowed():
			open()
			get_viewport().set_input_as_handled()
