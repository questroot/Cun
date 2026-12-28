extends Sprite2D

const ART := preload("res://assets/fudi/jeweler.png")
const FOOT := Vector2(468, 1108)
const TITLE := "宝石商人 · 琢玉"

var game

func _init(scene: Control) -> void:
	game = scene
	texture = ART
	offset = Vector2(0, -28)
	scale = Vector2(2, 2)
	position = FOOT
	game.world_canvas.draw.connect(_draw_name)
	refresh()

func refresh() -> void:
	visible = game.region == "quarry" and not game.boss_room.active

func _draw_name() -> void:
	if not visible: return
	z_index = 3 if FOOT.y >= game.player_foot.y else 1
	flip_h = game.player_foot.x < FOOT.x
	game.world_canvas.draw_ellipse(FOOT, 31, 10, Color("#24192b75"))
	if game.player_foot.distance_to(FOOT) >= 140:
		game.draw_field_label(FOOT - Vector2(0, 126), TITLE, 18, Color("#b5ffe6"))
	else:
		game.draw_interaction(FOOT, "琢玉 · 切割宝石", game.focus.get("kind") == "jeweler")

func target() -> Dictionary:
	if not is_visible_in_tree(): return {}
	var distance: float = game.player_foot.distance_to(FOOT)
	if distance >= 90: return {}
	return {"kind": "jeweler", "name": "琢玉 · 切割宝石", "distance": distance}
