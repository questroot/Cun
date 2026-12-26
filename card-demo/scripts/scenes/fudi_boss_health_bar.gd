extends RefCounted

const INK := Color("#120f1b")
const IVORY := Color("#fff8cf")
const GOLD := Color("#ffb442")
const HIT_DURATION := 0.58

static func hit(boss: Dictionary, before: int) -> void:
	var loss: int = before - boss.hp
	var start := float(boss.get("hp_trail", before))
	var total := loss
	if boss.has("bar_hit") and boss.bar_hit.age < 0.38:
		total += int(boss.bar_hit.total)
	boss["hp_trail"] = start
	boss["bar_hit"] = {"age": 0.0, "start": start, "total": total,
		"force": clampf(5.0 * loss / boss.max_hp, 0.18, 1.0)}

static func clear(boss: Dictionary) -> void:
	boss.erase("bar_hit")
	boss.erase("hp_trail")

static func tick(boss: Dictionary, delta: float) -> bool:
	var hit_fx: Dictionary = boss.bar_hit
	hit_fx.age += delta
	if hit_fx.age >= HIT_DURATION:
		clear(boss)
		return true
	if hit_fx.age >= 0.41:
		boss.erase("hp_trail")
	else:
		# Hold the old edge briefly, then pull it into the real HP in one sweep.
		boss.hp_trail = lerpf(hit_fx.start, boss.hp, smoothstep(0.14, 0.41, hit_fx.age))
	return false

static func draw(canvas: CanvasItem, bar: Rect2, boss: Dictionary, color: Color) -> void:
	var large := bar.size.y > 10
	var age: float = boss.bar_hit.age if boss.has("bar_hit") else HIT_DURATION
	var flash := 1.0 - smoothstep(0.025, 0.15, age)
	var force: float = boss.bar_hit.force if boss.has("bar_hit") else 0.0
	var kick := (1.0 - smoothstep(0.0, 0.21, age)) * force
	bar.position += (Vector2(-6 * cos(age * 55), 4 * sin(age * 75)) * kick).round()
	var fill := roundf(bar.size.x * float(boss.hp) / boss.max_hp)
	var trail := roundf(bar.size.x * float(boss.get("hp_trail", boss.hp)) / boss.max_hp)
	var cut := bar.position + Vector2(fill, 0)
	canvas.draw_rect(bar.grow(4), INK)
	canvas.draw_rect(bar.grow(2), Color("#a47349").lerp(IVORY, flash))
	canvas.draw_rect(bar, Color("#301b2b"))
	if trail > fill:
		var band := Rect2(cut, Vector2(trail - fill, bar.size.y))
		canvas.draw_rect(band, GOLD.lerp(IVORY, flash))
		canvas.draw_rect(Rect2(cut, Vector2(trail - fill, 2)), IVORY)
	if fill > 0:
		var live := Rect2(bar.position, Vector2(fill, bar.size.y))
		canvas.draw_rect(live, color.darkened(0.4))
		live.size.y -= 3
		canvas.draw_rect(live, color.lerp(IVORY, flash * 0.43))
		live.size.y = 2
		canvas.draw_rect(live, color.lightened(0.48))
	if large:
		for x: float in [bar.position.x, bar.end.x]:
			var center := Vector2(x, bar.get_center().y)
			for i in 7:
				var width := 14 - i * 2
				for side: int in [-1, 1]:
					var y := center.y + side * i * 2
					canvas.draw_rect(Rect2(x - width, y, width * 2, 2), INK)
					if width > 2:
						canvas.draw_rect(Rect2(x - width + 2, y, width * 2 - 4, 2), GOLD)
					if width > 5:
						canvas.draw_rect(Rect2(x - width + 5, y, width * 2 - 10, 2), color.darkened(0.50))
			canvas.draw_rect(Rect2(center - Vector2(3, 2), Vector2(6, 6)), IVORY)
		for step in range(1, 10):
			var x := bar.position.x + step * bar.size.x / 10.0
			canvas.draw_rect(Rect2(x, bar.position.y, 2, 5), Color("#26101b9a"))
	if age < 0.23:
		var length := roundf((4.0 + force * 9.0) * (1.0 - age / 0.23))
		canvas.draw_rect(Rect2(cut - Vector2(2, length), Vector2(4, bar.size.y + 2 * length)), IVORY)
	if large and boss.has("bar_hit"):
		_splinters(canvas, cut + Vector2(0, bar.size.y * 0.5), boss.bar_hit)

static func _splinters(canvas: CanvasItem, point: Vector2, effect: Dictionary) -> void:
	var t: float = effect.age
	var force: float = effect.force
	for i in 5 + roundi(force * 9):
		var u := t / (0.21 + (i % 5) * 0.046)
		if u >= 1.0: continue
		var velocity := Vector2(18 + i * 31 % 81, -66 - i * 23 % 71)
		if i % 3 == 0: velocity.x *= -0.65
		var p := point + (velocity * u + Vector2(0, 78 * u * u)) * (0.46 + force * 0.64)
		var color := IVORY.lerp(Color("#ff541b"), u)
		canvas.draw_rect(Rect2(p.snapped(Vector2(2, 2)), Vector2(6 if u < 0.5 else 2, 2 if i % 2 else 4)), color)
	var font := ThemeDB.fallback_font
	var size := 18 + roundi(5 * force + 7 * (1.0 - smoothstep(0.0, 0.12, t)))
	var alpha := 1.0 - smoothstep(0.31, HIT_DURATION, t)
	var base := (point - Vector2(50, 43 + 24 * smoothstep(0.0, 0.32, t))).round()
	var text := "-%d" % effect.total
	canvas.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, 100, size, 6, Color(INK, alpha))
	canvas.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_CENTER, 100, size, Color(IVORY.lerp(GOLD, t / HIT_DURATION), alpha))

static func draw_meter(panel: Control, boss: Dictionary) -> void:
	var chest := boss.has("art")
	var color := Color("#bb56d1") if chest else Color("#e5394d")
	panel.modulate.a = 1.0 - smoothstep(0.43, HIT_DURATION, boss.bar_hit.age) if boss.hp == 0 else 1.0
	panel.draw_rect(Rect2(4, 0, 512, 51), Color("#100f1de3"))
	draw(panel, Rect2(10, 29, 500, 16), boss, color)
	if not chest and boss.hp > 0:
		var width := roundf(500.0 * boss.poise / boss.max_poise)
		var tint := Color("#9bcbe7") if boss.poise_immune > 0 else IVORY
		if boss.stagger_left > 0:
			width = 500
			tint = GOLD.lerp(IVORY, 0.5 + 0.5 * sin(boss.stagger_left * TAU * 3.0))
		panel.draw_rect(Rect2(8, 49, 504, 9), INK)
		panel.draw_rect(Rect2(10, 51, width, 5), tint)
	var hp := "%d / %d" % [boss.hp, boss.max_hp]
	panel.draw_string_outline(ThemeDB.fallback_font, Vector2(388, 20), hp, HORIZONTAL_ALIGNMENT_RIGHT, 116, 16, 4, INK)
	panel.draw_string(ThemeDB.fallback_font, Vector2(388, 20), hp, HORIZONTAL_ALIGNMENT_RIGHT, 116, 16, IVORY)
