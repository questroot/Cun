extends RefCounted
## Native 96px cells, nearest filtering. Combat resolves damage.
const SIZE := 96
const DURATIONS := [0.09,0.07,0.05,0.10,0.08,0.08,0.10,0.13]
const LIFETIME := 0.70
const ORIGINAL_ATLAS := "res://assets/effects/pixel/%s.png"
const FUDI_ATLAS := "res://assets/effects/fudi-pixelfx/%s.png"
const CUE_ART := preload("res://assets/effects/fudi-pixelfx/warning-pattern.png")
const LIGHTNING := preload("res://assets/fudi/lightning.png")
enum Bolt { SPELL, CLOUD, FIST, STONE, CHARGE, SPARKS }
# First cell, anchor height and time for the twelve frames of each strip.
const BOLTS := [
	[Rect2(0, 0, 112, 224), 206, 0.62],
	[Rect2(0, 224, 112, 144), 11, 0.62],
	[Rect2(0, 368, 56, 80), 65, 0.42],
	[Rect2(0, 448, 24, 24), 12, 0.48],
	[Rect2(0, 472, 36, 36), 18, 0.36],
	[Rect2(0, 508, 32, 32), 16, 0.30],
]
static var textures: Dictionary = {}

## Which status aura stands for which battle effect key.
const STATUS_BY_EFFECT := {"stun": "status-stun", "shield": "status-shield", "damage_up": "status-buff", "damage_down": "status-poison"}

static func texture(key: String, use_fudi_art: bool = true) -> Texture2D:
	var cache_key := "fudi/" + key if use_fudi_art else key
	if not textures.has(cache_key):
		textures[cache_key] = load((FUDI_ATLAS if use_fudi_art else ORIGINAL_ATLAS) % key)
	return textures[cache_key]

## First active status on a battle unit, empty when nothing is applied.
static func status_for(unit) -> String:
	if unit == null:
		return ""
	for effect: String in STATUS_BY_EFFECT:
		if unit.has_effect(effect):
			return STATUS_BY_EFFECT[effect]
	return ""

static func frame_at(age: float) -> int:
	var cursor := 0.0
	for i in range(8):
		cursor += DURATIONS[i]
		if age < cursor: return i
	return 7

static func draw(canvas: CanvasItem, key: String, position: Vector2, age: float, scale: Vector2 = Vector2.ONE, angle: float = 0.0, tint: Color = Color.WHITE, loop: bool = false, use_fudi_art: bool = true) -> void:
	var art := texture(key, use_fudi_art)
	if art == null: return
	var frame: int = int(floor(age / 0.12)) % 8 if loop else frame_at(age)
	var pixel_scale := Vector2(maxf(1,roundf(scale.x)),maxf(1,roundf(scale.y)))
	canvas.draw_set_transform(position.round(),angle,pixel_scale)
	canvas.draw_texture_rect_region(art,Rect2(-Vector2.ONE*48,Vector2.ONE*SIZE),Rect2(frame*SIZE,0,SIZE,SIZE),tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_quake_wave(canvas: CanvasItem, position: Vector2, age: float, radius: float, tint: Color) -> void:
	draw(canvas, "attack-quake-wave", position, age, Vector2(radius / 42.0, radius / 54.0), 0.0, tint)

static func draw_chain(canvas: CanvasItem, origin: Vector2, target: Vector2, age: float) -> void:
	if age >= 0.3: return
	var side := origin.direction_to(target).orthogonal()
	var arc := PackedVector2Array()
	for i in 9:
		var point := origin.lerp(target, i / 8.0) - Vector2(0, 32)
		if i > 0 and i < 8: point += side * (posmod(i * 11 + floori(age * 24) * 7, 23) - 11)
		arc.append(point.round())
	var alpha := 1.0 - smoothstep(0.14, 0.3, age)
	canvas.draw_polyline(arc, Color("#4b89ff", alpha), 6)
	canvas.draw_polyline(arc, Color("#e7ffff", alpha), 2)
	draw_lightning(canvas, Bolt.SPARKS, arc[-1], age)

static func draw_fire_whirl(canvas: CanvasItem, center: Vector2, radius: float, age: float) -> void:
	var t := minf(age / LIFETIME, 1.0)
	var tint := Color(1, 1, 1, 1.0 - smoothstep(0.4, 1.0, t))
	for i in 6:
		var angle := i * TAU / 6.0 + t * PI
		var offset := Vector2.from_angle(angle) * radius * smoothstep(0.0, 0.75, t)
		draw(canvas, "proc-echo", center + offset, age, Vector2.ONE, angle, tint)

static func draw_rare_drop(canvas: CanvasItem, position: Vector2, cycle: float, tint: Color) -> void:
	var age := cycle * (0.96 / 1.25) + fposmod(position.x * 0.011 + position.y * 0.007, 0.96)
	draw(canvas, "loot-beam", position - Vector2(0, 80), age, Vector2(2, 2), 0.0, tint, true)
	draw(canvas, "loot-glint", position - Vector2(0, 56), age, Vector2.ONE, 0.0, tint.lerp(Color.WHITE, 0.24), true)

static func cue_fill(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		uv.append(Vector2(0.04, 0.04) + (point - bounds.position) / bounds.size * 0.92)
	canvas.draw_polygon(points, PackedColorArray([color]), uv, CUE_ART)

static func cue_circle(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(48):
		points.append(center + Vector2.from_angle(TAU * float(i) / 48.0) * radius)
	cue_fill(canvas, points, color)

static func cue_arc(canvas: CanvasItem, center: Vector2, radius: float, start: float, end: float, width: float, color: Color) -> void:
	var sweep := minf(end - start, TAU - 0.002)
	if radius * sweep < 1.0: return
	var steps := maxi(2, ceili(sweep * 10.0))
	var points := PackedVector2Array()
	for i in range(steps + 1):
		points.append(center + Vector2.from_angle(start + sweep * i / steps) * (radius + width * 0.5))
	for i in range(steps, -1, -1):
		points.append(center + Vector2.from_angle(start + sweep * i / steps) * (radius - width * 0.5))
	cue_fill(canvas, points, color)

static func cue_segment(canvas: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var side := a.direction_to(b).orthogonal() * (width * 0.5)
	cue_fill(canvas, PackedVector2Array([a + side, b + side, b - side, a - side]), color)

static func draw_lightning(canvas: CanvasItem, kind: Bolt, point: Vector2, age: float) -> void:
	var strip: Array = BOLTS[kind]
	if age >= strip[2]: return
	var src: Rect2 = strip[0]
	src.position.x = src.size.x * floorf(12.0 * age / strip[2])
	# The weather layer is in screen space. World effects use the 0.8 exploration zoom.
	var scale := 2.0 if kind == Bolt.CLOUD else 2.5
	var pivot := Vector2(src.size.x * 0.5, strip[1])
	canvas.draw_texture_rect_region(LIGHTNING, Rect2(point.round() - pivot * scale, src.size * scale), src)

static func draw_weather(canvas: Control, weather: String, area: Vector2, elapsed: float, boost: float, smooth_graphics: bool) -> void:
	var count := 36 if weather in ["rain","snow","storm"] else (9 if weather == "fog" else 18)
	count += roundi(count * boost * 0.65)
	if weather == "storm":
		draw_lightning(canvas, Bolt.CLOUD, Vector2(area.x * 0.72, 14), fmod(elapsed, 8.0))
	for i in range(0, count, 2 if smooth_graphics else 1):
		var speed := 145.0 if weather in ["rain","storm"] else (20.0 if weather == "snow" else -12.0)
		var point := Vector2(fposmod(i*137.0+elapsed*(16 if weather=="snow" else 35),area.x+160)-80,fposmod(i*79.0+elapsed*speed,area.y+110)-55)
		var scale := Vector2.ONE
		var opacity := 0.65
		if weather == "fog":
			scale = Vector2(4,2)
			opacity = 0.16
		if weather == "storm":
			draw(canvas,"weather-rain",point,elapsed+i*.17,Vector2.ONE,0,Color(1,1,1,0.5 + boost * 0.24),true)
		else:
			draw(canvas, "weather-" + weather, point, elapsed + i * 0.17, scale, 0, Color(1, 1, 1, opacity * (1.0 + boost * 0.45)), true)
