extends VBoxContainer
const UI = preload("res://scripts/scenes/exploration_style.gd")
const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const MOVES := {
	"u": ["破围", "旋身一周，斩向四周敌人。\n被围住时也能击中身后。", "#7bf4d8"],
	"i": ["贯穿", "拉弓向前射出一支金箭。\n穿透沿途敌人，遇墙即止。", "#ffcf81"],
	"o": ["雷击", "锁定前方最近敌人脚下。\n短暂蓄势后，雷击圈内所有敌人。", "#c2adff"],
	"p": ["吞噬", "群影化龙，扑向前方近敌。\n咬合时重创落点周围敌人。", "#ff967d"],
}
var game
var progress: Label
var buttons: Dictionary = {}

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
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		var skin := UI.panel(Color("#112632"))
		skin.border_color = tint.darkened(0.45)
		card.add_theme_stylebox_override("panel", skin)
		row.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		column.add_child(UI.label("%s    %s  ·  %s" % [key.to_upper(), attack.name, move[0]], 22, tint))
		var art := Control.new()
		art.texture_filter = TEXTURE_FILTER_NEAREST
		art.size_flags_vertical = SIZE_EXPAND_FILL
		art.draw.connect(draw_move.bind(art, key))
		column.add_child(art)
		column.add_child(UI.label(move[1], 16))
		column.add_child(UI.label("威力 %d   ·   法力 %d   ·   冷却 %s 秒" % [attack.damage, attack.mana, attack.cooldown], 15, tint))
		var button := UI.button("", learn.bind(key))
		buttons[key] = button
		column.add_child(button)
	visibility_changed.connect(refresh)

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
	progress.text = "可学 %d 招    |    已调查 %d 处地标    ·    开局任选一招，调查满 3、6、9 处各可再学一招。" % [left, count]
	for key: String in buttons:
		var learned: bool = game.cooldowns.has(key)
		buttons[key].disabled = learned or left == 0
		buttons[key].text = "已学会  ·  按 %s 施展" % key.to_upper() if learned else "学习" + game.ATTACKS[key].name

func learn(key: String) -> void:
	if not is_visible_in_tree() or game.cooldowns.has(key) or points(game._visited_total(), game.cooldowns.size()) == 0: return
	game.cooldowns[key] = 0.0
	game.rewards.announce("习得武技", game.ATTACKS[key].name)
	game.sound_requested.emit("discovery")
	refresh()
	game._refresh_ui()
	game.persistence.request_save()
