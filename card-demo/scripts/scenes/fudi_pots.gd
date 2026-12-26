extends RefCounted

const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const SHEET := preload("res://assets/fudi/pots.png")
# The index of each roadside pot is its bit in the region's save.
const POINTS := {
	"grove": [Vector2(716, 1148), Vector2(1610, 692), Vector2(2728, 1012)],
	"post": [Vector2(704, 1370), Vector2(1610, 1784), Vector2(2804, 724)],
	"quarry": [Vector2(736, 1220), Vector2(1934, 668), Vector2(2950, 1772)],
	"ruins": [Vector2(700, 1446), Vector2(2000, 1828), Vector2(3092, 760)],
	"refuge": [Vector2(806, 1424), Vector2(2052, 772), Vector2(3184, 2028)],
	"wetland": [Vector2(822, 1400), Vector2(2080, 685), Vector2(3416, 1676)],
	"causeway": [Vector2(880, 1240), Vector2(2294, 2008), Vector2(3632, 858)],
	"kilnwood": [Vector2(832, 1612), Vector2(2184, 636), Vector2(3690, 2088)],
	"archive": [Vector2(876, 1524), Vector2(2310, 2188), Vector2(3740, 860)],
	"snowridge": [Vector2(936, 1632), Vector2(2464, 810), Vector2(3920, 2180)],
}
const CENTER := Vector2(0, 25)
const PIXEL := 2.5 # 2 screen pixels at the world's 0.8 zoom.
const LIFETIME := 1.1
const CLEARANCE_SQ := 95 * 95

var targets: Array[Dictionary] = []
var breaks: Array[Dictionary] = []

static func reserved(id: String, point: Vector2) -> bool:
	for foot: Vector2 in POINTS[id]:
		if foot.distance_squared_to(point) < CLEARANCE_SQ: return true
	return false

func enter_region(id: String, broken: int, chests: Array) -> void:
	breaks.clear()
	targets.clear()
	for i in POINTS[id].size():
		if (broken & (1 << i)) != 0: continue
		var foot: Vector2 = POINTS[id][i]
		# Older saves could already have a chest here. Leave its space free.
		if chests.any(func(box: Dictionary) -> bool: return foot.distance_squared_to(box.position) < CLEARANCE_SQ): continue
		targets.append({"position": foot, "pot_bit": 1 << i, "hp": 1, "hit_height": CENTER.y, "hit_radius": 23})

func smash(game, pot: Dictionary, direction: Vector2) -> void:
	var foot: Vector2 = pot.position
	if direction == Vector2.ZERO:
		direction = game.player_foot.direction_to(foot)
		if direction == Vector2.ZERO: direction = game.facing
	targets.erase(pot)
	game.states[game.region].broken_pots |= pot.pot_bit
	breaks.append({"foot": foot, "direction": direction, "age": 0.0})
	game.enemy_feedback.strike(foot - CENTER, direction, 2.4)
	game.sound_requested.emit("pot_break")
	game.world_events.autumn_drop(foot)
	game.persistence.request_save()

func tick(delta: float) -> void:
	for i in range(breaks.size() - 1, -1, -1):
		breaks[i].age += delta
		if breaks[i].age >= LIFETIME: breaks.remove_at(i)

static func _on_grid(canvas: CanvasItem, point: Vector2) -> Vector2:
	var view := canvas.get_global_transform()
	return view.affine_inverse() * (view * point).snapped(Vector2(2, 2))

static func draw_pot(canvas: CanvasItem, foot: Vector2, cracked: bool) -> void:
	canvas.draw_set_transform(_on_grid(canvas, foot), 0, Vector2.ONE * PIXEL)
	canvas.draw_texture_rect_region(SHEET, Rect2(-12, -4, 24, 8), Rect2(0, 24, 24, 8), Color(0.5, 0.5, 0.75, 0.62))
	canvas.draw_texture_rect_region(SHEET, Rect2(-12, -23, 24, 24),
		Rect2(24 if cracked else 0, 0, 24, 24), Color(1.6, 1.4, 1.2) if cracked else Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)

func draw_breaks(canvas: CanvasItem) -> void:
	for burst: Dictionary in breaks:
		var age: float = burst.age
		var foot: Vector2 = burst.foot
		var direction: Vector2 = burst.direction
		if age < 0.03:
			draw_pot(canvas, foot + direction * 4, true)
		if age < 0.18:
			VFX.draw(canvas, "impact-enemy", foot - CENTER, age * VFX.LIFETIME / 0.18, Vector2.ONE, direction.angle())
		if age < 0.03: continue
		var t := age - 0.03
		var fade := 1.0 - smoothstep(0.76, LIFETIME, age)
		for i in 10:
			# Different flight times under the same gravity, then a short bounce.
			var flight := 0.3 + (i * 7 % 10) * 0.034
			var bounce := clampf(t - flight, 0.0, flight * 0.32)
			var travel := minf(t, flight) + 0.45 * bounce
			var height := (flight - t) * (CENTER.y / flight + 540 * t) if t < flight else 540 * bounce * (flight * 0.32 - bounce)
			var ray := direction.rotated(i * TAU / 10)
			var point := _on_grid(canvas, foot + (direction * 72 + ray * Vector2(158, 94)) * travel)
			canvas.draw_rect(Rect2(point - Vector2(5, 0), Vector2(10, PIXEL)), Color(0.07, 0.04, 0.1, 0.42 * fade))
			var spin := snappedf(travel * (16 + i) + ray.angle(), PI / 2)
			canvas.draw_set_transform(point - Vector2(0, snappedf(height, PIXEL)), spin, Vector2.ONE * PIXEL)
			var chip := i % 6
			canvas.draw_texture_rect_region(SHEET, Rect2(-4, -4, 8, 8),
				Rect2(48 + (chip % 2) * 8, floori(chip / 2.0) * 8, 8, 8), Color(1, 1, 1, fade))
			canvas.draw_set_transform(Vector2.ZERO)
