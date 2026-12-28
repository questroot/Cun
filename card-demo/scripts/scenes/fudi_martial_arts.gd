extends VBoxContainer
const UI = preload("res://scripts/scenes/exploration_style.gd")
const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const MOVES := {
	"u": ["破围", "旋身一周，同时击中前后敌人。", "#7bf4d8"],
	"i": ["贯穿", "金箭穿透沿途敌人，遇墙即止。", "#ffcf81"],
	"o": ["雷击", "锁定脚下，蓄力后雷击圈内敌人。", "#c2adff"],
	"p": ["吞噬", "群影化龙，咬合时重创圈内敌人。", "#ff967d"],
}
var game
var progress: Label
var buttons: Dictionary = {}
var titles: Dictionary[String, Label] = {}
var cards: Dictionary[String, PanelContainer] = {}

static func points(visited: int, skill_count: int) -> int:
	# The three starting skills cost no points.
	return 1 + int(visited >= 3) + int(visited >= 6) + int(visited >= 9) - (skill_count - 3)

func _init() -> void:
	name = "武学"

func setup(scene: Control) -> void:
	game = scene
	add_theme_constant_override("separation", 12)
	progress = UI.label("", 18, Color("#f4daa0"))
	add_child(progress)
	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	for key: String in MOVES:
		var move: Array = MOVES[key]
		var attack: Dictionary = game.ATTACKS[key]
		var tint := Color(move[2])
		var card := PanelContainer.new()
		cards[key] = card
		card.mouse_filter = MOUSE_FILTER_STOP
		card.set_drag_forwarding(game.skills.drag_skill.bind(key, card), Callable(), Callable())
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		var skin := UI.panel(Color("#112632"))
		skin.border_color = tint.darkened(0.45)
		card.add_theme_stylebox_override("panel", skin)
		row.add_child(card)
		var column := VBoxContainer.new()
		column.mouse_filter = MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		titles[key] = UI.label("", 22, tint)
		column.add_child(titles[key])
		var art := Control.new()
		art.mouse_filter = MOUSE_FILTER_IGNORE
		art.texture_filter = TEXTURE_FILTER_NEAREST
		art.size_flags_vertical = SIZE_EXPAND_FILL
		art.draw.connect(draw_move.bind(art, key))
		column.add_child(art)
		column.add_child(UI.label(move[1] + "\n" + game.skills.range_text(key), 16))
		column.add_child(UI.label("威力 %d   ·   法力 %d   ·   冷却 %s 秒" % [attack.damage, attack.mana, attack.cooldown], 15, tint))
		var button := UI.button("", learn.bind(key))
		buttons[key] = button
		column.add_child(button)
	visibility_changed.connect(_toggle_page)

func _toggle_page() -> void:
	var opened := is_visible_in_tree()
	# Keep the live bar reachable below the journal's full-screen mouse blocker.
	game.journal.position.y = 12 if opened else 40
	game.journal.size.y = 610 if opened else 640
	game.hud.modal_shade.offset_bottom = -90 if opened else 0
	refresh()

func draw_move(art: Control, key: String) -> void:
	var foot := Vector2(art.size.x * (0.5 if key == "u" else 0.28), art.size.y * 0.89)
	var frame: int = Hero.ACTION[key] * 48 + {"u": 1, "i": 2, "o": 3, "p": 4}[key]
	VFX.draw(art, "attack-seal", foot - Vector2(0, 14), 0, Vector2(2, 1), 0, Color(MOVES[key][2], 0.45))
	if key == "u": game.PlayerVFX.draw_whirl(art, foot, 0.155, false, 2.0)
	if key == "p": game.PlayerVFX.draw_dragon(art, foot + Vector2(124, -86), 4, Vector2.RIGHT, 1.0)
	game.model.draw_demo(art, foot, frame)
	match key:
		"u":
			game.PlayerVFX.draw_whirl(art, foot, 0.155, true, 2.0)
		"i":
			VFX.draw(art, "attack-stream", foot + Vector2(77, -75), 0.12, Vector2(2, 1), 0, Color(1.5, 1.3, 0.44))
			VFX.draw(art, "attack-arrow", foot + Vector2(98, -75), 0.14, Vector2(2, 2))
		"o":
			VFX.draw(art, "attack-seal", foot + Vector2(128, -29), 0, Vector2(2, 1))
			VFX.draw(art, "attack-thunder", foot + Vector2(128, -84), 0, Vector2(2, 2))

func refresh() -> void:
	if not is_visible_in_tree(): return
	var count: int = game._visited_total()
	var left := points(count, game.cooldowns.size())
	progress.text = "可学 %d 招  ·  已调查 %d 处  ·  满 3、6、9 处各可再学一招    |    拖动已学卡片到底栏，或在栏内换位" % [left, count]
	for key: String in buttons:
		var learned: bool = game.cooldowns.has(key)
		var cap: String = game.skills.binding(key)
		titles[key].text = ("%s    " % cap if learned else "") + "%s  ·  %s" % [game.ATTACKS[key].name, MOVES[key][0]]
		cards[key].mouse_default_cursor_shape = CURSOR_DRAG if learned else CURSOR_ARROW
		buttons[key].mouse_filter = MOUSE_FILTER_IGNORE if learned else MOUSE_FILTER_STOP
		buttons[key].disabled = learned or left == 0
		buttons[key].text = "已学会  ·  按 %s 施展" % cap if learned else "学习" + game.ATTACKS[key].name

func learn(key: String) -> void:
	if not is_visible_in_tree() or game.cooldowns.has(key) or points(game._visited_total(), game.cooldowns.size()) == 0: return
	game.cooldowns[key] = 0.0
	game.rewards.announce("习得武技", game.ATTACKS[key].name)
	game.sound_requested.emit("discovery")
	refresh()
	game._refresh_ui()
	game.persistence.request_save()
