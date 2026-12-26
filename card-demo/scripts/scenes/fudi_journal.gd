extends Node
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
var game
var tabs: TabContainer
var texts: Array[RichTextLabel] = []
var picker: OptionButton
var replay_picker: OptionButton
var replay_button: Button
var task_ids: Array[String] = []
var tracked := ""
var track_label: Label
var craft_buttons: Dictionary = {}
var use_buttons: Dictionary = {}
var talisman_count: Label
var repair_button: Button

func _ready() -> void:
	game = get_parent()
	game.journal.position = Vector2(40, 76)
	game.journal.size = Vector2(1200, 568)
	var layout: VBoxContainer = game.journal.get_child(0)
	game.journal_text.free()
	var close: Button = layout.get_child(0)
	layout.remove_child(close)
	layout.add_child(UI.label("行囊与见闻", 26, Color("#f0d69a")))
	tabs = TabContainer.new()
	tabs.focus_mode = Control.FOCUS_ALL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 20)
	layout.add_child(tabs)
	for title: String in ["物品", "委托", "见闻", "帮助"]:
		var row := HBoxContainer.new()
		row.name = title
		row.add_theme_constant_override("separation", 18)
		tabs.add_child(row)
		var text := RichTextLabel.new()
		text.bbcode_enabled = true
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size.y = 355
		text.add_theme_font_size_override("normal_font_size", 19)
		row.add_child(text)
		texts.append(text)
	build_supplies(tabs.get_child(0))
	var tasks := VBoxContainer.new()
	tasks.custom_minimum_size.x = 310
	tabs.get_child(1).add_child(tasks)
	tasks.add_child(UI.label("选择一个委托追踪", 18))
	picker = OptionButton.new()
	picker.custom_minimum_size = Vector2(310, 44)
	picker.clip_text = true
	tasks.add_child(picker)
	tasks.add_child(UI.button("追踪选中委托", func() -> void: set_tracked(task_ids[picker.selected])))
	tasks.add_child(UI.button("取消追踪", func() -> void: set_tracked("")))
	var note := UI.label("金色圆环标出目标区域；\n同区域的小地图标出目标地点。\n目标随调查与交付自动更新。", 17)
	tasks.add_child(note)
	replay_picker = OptionButton.new()
	replay_picker.custom_minimum_size = Vector2(310, 44)
	replay_picker.clip_text = true
	tasks.add_child(replay_picker)
	replay_button = UI.button("回看主线对白", func() -> void: game.main_quest.replay(replay_picker.selected - 1))
	tasks.add_child(replay_button)
	layout.add_child(close)
	tabs.tab_changed.connect(func(index: int) -> void:
		if index < texts.size(): game.journal_text = texts[index])
	game.journal_text = texts[0]
	track_label = UI.label("", 16, Color("#ffe1a1"))
	track_label.position = Vector2(380, 653)
	track_label.size = Vector2(870, 26)
	track_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	track_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(track_label)
	game.tools.atlas.set_meta("task_provider", target)
	game.minimap.draw.connect(draw_minimap)
	game.world_canvas.draw.connect(draw_world)
	update_tracking()

func build_supplies(row: HBoxContainer) -> void:
	var supplies := VBoxContainer.new()
	supplies.add_theme_constant_override("separation", 8)
	row.add_child(supplies)
	var groups := HBoxContainer.new()
	groups.add_theme_constant_override("separation", 12)
	supplies.add_child(groups)
	for resource: String in Items.SUPPLY_LABELS:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 234
		groups.add_child(column)
		column.add_child(UI.label("回血补给" if resource == "health" else "回蓝药水", 18, Color("#f0d69a")))
		for id: String in Items.SUPPLIES:
			if Items.SUPPLIES[id].resource == resource:
				add_recipe(column, id)
	supplies.add_child(UI.label("修补休息点 · 木料3 ＋ 松脂1", 16))
	repair_button = UI.button("修补当前休息点", func() -> void: game.supplies.repair())
	supplies.add_child(repair_button)
	var combat := VBoxContainer.new()
	row.add_child(combat)
	combat.add_child(UI.label("战斗秘药与符箓", 18, Color("#f0d69a")))
	for id: String in Items.SUPPLIES:
		if Items.SUPPLIES[id].resource in ["buff", "passive"]:
			add_recipe(combat, id)

func add_recipe(column: VBoxContainer, id: String) -> void:
	var recipe: Dictionary = Items.SUPPLIES[id]
	var costs: Array[String] = []
	for material: String in recipe.cost:
		costs.append("%s%d" % [Items.ITEMS[material].name, recipe.cost[material]])
	if recipe.has("description"):
		column.add_child(UI.label("%s · %s\n%s" % [recipe.name, " ＋ ".join(costs), recipe.description], 15))
	else:
		column.add_child(UI.label("%s · +%d%s\n%s" % [recipe.name, recipe.restore, Items.SUPPLY_LABELS[recipe.resource], " ＋ ".join(costs)], 15))
	var actions := HBoxContainer.new()
	column.add_child(actions)
	var craft := UI.button("制作1份", func() -> void: game.supplies.craft(id))
	game.style_hud_button(craft)
	craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(craft)
	craft_buttons[id] = craft
	if recipe.resource == "passive":
		talisman_count = UI.label("", 15, Color("#ffe09b"))
		talisman_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		talisman_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		actions.add_child(talisman_count)
		return
	var use := UI.button("使用", func() -> void: game.supplies.use(id))
	game.style_hud_button(use)
	use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(use)
	use_buttons[id] = use

func select_page(index: int) -> void:
	tabs.current_tab = index
	if index < texts.size(): game.journal_text = texts[index]

func open() -> void:
	refresh()
	game.journal.show()
	game.journal_text.scroll_to_line(0)
	game.model.update_movement(Vector2.ZERO, 0)
	tabs.grab_focus()

func purpose(id: String) -> String:
	if Items.SUPPLIES.has(id):
		var recipe: Dictionary = Items.SUPPLIES[id]
		if recipe.has("description"): return recipe.description
		return "使用恢复%d%s" % [recipe.restore, Items.SUPPLY_LABELS[recipe.resource]]
	if Loot.ITEMS.has(id): return "C穿戴或融合"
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
	var inventory: Array[String] = ["物品 · 共%d份\n装备数量包含穿戴，按 C 比较属性。\n重复用药刷新效果，同种不叠加。" % game._inventory_total()]
	for id: String in game.inventory:
		if game.inventory[id] <= 0: continue
		var info: Dictionary = Items.ITEMS[id]
		var icon: String = "[img=36x36]%s[/img] " % info.icon.resource_path if info.has("icon") else ""
		inventory.append("%s%s × %d\n[color=#a9c5b7]%s[/color]" % [icon, info.name, game.inventory[id], purpose(id)])
	texts[0].text = "\n\n".join(inventory)
	var main = game.main_quest
	texts[1].text = main.summary() + "\n\n祝婶 · 今天几个人吃饭\n" + game.story.summary() + "\n" + "\n\n".join(game.npcs.journal_lines())
	var previous := task_ids[picker.selected] if picker.item_count > 0 else tracked
	picker.clear()
	task_ids.clear()
	if main.step < main.COMPLETE:
		task_ids.append("main")
		picker.add_item("主线 · " + main.TITLE)
	task_ids.append("stove")
	picker.add_item("祝婶 · 今天几个人吃饭")
	for id: String in game.npcs.tasks:
		if game.npcs.tasks[id] == "available": continue
		task_ids.append(id)
		picker.add_item(game.npcs.DEFINITIONS[id].name + " · " + game.npcs.DEFINITIONS[id].quest)
	picker.select(maxi(0, task_ids.find(previous)))
	replay_picker.clear()
	for index in range(-1, main.step):
		replay_picker.add_item(main.scene_name(index))
	replay_picker.visible = main.step >= 0
	replay_button.visible = main.step >= 0
	if main.step >= 0: replay_picker.select(main.step)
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
	game.persistence.request_save()

func target() -> Dictionary:
	if tracked == "": return {}
	if tracked == "main": return game.main_quest.target()
	if tracked == "stove":
		var site := 0
		var label := "旧灶台 · 与祝婶交谈"
		match int(game.story.state.stage):
			1:
				site = 1 if not game.states.grove.visited[1] else 0
				label = "核对街坊药圃" if site == 1 else "带灵草2、木料2回旧灶台交付"
			2:
				site = 2 if not game.states.grove.visited[2] or not game.story.safe_street() else 0
				label = "清除灶街守卫与鹿骑，核对迁灶落脚点" if site == 2 else "回旧灶台修灶"
			3: label = "灶火已恢复 · 旧灶台煮汤"
		return {"region": "grove", "point": Maps.site_position("grove", site), "label": label}
	var definition: Dictionary = game.npcs.DEFINITIONS[tracked]
	for need: Array in definition.needs:
		if not game.states[need[0]].visited[need[1]]:
			var site: int = game.states[need[0]].visited.find(false)
			return {"region": need[0], "point": Maps.site_position(need[0], site), "label": definition.name + " · 调查" + Maps.MAPS[need[0]].sites[site][0]}
	return {"region": game.npcs.region_of(tracked), "point": game.npcs.position_of(tracked), "label": "向" + definition.name + "回报" if game.npcs.tasks[tracked] != "complete" else definition.name + " · 委托已完成"}

func update_tracking() -> void:
	var goal := target()
	track_label.text = "追踪 · " + Items.REGIONS[goal.region].name + " · " + goal.label if not goal.is_empty() else ""
	if tracked == "" and game.main_quest.step < 0:
		track_label.text = "主线可接 · 青岚灶街 · 到旧灶台找祝婶  E"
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
