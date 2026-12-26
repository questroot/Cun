extends RefCounted
## Two planes sharing a 15-frame loop on the expedition's 1.25 s visual clock.
enum { SMALL, MEDIUM, LARGE }
const SHEET := preload("res://assets/fudi/backfire.png")
const CELL := Vector2(64, 64)

static func draw(canvas: CanvasItem, anchor: Vector2, clock: float, power: float, size: int, front: bool, alpha: float = 1.0) -> void:
	var frame := floori(clock * 12.0) % 15
	var row := (size * 5 + roundi(power * 4)) * 2 + int(front)
	var view := canvas.get_global_transform()
	var point := view.affine_inverse() * (view * anchor).snapped(Vector2(2, 2))
	canvas.draw_set_transform(point, 0.0, Vector2.ONE * 2.5)
	canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(-32, -60), CELL),
		Rect2(Vector2(frame, row) * CELL, CELL), Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
