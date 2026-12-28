extends RefCounted

const CAT := preload("res://assets/fudi/routes/guide-cat.png")
const CELL := Vector2(32, 26)
var foot := Vector2(2260, 2336)
var direction := Vector2.ZERO
var elapsed := 0.0

func tick(game, delta: float, target: Vector2) -> void:
	elapsed += delta
	# Pass below the dial labels, then stop west of the beacon clear of the pot.
	var goal := target + Vector2(98 if target == game.FieldEvents.MIRROR else -98,
		22 if target == game.FieldEvents.BEACON else 76)
	var before := foot
	if foot.distance_to(game.player_foot) < 530 or goal.distance_to(game.player_foot) < 330:
		foot = foot.move_toward(goal, delta * 248.0)
	direction = foot - before

func draw(game, lift := 0.0) -> void:
	if not game.visible_world().grow(70).has_point(foot): return
	var canvas: Control = game.world_canvas
	var row := 0 if direction.is_zero_approx() else (2 if absf(direction.y) > absf(direction.x) else 1)
	var frame := int(elapsed * (5 if row == 0 else 12)) % 6
	var flip := -1 if direction.x < 0.0 else 1
	var pos: Vector2 = (foot * game.WORLD_ZOOM).round() / game.WORLD_ZOOM
	canvas.draw_ellipse(pos, 26, 7, Color("#140f23a0"))
	canvas.draw_set_transform(pos - Vector2(0, lift), 0, Vector2(flip, 1))
	canvas.draw_texture_rect_region(CAT, Rect2(Vector2(-16, -24) * 2.5, CELL * 2.5), Rect2(Vector2(frame, row) * CELL, CELL))
	canvas.draw_set_transform(Vector2.ZERO)
