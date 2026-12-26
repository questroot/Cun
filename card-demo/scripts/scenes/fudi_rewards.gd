extends Node2D
## Exploration time drives both the lettering and the light on the hero.
const DURATION := 1.65
const GOLD := Color("#ffdd8e")
const INK := Color("#14202b")
const STAR := preload("res://assets/effects/fudi-pixelfx/pickup-star.png")
const FLIGHT := 0.56
const BURST := 0.72
const TRAIL := [Color("#fff7ab"), Color("#ffaf4d"), Color("#72ffd3"), Color("#65c8ff"), Color("#ba93ff"), Color("#ff8dbb")]
var pending: Array[Dictionary] = []
var meteors: Array[Dictionary] = []
var age := 0.0

func announce(caption: String, title: String) -> void:
	pending.append({"caption": caption, "title": title})

# Launch in world space immediately, even if another reward occupies the banner.
func launch_star(origin: Vector2, foot: Vector2) -> void:
	meteors.append({"origin": origin, "side": -1 if origin.x < foot.x else 1, "age": 0.0})
	if pending.is_empty():
		age = -FLIGHT

func draw_meteors(canvas: Node2D, foot: Vector2) -> void:
	var target := foot - Vector2(0, 52)
	for star in meteors:
		var origin: Vector2 = star.origin
		var t: float = star.age
		var start := origin + Vector2(190 * star.side, -26)
		var end := target + Vector2(78 * star.side, -190)
		var head := origin.bezier_interpolate(start, end, target, minf(t / FLIGHT, 1.0))
		for i in range(18, 0, -1):
			var past := (t - i * 0.016) / FLIGHT
			if past < 0 or past > 1: continue
			var point := origin.bezier_interpolate(start, end, target, past)
			var size := Vector2.ONE * 2.5 * ceilf((19 - i) * 0.25)
			var pos := (point - size * 0.5).snapped(Vector2.ONE * 2.5)
			var tint: Color = TRAIL[floori((i - 1) / 3.0)]
			canvas.draw_rect(Rect2(pos, size), tint)
			if i % 3 == 0:
				var fleck := pos + Vector2(-5 if i % 2 else 10, 5 + i)
				canvas.draw_rect(Rect2(fleck, Vector2(2.5, 2.5)), tint)
		var frame := int(t / 0.06) % 4 if t < FLIGHT else 4 + int((t - FLIGHT) / BURST * 16)
		var cell := Rect2(frame * 112, 0, 112, 112)
		canvas.draw_texture_rect_region(STAR, Rect2(head.round() - Vector2(140, 140), cell.size * 2.5), cell)

func clear(hero: Sprite2D) -> void:
	pending.clear()
	meteors.clear()
	age = 0.0
	hide()
	hero.set_reward_progress(1.0)

func tick(hero: Sprite2D, foot: Vector2, delta: float) -> void:
	for i in range(meteors.size() - 1, -1, -1):
		meteors[i].age += delta
		if meteors[i].age >= FLIGHT + BURST: meteors.remove_at(i)
	if pending.is_empty(): return
	age += delta
	if age < 0: return
	if age >= DURATION:
		pending.pop_front()
		if pending.is_empty():
			clear(hero)
			return
		age = 0.0
	show()
	hero.set_reward_progress(age / DURATION)
	# Keep the top corners clear for the weather label and minimap.
	var y := foot.y - 152 if foot.y > 246 else foot.y + 78
	var right := lerpf(794, 1068, smoothstep(265, 340, y))
	position = Vector2(clampf(foot.x, 180, right), y).round()
	queue_redraw()

func _draw() -> void:
	var entry := pending.front() as Dictionary
	var font := ThemeDB.fallback_font
	var rise := smoothstep(0.0, 0.28, age)
	var exit := smoothstep(DURATION - 0.30, DURATION, age)
	modulate.a = smoothstep(0.0, 0.12, age) * (1.0 - exit)
	var top := roundf(12 * (1.0 - rise) - 24 * exit - 6 * age)
	var title: String = entry.title
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	var caption: String = entry.caption
	var gap := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x * 0.5 + 10
	var span := roundf(maxf(width * 0.5 + 32, gap + 40) * rise)
	# Tapered ink wash, gold rules and a jade lozenge at each end.
	for i in 6:
		draw_rect(Rect2(-span + i * 4, top - 34 + i * 2, maxf(0, span * 2 - i * 8), 62 - i * 4), Color("#0c19273d"))
	for side in [-1, 1]:
		var point := Vector2(side * span, top - 17)
		if span > gap:
			draw_line(Vector2(side * gap, point.y), point, GOLD, 2)
		for j in 4:
			draw_rect(Rect2(point + Vector2(-7 + j * 2, -1 - j * 2), Vector2(14 - j * 4, 2 + j * 4)), GOLD)
		draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), Color("#48baaf"))
	draw_string_outline(font, Vector2(-160, top - 12), caption, HORIZONTAL_ALIGNMENT_CENTER, 320, 15, 4, INK)
	draw_string(font, Vector2(-160, top - 12), caption, HORIZONTAL_ALIGNMENT_CENTER, 320, 15, GOLD)
	var x := -roundf(width * 0.5)
	for i in title.length():
		var t := smoothstep(0.0, 0.23, age - i * 0.026)
		var offset := Vector2(x, top + 17 + roundf(24 * (1.0 - t)))
		var color := Color("#7be7e4").lerp(Color("#fff4ca"), t)
		draw_string_outline(font, offset, title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 5, Color(INK, t))
		draw_string(font, offset, title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(color, t))
		x += font.get_string_size(title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
