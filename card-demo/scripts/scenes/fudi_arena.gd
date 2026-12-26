extends Node

const Boss = preload("res://scripts/scenes/boss_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const MONUMENT := Vector2(680, 1200)
const PAIRS := {"火与冰": ["H06", "H05"], "林与刃": ["H02", "H01"], "潮与夜": ["H07", "H08"]}
const RUSH := "八首领连战"
var game
var active := false
var match_game
var records := {}
var buttons := {}
var layer: CanvasLayer
var panel: ColorRect
var report: Label

func _ready() -> void:
	if active: return
	game = get_parent()
	game.world_canvas.draw.connect(_draw_monument)
	layer = CanvasLayer.new()
	layer.layer = 121
	add_child(layer)
	panel = ColorRect.new()
	panel.color = Color("#06101ddd")
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.hide()
	layer.add_child(panel)
	var card := PanelContainer.new()
	card.position = Vector2(118, 55)
	card.custom_minimum_size = Vector2(1044, 610)
	card.add_theme_stylebox_override("panel", UI.panel())
	panel.add_child(card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	card.add_child(rows)
	rows.add_child(UI.label("演武试炼     /     击败地图首领后，可在此挑战其幻影", 24, Color("#ffda92")))
	rows.add_child(UI.label("沿用装备、护符和武学，满血满蓝入场。禁用补给与同行。战败或退赛时返回碑前，探索进度与物资保留。", 16))
	rows.add_child(UI.label("单挑重战    ·    首胜获得 2 灵晶、1 玄铁", 18, Color("#a0ddcc")))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	rows.add_child(grid)
	for id: String in Boss.DEFINITIONS: _add_choice(grid, id)
	var headings := HBoxContainer.new()
	rows.add_child(headings)
	var pairs := UI.label("双首领同场    ·    首胜获得 5 灵晶、2 玄铁", 18, Color("#a0ddcc"))
	pairs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headings.add_child(pairs)
	var rush := UI.label("连战    ·    首胜 12 灵晶、6 玄铁", 17, Color("#a0ddcc"))
	rush.custom_minimum_size.x = 244
	headings.add_child(rush)
	var trials := HBoxContainer.new()
	trials.add_theme_constant_override("separation", 10)
	rows.add_child(trials)
	for id: String in PAIRS: _add_choice(trials, id)
	_add_choice(trials, RUSH)
	rows.add_child(UI.label("八连战每轮间回复 50 生命和全部法力。首次战胜「潮与夜」或完成八连战，自动换上染衣秘色「金霞」。", 16))
	report = UI.label("", 19, Color("#ffda92"))
	report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	report.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(report)
	rows.add_child(UI.button("返回碑前    Esc", panel.hide))

func _add_choice(parent: Control, id: String) -> void:
	var button := UI.button("", start.bind(id))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(238, 78)
	button.add_theme_font_size_override("font_size", 17)
	buttons[id] = button
	parent.add_child(button)

func busy() -> bool:
	return match_game != null or (panel != null and panel.visible)

func target() -> Dictionary:
	if not is_inside_tree() or game.region != "grove": return {}
	var distance: float = game.player_foot.distance_to(MONUMENT)
	if distance > 80: return {}
	return {"kind": "arena", "distance": distance, "name": "演武碑 · 演武试炼"}

func _draw_monument() -> void:
	if game.region != "grove": return
	var canvas: Control = game.world_canvas
	var gold := Color("#f6cd83")
	canvas.draw_set_transform(MONUMENT)
	canvas.draw_rect(Rect2(-34, -8, 68, 16), Color("#242939"))
	canvas.draw_rect(Rect2(-32, -8, 64, 3), Color("#9a8470"))
	canvas.draw_rect(Rect2(-28, -14, 56, 6), Color("#687280"))
	canvas.draw_rect(Rect2(-22, -80, 44, 66), Color("#28374a"))
	canvas.draw_rect(Rect2(-18, -76, 36, 58), gold, false, 2)
	canvas.draw_rect(Rect2(-26, -84, 52, 7), Color("#b07f57"))
	canvas.draw_rect(Rect2(-20, -88, 40, 4), gold)
	for side in [-1, 1]:
		canvas.draw_line(Vector2(24 * side, -74), Vector2(31 * side, -35), Color("#dc6753"), 6)
		canvas.draw_rect(Rect2(24 * side - 4, -77, 8, 8), gold)
	canvas.draw_set_transform(Vector2.ZERO)
	game.draw_field_label(MONUMENT + Vector2(0, -39), "武", 26, gold)
	game.draw_field_label(MONUMENT + Vector2(0, 32), "演武碑" if target().is_empty() else "E 演武试炼", 18, gold)

func _input(event: InputEvent) -> void:
	if not busy() or not event is InputEventKey or not event.pressed or event.echo: return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	if match_game != null:
		if match_game._paused() and key in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN]: return
		match_game.control(key)
	elif key == KEY_ESCAPE:
		panel.hide()
	elif key not in [KEY_C, KEY_M, KEY_E, KEY_B, KEY_F8, KEY_V, KEY_F]: return
	get_viewport().set_input_as_handled()

func members(id: String) -> Array:
	if id == RUSH: return Boss.DEFINITIONS.keys()
	if PAIRS.has(id): return PAIRS[id]
	return [id]

func title(id: String) -> String:
	return Boss.DEFINITIONS[id].name if Boss.DEFINITIONS.has(id) else id

func _unlocked(id: String) -> bool:
	for enemy: String in members(id):
		if game.get_node("Bosses").bosses[enemy].hp > 0: return false
	return true

func _total_hp(id: String) -> int:
	var total := 0
	for enemy: String in members(id): total += Boss.max_health(enemy, game.hard_mode)
	return total

func rank(id: String, seconds: float) -> String:
	var dps := _total_hp(id) / seconds
	return "金印" if dps >= 180 else ("银印" if dps >= 110 else "铜印")

func open() -> void:
	if game.finished or game._paused() or target().is_empty(): return
	for id: String in buttons:
		var button: Button = buttons[id]
		button.disabled = not _unlocked(id)
		var line := "尚未通关" if not button.disabled else "未解锁"
		if records.has(id):
			line = "%s   %.2f 秒" % [records[id].rank, records[id].seconds]
			var tint: String = {"金印":"#ffda92", "银印":"#cbebff", "铜印":"#efb08a"}[records[id].rank]
			button.add_theme_color_override("font_color", Color(tint))
		button.text = title(id) + "\n" + line
		var names: Array[String] = []
		for enemy: String in members(id): names.append(title(enemy))
		button.tooltip_text = "%s\n金印 ≤ %.2f 秒     银印 ≤ %.2f 秒" % [" · ".join(names), _total_hp(id) / 180.0, _total_hp(id) / 110.0]
	report.text = "已解锁染衣秘色「金霞」" if game.model.arena_dye else "将鼠标移至挑战上，查看出战首领与金银印时限"
	panel.show()

func start(id: String) -> void:
	if not panel.visible or not _unlocked(id): return
	panel.hide()
	match_game = load("res://scripts/scenes/fudi_arena_match.gd").new()
	match_game.host = self
	match_game.challenge = id
	game.hide()
	layer.add_child(match_game)

func finish(won: bool) -> void:
	var id: String = match_game.challenge
	var seconds := maxf(0.01, match_game.elapsed)
	match_game.queue_free()
	match_game = null
	game.show()
	game.hurt_timer = maxf(1.0, game.hurt_timer)
	var message := "试炼中止，已返回碑前。未损失物资。"
	if won:
		var first := not records.has(id)
		var grade := rank(id, seconds)
		message = "%s  ·  %s  ·  %.2f 秒" % [title(id), grade, seconds]
		if first or seconds < records[id].seconds:
			records[id] = {"seconds": seconds, "rank": grade, "paid": true}
			if not first: message += "  ·  最佳纪录"
			if first:
				var prize := [12, 6] if id == RUSH else ([5, 2] if PAIRS.has(id) else [2, 1])
				game.inventory.crystal += prize[0]
				game.inventory.ore += prize[1]
				message += "  ·  首胜 +%d 灵晶、+%d 玄铁" % prize
				if not game.model.arena_dye and id in ["潮与夜", RUSH]:
					_sync_dye()
					message += "  ·  获得「金霞」"
			game.persistence.request_save()
	open()
	report.text = message

func valid(data: Variant, bosses: Dictionary) -> bool:
	if not data is Dictionary: return false
	for id in data:
		if not buttons.has(id): return false
		for boss_id: String in members(id):
			if bosses[boss_id].hp > 0: return false
		var entry = data[id]
		if not entry is Dictionary or entry.size() != 3 or not entry.get("paid") is bool or not entry.paid: return false
		if not game.Save.number(entry.get("seconds"), 0.01): return false
		if entry.get("rank") not in ["金印", "银印", "铜印"]: return false
	return true

func restore(data: Dictionary) -> void:
	records = data.duplicate(true)
	_sync_dye()

func _sync_dye() -> void:
	var unlocked := records.has("潮与夜") or records.has(RUSH)
	for actor in [game.model, game.interiors.hero, game.interiors.reflection, game.equipment.equipped_portrait]:
		actor.arena_dye = unlocked
	game.equipment.sync_appearance()
