extends HBoxContainer
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const Boss = preload("res://scripts/scenes/boss_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const GOLD := Color("#ffda8e")
const MINT := Color("#96eed2")
const DIM := Color("#abc4c6")
const HINTS := {
	"地图首领": "击败各地的首领，可在青岚灶街的演武碑挑战其幻影。",
	"地区野怪": "每种常驻野怪击败一只即可收录。下方列出常见地点和本轮击败数量。",
	"防具套装": "每套集齐五件，青色为已收录。异变与融合品按原件计，拆解或用作融合材料后仍保留记录。",
	"武器": "同一武器只收录一次。异变与融合品按原件计，已消耗的藏品仍保留记录。",
	"地脉护符": "完成对应的地方任务即可解锁。按 C 打开装备页，可同时佩戴三枚。",
	"路边陶罐": "直接攻击打碎陶罐。每地三只，按地图从左到右排列。◆ 已打碎   ◇ 未打碎",
	"演武试炼": "记录最佳印级与用时。集齐八场单挑金印即可获得称号，双首领和连战另计。",
	"篝火游局": "在任一休息点按 F 开局，结算后收录。两种玩法共用一次首奖。",
}
var spent := {}
var game
var buttons := {}
var badges: Array[Label] = []
var hint := UI.label("", 16, DIM)
var grid := GridContainer.new()
var page := "地图首领"
var gear := {}
var kills := {}
var broken := {}

func _init() -> void:
	name = "山海图鉴"

func setup(scene) -> void:
	game = scene
	add_theme_constant_override("separation", 16)
	var nav := VBoxContainer.new()
	nav.custom_minimum_size.x = 210
	add_child(nav)
	var group := ButtonGroup.new()
	for title: String in HINTS:
		var button := UI.button(title, show_page.bind(title))
		button.custom_minimum_size.y = 38
		button.size_flags_vertical = SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 17)
		button.add_theme_color_override("font_pressed_color", GOLD)
		nav.add_child(button)
		buttons[title] = button
	var details := VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 8)
	add_child(details)
	var seals := HBoxContainer.new()
	details.add_child(seals)
	for i in 3:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", UI.hud_panel(Color("#122e37")))
		seals.add_child(panel)
		var seal := UI.label("", 16)
		seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(seal)
		badges.append(seal)
	details.add_child(hint)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	details.add_child(grid)
	visibility_changed.connect(refresh)

static func valid_spent(value: Variant) -> bool:
	if not value is Dictionary: return false
	for item: Variant in value:
		if not Loot.BASE_ITEMS.has(item) or not value[item] is bool or not value[item]: return false
	return true

func refresh_titles() -> String:
	var gold := 0
	for id: String in Boss.DEFINITIONS:
		if game.arena.records.has(id) and game.arena.records[id].rank == "金印": gold += 1
	var charms := 0
	for id: String in game.charms.DETAILS:
		if game.charms.available(id, game): charms += 1
	_count("地脉护符", charms, game.charms.DETAILS.size())
	return _badge(0, "八荒魁首", "单挑金印", gold, Boss.DEFINITIONS.size()) \
		+ _badge(1, "地脉通明", "护符", charms, game.charms.DETAILS.size()) \
		+ _badge(2, "山海纪行", "线索", game._visited_total(), Maps.site_total())

func _badge(index: int, title: String, goal: String, count: int, total: int) -> String:
	var earned := count == total
	badges[index].text = "%s  ·  %s   %s %d/%d" % ["已获" if earned else "待解锁", title, goal, count, total]
	badges[index].add_theme_color_override("font_color", GOLD if earned else DIM)
	return "     ◆ " + title if earned else ""

func collected_gear() -> Dictionary:
	var collected := spent.duplicate()
	for item: String in game.inventory:
		if game.inventory[item] > 0 and Loot.ITEMS.has(item): collected[Loot.base_item(item)] = true
	return collected

func refresh() -> void:
	if not is_visible_in_tree(): return
	var defeated := 0
	for boss: Dictionary in game.get_node("Bosses").bosses.values():
		if boss.hp <= 0: defeated += 1
	_count("地图首领", defeated, Boss.DEFINITIONS.size())
	# Only permanent field guards are removed from this roster on defeat.
	for kind: String in game.Guards.BEASTS: kills[kind] = 0
	var total_pots := 0
	var smashed := 0
	for id: String in Maps.IDS:
		if id not in Maps.TOWNS:
			for kind: String in game.Guards.LOCAL[id]: kills[kind] += 1
		for guard: Dictionary in game.states[id].enemies:
			if kills.has(guard.behavior) and guard.hp > 0: kills[guard.behavior] -= 1
		var points: Array = game.Pots.POINTS[id]
		total_pots += points.size()
		broken[id] = 0
		for i in points.size():
			if game.states[id].broken_pots & (1 << i):
				broken[id] += 1
				smashed += 1
	_count("地区野怪", kills.size() - kills.values().count(0), game.Guards.BEASTS.size())
	_count("路边陶罐", smashed, total_pots)
	gear = collected_gear()
	var suits := 0
	for ids: Array in Loot.SETS.values():
		if gear.has_all(ids): suits += 1
	var weapons := 0
	for id: String in Gear.WEAPONS:
		if gear.has(id): weapons += 1
	_count("防具套装", suits, Loot.SETS.size())
	_count("武器", weapons, Gear.WEAPONS.size())
	_count("演武试炼", game.arena.records.size(), game.arena.buttons.size())
	var games: int = game.camp_games.completed
	_count("篝火游局", (games & 1) + (games >> 1), 2)
	show_page(page)

func _count(title: String, count: int, total: int) -> void:
	buttons[title].text = "%s     %d / %d" % [title, count, total]

func show_page(title: String) -> void:
	page = title
	buttons[title].button_pressed = true
	for child in grid.get_children(): child.free()
	hint.text = HINTS[title]
	grid.columns = 1 if title in ["防具套装", "武器"] else 2
	match title:
		"地图首领":
			var bosses: Dictionary = game.get_node("Bosses").bosses
			for id: String in Boss.DEFINITIONS:
				var boss: Dictionary = Boss.DEFINITIONS[id]
				var done: bool = bosses[id].hp <= 0
				_row(boss.name, game.Catalog.REGIONS[boss.region].name, "已击败" if done else "待挑战", done, Boss.ART[id])
		"地区野怪":
			for kind: String in game.Guards.BEASTS:
				var icon := AtlasTexture.new()
				icon.atlas = game.EnemyFeedback.BEAST_SHEET
				var cell: Vector2 = game.EnemyFeedback.GUARD_CELL
				icon.region = Rect2(Vector2(0, game.Guards.BEASTS.find(kind)) * cell, cell)
				var habitat: Array[String] = []
				for id: String in Maps.IDS:
					if kind in game.Guards.LOCAL[id]: habitat.append(game.Catalog.REGIONS[id].name)
				_row(game.Guards.NAMES[kind], "、".join(habitat.slice(0, 2)), "击败 %d" % kills[kind], kills[kind] > 0, icon)
		"防具套装":
			for id: String in Loot.SETS:
				var pieces := 0
				for item: String in Loot.SETS[id]:
					if gear.has(item): pieces += 1
				var row := _row(Gear.SET_EFFECTS[id].name, "%d / 5" % pieces, "", pieces == 5)
				for item: String in Loot.SETS[id]:
					_picture(row, Loot.BASE_ITEMS[item].icon, 38, gear.has(item))
					var label := UI.label(Loot.BASE_ITEMS[item].name, 16, MINT if gear.has(item) else DIM)
					label.custom_minimum_size.x = 100
					row.add_child(label)
		"武器":
			for id: String in Gear.WEAPONS:
				_row(Loot.BASE_ITEMS[id].name, Gear.WEAPON_EFFECTS[id], "已收录" if gear.has(id) else "未收录", gear.has(id), Loot.BASE_ITEMS[id].icon)
		"地脉护符":
			for id: String in game.charms.DETAILS:
				var charm: Array = game.charms.DETAILS[id]
				var done: bool = game.charms.available(id, game)
				_row(charm[0], charm[1], "已解锁" if done else "未解锁", done)
		"路边陶罐":
			for id: String in Maps.IDS:
				var state: Dictionary = game.states[id]
				var marks := ""
				for i in game.Pots.POINTS[id].size():
					marks += "◆ " if state.broken_pots & (1 << i) else "◇ "
				_row(game.Catalog.REGIONS[id].name, "线索 %d/3" % state.visited.count(true), "%s   陶罐 %d/3" % [marks, broken[id]], broken[id] == 3)
		"演武试炼":
			for id: String in game.arena.buttons:
				var won: bool = game.arena.records.has(id)
				var result := "未胜" if game.arena._unlocked(id) else "未解锁"
				if won: result = "%s  %.2f 秒" % [game.arena.records[id].rank, game.arena.records[id].seconds]
				_row(game.arena.title(id), "单挑" if Boss.DEFINITIONS.has(id) else ("连战" if id == game.arena.RUSH else "双首领"), result, won)
		"篝火游局":
			hint.text += "  首奖已领" if game.camp_games.rewarded else "  首奖待领"
			_camp(game.CampGames.Game.BOXES, "二十六匣", "保留一箱，逐轮开匣。\n接受掌柜报价或开出最后一匣。")
			_camp(game.CampGames.Game.TEAMS, "开箱大乱斗", "加入商队，挑选货仓。\n完成三轮交易，按净收益排名。")

func _card(done: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UI.hud_panel(Color("#17393c") if done else Color("#182c36")))
	grid.add_child(panel)
	return panel

func _camp(flag: int, title: String, note: String) -> void:
	var done: bool = (game.camp_games.completed & flag) != 0
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	_card(done).add_child(column)
	var art := TextureRect.new()
	art.texture = game.CampGames.Art.chest_texture(flag == game.CampGames.Game.BOXES, "opened" if done else "sealed")
	art.custom_minimum_size.y = 140
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = TEXTURE_FILTER_NEAREST
	column.add_child(art)
	var caption := title + ("   ·   已结算" if done else "   ·   待结算")
	for label: Label in [UI.label(caption, 20, GOLD if done else DIM), UI.label(note, 17)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)

func _row(title: String, note: String, status: String, done: bool, icon: Texture2D = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_card(done).add_child(row)
	if icon: _picture(row, icon, 46, done)
	row.add_child(UI.label(title, 17, GOLD if done else Color("#e0eae5")))
	var info := UI.label(note, 15, DIM)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(info)
	if status: row.add_child(UI.label(status, 16, MINT if done else DIM))
	return row

func _picture(row: HBoxContainer, texture: Texture2D, width: int, done: bool) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size.x = width
	if not done: icon.modulate = Color("#6c838a")
	row.add_child(icon)
