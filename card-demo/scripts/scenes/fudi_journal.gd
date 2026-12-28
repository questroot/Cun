extends Node
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const SUPPLY_ART = preload("res://assets/fudi/supplies.png")
const GOLD := Color("#f2d299")
# The inventory also accepts the three shared exploration materials on load.
const ICON_ORDER := ["field_bandage", "herbal_draught", "berry_tonic", "dewleaf_potion", "wakeleaf_potion", "edge_balm", "focus_incense", "moss_powder", "spirit_talisman", "scrap", "water", "rope"]
var game
var heading: Label
var tabs: TabContainer
var texts: Array[RichTextLabel] = []
var item_grid := GridContainer.new()
var item_buttons: Dictionary[String, Button] = {}
var selected_item := ""
var discard_button := UI.button("丢弃 1 件", _ask_discard)
var discard_confirm := UI.confirm("丢弃装备", "确认丢弃", "取消")
var discard_item := ""
var item_count := UI.label("", 18, GOLD)
var preview := TextureRect.new()
var task_buttons: Dictionary[String, Button] = {}
var task_list := VBoxContainer.new()
var main_track: Button
var replay_controls := HBoxContainer.new()
var replay_button: Button
var replay_index := -1
var replay_scenes: Array[String] = []
var tracked := ""
var track_label: Label
var craft_buttons: Dictionary = {}
var use_buttons: Dictionary = {}
var talisman_count: Label
var repair_button: Button
var codex := preload("res://scripts/scenes/fudi_codex.gd").new()

func add_codex() -> void:
	tabs.add_child(codex)
	codex.setup(game)

func _ready() -> void:
	game = get_parent()
	game.journal.position = Vector2(40, 40)
	game.journal.size = Vector2(1200, 640)
	var layout: VBoxContainer = game.journal.get_child(0)
	var close: Button = layout.get_child(0)
	layout.remove_child(close)
	heading = UI.label("行囊与见闻", 26, Color("#f0d69a"))
	layout.add_child(heading)
	tabs = TabContainer.new()
	tabs.focus_mode = Control.FOCUS_ALL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 20)
	layout.add_child(tabs)
	for title: String in ["物品", "委托", "见闻", "帮助"]:
		var row := HBoxContainer.new()
		row.name = title
		row.add_theme_constant_override("separation", 12)
		tabs.add_child(row)
		var text := RichTextLabel.new()
		text.bbcode_enabled = true
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text.add_theme_font_size_override("normal_font_size", 18)
		texts.append(text)
		match title:
			"物品": build_items(row)
			"委托": build_tasks(row)
			_: row.add_child(text)
	layout.add_child(close)
	tabs.tab_changed.connect(func(index: int) -> void:
		if index < texts.size(): game.journal_text = texts[index])
	game.journal_text = texts[0]
	track_label = UI.label("", 16, GOLD)
	track_label.position = Vector2(16, 553)
	track_label.z_index = 5
	track_label.size = Vector2(308, 70)
	track_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	track_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	track_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	track_label.add_theme_stylebox_override("normal", game.hud.Hotbar.panel(Rect2(162, 0, 154, 35), 15))
	track_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(track_label)
	game.tools.atlas.set_meta("task_provider", target)
	game.minimap.draw.connect(draw_minimap)
	game.world_canvas.draw.connect(draw_world)
	update_tracking()

func build_items(row: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	row.add_child(left)
	left.add_child(item_count)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	left.add_child(scroll)
	item_grid.columns = 5
	scroll.add_child(item_grid)
	var detail := VBoxContainer.new()
	detail.custom_minimum_size.x = 146
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(detail)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size.y = 96
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	detail.add_child(preview)
	detail.add_child(texts[0])
	texts[0].add_theme_font_size_override("normal_font_size", 16)
	texts[0].size_flags_vertical = Control.SIZE_FILL
	texts[0].custom_minimum_size.y = 168
	discard_button.add_theme_color_override("font_color", Color("#ffbb9e"))
	detail.add_child(discard_button)
	game.journal.get_parent().add_child(discard_confirm)
	discard_confirm.confirmed.connect(_discard)
	discard_confirm.canceled.connect(discard_button.grab_focus)
	game.journal.hidden.connect(discard_confirm.hide)
	var supplies := VBoxContainer.new()
	supplies.add_theme_constant_override("separation", 6)
	row.add_child(supplies)
	supplies.add_child(UI.label("随身制作     ·     再次用药刷新时长，同种效果不叠加", 16, GOLD))
	var cards := GridContainer.new()
	cards.columns = 3
	supplies.add_child(cards)
	for id: String in ["field_bandage", "herbal_draught", "berry_tonic", "dewleaf_potion", "wakeleaf_potion", "spirit_talisman", "edge_balm", "focus_incense", "moss_powder"]:
		add_recipe(cards, id)
	repair_button = UI.button("修补当前休息点     木料 3 ＋ 松脂 1", func() -> void: game.supplies.repair())
	supplies.add_child(repair_button)

func item_icon(id: String) -> Texture2D:
	var info: Dictionary = Items.ITEMS[id]
	if info.has("icon"): return info.icon
	var icon := AtlasTexture.new()
	if id in ICON_ORDER:
		icon.atlas = SUPPLY_ART
		icon.region = Rect2(ICON_ORDER.find(id) * 24, 0, 24, 24)
	else:
		icon.atlas = Art.PROPS
		icon.region = Rect2(Art.RESOURCES.find(id) * 48, 0, 48, 48)
	return icon

func refresh_items() -> void:
	for cell in item_grid.get_children():
		item_grid.remove_child(cell)
		cell.queue_free()
	item_buttons.clear()
	item_count.text = "行囊   ·   共 %d 份" % game._inventory_total()
	for id: String in game.inventory:
		if game.inventory[id] <= 0: continue
		var info: Dictionary = Items.ITEMS[id]
		var button := Button.new()
		button.custom_minimum_size = Vector2(52, 54)
		button.icon = item_icon(id)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.tooltip_text = "%s × %d\n%s" % [info.name, game.inventory[id], purpose(id)]
		button.toggle_mode = true
		button.pressed.connect(select_item.bind(id))
		var edge := Color("#d39aff") if id.contains("@mutated") else Color(info.color)
		if id.contains("@fusion"): edge = GOLD
		var frame := UI.panel(Color("#112c30"))
		frame.set_corner_radius_all(5)
		frame.shadow_size = 0
		frame.set_content_margin_all(2)
		frame.border_color = edge
		button.add_theme_stylebox_override("normal", frame)
		var highlight := frame.duplicate() as StyleBoxFlat
		highlight.set_border_width_all(2)
		highlight.bg_color = Color("#3a5652")
		for state: String in ["hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, highlight)
		var amount := UI.label(str(game.inventory[id]), 14)
		amount.add_theme_color_override("font_outline_color", Color("#07181a"))
		amount.add_theme_constant_override("outline_size", 5)
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.position = Vector2(0, 32)
		amount.size = Vector2(48, 20)
		button.add_child(amount)
		item_grid.add_child(button)
		item_buttons[id] = button
	for i in range(item_buttons.size(), 30):
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(52, 54)
		var skin := UI.panel(Color("#132b2b"))
		skin.shadow_size = 0
		skin.set_corner_radius_all(5)
		skin.border_color = Color("#33514f")
		slot.add_theme_stylebox_override("panel", skin)
		item_grid.add_child(slot)
	if item_buttons.is_empty():
		selected_item = ""
		discard_button.hide()
		preview.texture = null
		texts[0].text = "行囊尚空\n\n靠近草药、采集物和掉落装备即可拾取。"
	else:
		select_item(selected_item if item_buttons.has(selected_item) else item_buttons.keys()[0])

func select_item(id: String) -> void:
	selected_item = id
	for key: String in item_buttons:
		item_buttons[key].set_pressed_no_signal(key == id)
	preview.texture = item_buttons[id].icon
	var info: Dictionary = Items.ITEMS[id]
	discard_button.visible = Loot.ITEMS.has(id)
	var unit := "件" if discard_button.visible else "份"
	texts[0].text = "[color=#f0d69a]%s[/color]\n持有 %d %s\n\n%s" % [info.name, game.inventory[id], unit, purpose(id)]
	if not discard_button.visible: return
	var available: int = game.equipment.available(id)
	discard_button.disabled = available == 0
	if available < game.inventory[id]: texts[0].text += "\n已穿戴 1 件"
	texts[0].text += "\n可丢弃 %d 件" % available if available else "\n请先在 C 装备页卸下"

func _ask_discard() -> void:
	discard_item = selected_item
	var amount: int = game.inventory[discard_item]
	discard_confirm.dialog_text = "确定丢弃「%s」× 1 吗？\n持有 %d 件，丢弃后剩 %d 件。此操作不可撤销，不返还材料。" % [Loot.ITEMS[discard_item].name, amount, amount - 1]
	discard_confirm.popup_centered(Vector2i(540, 206))

func _unhandled_input(event: InputEvent) -> void:
	if discard_confirm.visible and event is InputEventKey and event.is_pressed():
		if event.physical_keycode == KEY_B: discard_confirm.canceled.emit()
		get_viewport().set_input_as_handled()

func _discard() -> void:
	discard_confirm.hide()
	if game.equipment.available(discard_item) == 0: return
	game.inventory[discard_item] -= 1
	codex.spent[Loot.base_item(discard_item)] = true
	game.consumed_gear += 1
	refresh_items()
	if game.gear_hint and not item_buttons.keys().any(func(item): return Loot.ITEMS.has(item)):
		game.gear_hint = false
		game.equipment.entry_button.queue_redraw()
	game._refresh_ui()
	game.persistence.request_save()

func add_recipe(cards: GridContainer, id: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.hud_panel(Color("#1e3e40")))
	cards.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	var recipe: Dictionary = Items.SUPPLIES[id]
	var costs: Array[String] = []
	for material: String in recipe.cost:
		costs.append("%s%d" % [Items.ITEMS[material].name, recipe.cost[material]])
	column.add_child(UI.label(recipe.name, 15, GOLD))
	column.add_child(UI.label(purpose(id), 14))
	column.add_child(UI.label("＋".join(costs), 14, Color("#b4cfc3")))
	var actions := HBoxContainer.new()
	column.add_child(actions)
	var craft := UI.button("制作1份", func() -> void: game.supplies.craft(id))
	actions.add_child(craft)
	craft_buttons[id] = craft
	if recipe.resource == "passive":
		talisman_count = UI.label("", 15, GOLD)
		talisman_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		talisman_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		actions.add_child(talisman_count)
	else:
		var use := UI.button("使用", func() -> void: game.supplies.use(id))
		actions.add_child(use)
		use_buttons[id] = use
	for button in actions.get_children():
		if button is Button:
			game.style_hud_button(button)
			button.custom_minimum_size = Vector2(91, 31)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func build_tasks(row: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 510
	panel.add_theme_stylebox_override("panel", UI.panel(Color("#1a383a")))
	row.add_child(panel)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 8)
	panel.add_child(main)
	main_track = UI.button("", toggle_task.bind("main"))
	main.add_child(main_track)
	main.add_child(texts[1])
	main.add_child(replay_controls)
	replay_controls.add_child(UI.button("‹", move_replay.bind(-1)))
	replay_button = UI.button("", func() -> void: game.main_quest.replay(replay_index))
	replay_button.clip_text = true
	replay_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_button.add_theme_font_size_override("font_size", 16)
	replay_controls.add_child(replay_button)
	replay_controls.add_child(UI.button("›", move_replay.bind(1)))
	var quests := VBoxContainer.new()
	quests.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(quests)
	quests.add_child(UI.label("人物委托     ·     点击已接任务追踪，再次点击取消", 17, GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	quests.add_child(scroll)
	task_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task_list.add_theme_constant_override("separation", 8)
	scroll.add_child(task_list)

func move_replay(offset: int) -> void:
	replay_index += offset
	replay_button.text = "回看  " + replay_scenes[replay_index + 1]
	replay_button.tooltip_text = replay_button.text
	replay_controls.get_child(0).disabled = replay_index == -1
	replay_controls.get_child(2).disabled = replay_index == replay_scenes.size() - 2

func refresh_tasks() -> void:
	var main = game.main_quest
	texts[1].text = main.summary()
	replay_scenes.clear()
	for index in range(-1, main.step):
		replay_scenes.append(main.scene_name(index))
	replay_controls.visible = not replay_scenes.is_empty()
	if replay_controls.visible:
		replay_index = main.step - 1
		move_replay(0)
	for card in task_list.get_children():
		task_list.remove_child(card)
		card.queue_free()
	task_buttons.clear()
	main_track.visible = main.active
	if main_track.visible:
		task_buttons["main"] = main_track
	var groups := {"ready": "可回报", "active": "进行中", "available": "可接取", "complete": "已完成"}
	var stove_status: String = ["available", "active", "active", "complete"][game.story.state.stage]
	for status: String in groups:
		var ids: Array[String] = []
		if status == stove_status: ids.append("stove")
		if status != "available":
			for id: String in game.npcs.tasks:
				if game.npcs.task_state(id) == status: ids.append(id)
		if ids.is_empty(): continue
		task_list.add_child(UI.label(groups[status], 16, Color("#aac8be")))
		for id: String in ids:
			var card := UI.button("", toggle_task.bind(id))
			card.disabled = status in ["available", "complete"]
			card.alignment = HORIZONTAL_ALIGNMENT_LEFT
			card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card.add_theme_font_size_override("font_size", 16)
			task_list.add_child(card)
			task_buttons[id] = card
	style_tasks()

func toggle_task(id: String) -> void:
	set_tracked("" if tracked == id else id)

func style_tasks() -> void:
	for id: String in task_buttons:
		var card := task_buttons[id]
		var title: String
		if id == "main":
			title = "主线 · " + game.main_quest.TITLE
		elif id == "stove":
			title = game.story.summary()
		else:
			var npc: Dictionary = game.npcs.DEFINITIONS[id]
			title = "%s · %s\n%s" % [npc.name, npc.quest, game.npcs.progress_text(id)]
		card.text = ("追踪中   " if tracked == id else "") + title
		card.add_theme_color_override("font_color", GOLD if tracked == id else Color("#dfebe3"))
		var skin := card.get_theme_stylebox("normal") as StyleBoxFlat
		skin.border_color = GOLD if tracked == id else Color("#557570")
		skin.bg_color = Color("#484632") if tracked == id else Color("#214146")

func select_page(index: int) -> void:
	tabs.current_tab = index
	if index < texts.size(): game.journal_text = texts[index]

func open(martial := false) -> void:
	select_page(game.martial_arts.get_index() if martial else 0)
	heading.text = "行囊与见闻" + codex.refresh_titles()
	refresh()
	game.journal.show()
	game.sound_requested.emit("ui_scroll")
	game.journal_text.scroll_to_line(0)
	game.model.update_movement(Vector2.ZERO, 0)
	tabs.grab_focus()

func purpose(id: String) -> String:
	if Items.SUPPLIES.has(id):
		var recipe: Dictionary = Items.SUPPLIES[id]
		if recipe.has("description"): return recipe.description
		return "使用恢复%d%s" % [recipe.restore, Items.SUPPLY_LABELS[recipe.resource]]
	if Loot.ITEMS.has(id): return "按 C 穿戴或融合"
	match id:
		"wood": return "修灶交付 / 修补休息点"
		"resin": return "修补休息点"
		"herb": return "药饮 / 灶台热汤"
		"ore", "iron", "copper": return "C装备融合"
		"crystal": return "人物商店购买"
		"bloodgrass", "fiber": return "制作止血绷带"
		"dewleaf": return "制作灵草药饮 / 青露灵液"
		"wakeleaf": return "制作醒神灵液"
		"mint": return "制作甘露薄荷饮 / 醒神灵液"
		"berry": return "制作甘露薄荷饮"
		"warmflower", "sand": return "制作暖绒锐锋膏"
		"restflower", "rush": return "制作安息凝神香"
		"moss", "bitterroot": return "制作苔石护身散"
		"spirit_stone", "paper_ash": return "制作凝灵替身符"
		"memory_sand": return "商人处回收换灵晶"
		_: return "采集材料 · 当前无制作配方"

func refresh() -> void:
	refresh_items()
	refresh_tasks()
	var lore: Array[String] = ["已调查的见闻 · %d / %d\n未调查正文不会提前显示。" % [game._visited_total(), Maps.site_total()]]
	for id: String in Maps.IDS:
		var data: Dictionary = Maps.MAPS[id]
		for i in range(3):
			if game.states[id].visited[i]: lore.append("%s · %s · %s\n%s" % [Items.REGIONS[id].name, data.npc, data.sites[i][0], data.sites[i][2]])
	texts[2].text = "\n\n".join(lore)
	texts[3].text = game.journal_help()
	for id: String in craft_buttons:
		craft_buttons[id].disabled = game.finished or not game.supplies.can_craft(id)
		var bonus: bool = game.supplies.craft_bonus_counter == 1 and game.supplies.counts_for_bonus(id)
		craft_buttons[id].text = "制1赠1" if bonus else "制作1份"
	talisman_count.text = "携带 ×%d" % game.inventory.get("spirit_talisman", 0)
	for id: String in use_buttons:
		use_buttons[id].disabled = not game.supplies.can_use(id)
		use_buttons[id].text = "使用 ×%d" % game.inventory.get(id, 0)
	repair_button.disabled = game.finished or not game.supplies.can_repair()
	update_tracking()

func set_tracked(id: String) -> void:
	tracked = id
	update_tracking()
	style_tasks()
	game.world_canvas.queue_redraw()
	game.persistence.request_save()

func target() -> Dictionary:
	if tracked == "": return {}
	if tracked == "main": return game.main_quest.target()
	if tracked == "stove":
		var site: int
		var label: String
		match int(game.story.state.stage):
			1:
				site = 1 if not game.states.grove.visited[1] else 0
				label = "核对街坊药圃" if site == 1 else "带灵草2、木料2回旧灶台交付"
			2:
				site = 2 if not game.states.grove.visited[2] or not game.story.safe_street() else 0
				label = "落脚点西侧按 E 挑战鹿骑，核对迁灶落脚点" if site == 2 else "回旧灶台修灶"
			_: return {}
		return {"region": "grove", "point": Maps.site_position("grove", site), "label": label}
	if game.npcs.tasks[tracked] != "active": return {}
	var definition: Dictionary = game.npcs.DEFINITIONS[tracked]
	for need: Array in definition.needs:
		if not game.states[need[0]].visited[need[1]]:
			var site: int = game.states[need[0]].visited.find(false)
			return {"region": need[0], "point": Maps.site_position(need[0], site), "label": definition.name + " · 调查" + Maps.MAPS[need[0]].sites[site][0]}
	return {"region": game.npcs.region_of(tracked), "point": game.npcs.position_of(tracked), "label": "向" + definition.name + "回报"}

func update_tracking() -> void:
	var goal := target()
	track_label.text = "追踪 · " + Items.REGIONS[goal.region].name + " · " + goal.label if not goal.is_empty() else ""
	if goal.is_empty(): tracked = ""
	track_label.visible = not track_label.text.is_empty()
	track_label.tooltip_text = track_label.text
	game.minimap.queue_redraw()
	game.tools.atlas.map_surface.queue_redraw()

func draw_minimap() -> void:
	var goal := target()
	if goal.is_empty() or goal.region != game.region: return
	var point: Vector2 = game.minimap.project(goal.point)
	game.minimap.draw_arc(point, 10, 0, TAU, 24, Color("#422610"), 4, true)
	game.minimap.draw_arc(point, 10, 0, TAU, 24, Color("#ffdf63"), 2, true)

func draw_world() -> void:
	if game.boss_room.active: return
	var goal := target()
	if goal.is_empty() or goal.region != game.region: return
	# Point in from the left, clear of the NPC's quest marker and name.
	var base: Vector2 = goal.point - Vector2(67.5, 30)
	var canvas: Control = game.world_canvas
	for i in 5:
		var height := 2.5 * (5 - i)
		var top := base + Vector2(i * 2.5, -height)
		canvas.draw_rect(Rect2(top, Vector2(2.5, 2 * height)), Color("#422610"))
		if i > 0 and i < 4:
			canvas.draw_rect(Rect2(top + Vector2(0, 2.5), Vector2(2.5, 2 * height - 5)), Color("#ffdf63"))
	canvas.draw_rect(Rect2(base - Vector2(7.5, 5), Vector2(7.5, 10)), Color("#422610"))
	canvas.draw_rect(Rect2(base - Vector2(5, 2.5), Vector2(10, 5)), Color("#ffdf63"))
