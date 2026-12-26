extends RefCounted
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
const Hero := preload("res://scripts/scenes/fudi_hero.gd")
const SHADOWS := preload("res://assets/fudi/ink-vortex.png")
const DRAGON := preload("res://assets/fudi/ink-dragon.png")
const FLIGHT := Hero.FRAME_ENDS.p[4] - Hero.FRAME_ENDS.p[3]
const WHIRL := preload("res://assets/fudi/whirl.png")
const EDGES := ["attack-dawn", "attack-tide", "attack-eclipse"]
const COLORS := [Color("#ffdb87"), Color("#8fffff"), Color("#ffa2bc")]

static func draw_dash(canvas: Control, foot: Vector2, trail: Array[Dictionary], age: float, perfect: bool) -> void:
	var scale := Hero.BASE_SCALE
	var tint := Color(1.7, 1.3, 0.5) if perfect else Color(0.38, 1.8, 3.2)
	for echo: Dictionary in trail:
		var frame: int = echo.frame
		var source := Vector2(frame % 16, frame / 16) * Hero.DODGE_CELL
		tint.a = 0.55 * (1.0 - smoothstep(0.01, 0.21, age - echo.age))
		var dest := Rect2(echo.point - Hero.DODGE_FOOT * scale, Hero.DODGE_CELL * scale)
		canvas.draw_texture_rect_region(Hero.DODGE_ART, dest, Rect2(source, Hero.DODGE_CELL), tint)
	var start: Vector2 = trail[0].point
	if foot.distance_squared_to(start) < 64.0: return
	var side := start.direction_to(foot).orthogonal()
	var fade := 1.0 - smoothstep(0.12, 0.28, age)
	for i in 6:
		var drift := Vector2(0, 17 + i * 11) + side * (22 if i % 2 else -22)
		var a := start.lerp(foot, 0.61 * (1.0 - fade) + (i % 3) * 0.11) - drift
		var b := foot - drift
		var color := Color("#ffbf4e" if perfect else "#50ede3", fade * 0.76)
		var width := side * (2.0 if i % 2 else 3.0)
		canvas.draw_colored_polygon(PackedVector2Array([a, b + width, b - width]), color)
		canvas.draw_line(a.lerp(b, 0.4), b, Color("#fffce0", fade), 1.5)

static func draw_evade(canvas: Node2D, foot: Vector2, age: float) -> void:
	var opacity := 1.0 - smoothstep(0.30, 0.55, age)
	var point := foot - Vector2(0, 148 + 36 * age)
	var gold := Color("#ffe59b", opacity)
	VFX.draw(canvas, "loot-glint", point + Vector2(0, 49), age * 1.3, Vector2(2, 2), 0, gold)
	var font := ThemeDB.fallback_font
	canvas.draw_string_outline(font, point - Vector2(48, 0), "闪 避", HORIZONTAL_ALIGNMENT_CENTER, 96, 22, 5, Color("#30211d", opacity))
	canvas.draw_string(font, point - Vector2(48, 0), "闪 避", HORIZONTAL_ALIGNMENT_CENTER, 96, 22, gold)

static func draw_whirl(canvas: CanvasItem, point: Vector2, age: float, front: bool, scale := 2.5) -> void:
	var frame := floori(16.0 * age / VFX.LIFETIME)
	var cell := Vector2(144, 136)
	var rect := Rect2(point.round() - Vector2(72, 104) * scale, cell * scale)
	canvas.draw_texture_rect_region(WHIRL, rect, Rect2(Vector2(frame, int(front)) * cell, cell))

static func draw_shot(canvas: Control, shot: Dictionary, age: float) -> void:
	var angle: float = shot.velocity.angle()
	var dir: Vector2 = shot.velocity.normalized()
	var arrow: bool = shot.fx == "attack-arrow"
	var prism: bool = shot.fx == "attack-bolt-prism"
	var tint := Color(1.55, 1.26, 0.43) if arrow else Color(1.4, 0.76, 1.0) if prism else Color.WHITE
	var scale := 1.0 if prism else 2.0
	var launch := maxf(0, 1 - age / 0.12)
	var point: Vector2 = shot.position + (dir * (62 if arrow else 17) - Vector2(0, 46 if arrow else 34)) * launch
	tint.a = 1 - launch
	VFX.draw(canvas, "attack-stream", point - dir * 38 * scale, age * 3, Vector2(scale, 1), angle, tint, true)
	if arrow:
		VFX.draw(canvas, shot.fx, point - dir * 74, age * 2, Vector2(2, 2), angle, Color.WHITE, true)
	else:
		VFX.draw(canvas, shot.fx, point, age * 2, Vector2.ONE * scale, angle, Color.WHITE, true)

static func draw_dragon(canvas: CanvasItem, point: Vector2, frame: int, dir: Vector2, scale: float) -> void:
	var side := -1.0 if dir.x < 0 else 1.0
	canvas.draw_set_transform(point.round(), (dir * side).angle(), Vector2(side, 1) * scale)
	canvas.draw_texture_rect_region(DRAGON, Rect2(-138, -65, 192, 128), Rect2(frame * 192, 0, 192, 128))
	canvas.draw_set_transform(Vector2.ZERO)

static func _gather(canvas: CanvasItem, foot: Vector2, age: float, front: bool) -> void:
	var frame := clampi(floori(20 * (age + Hero.FRAME_ENDS.p[4]) / Hero.FRAME_ENDS.p[3]), 0, 19)
	var dest := Rect2(foot.round() - Vector2(96, 120) * 2.5, Vector2(192, 156) * 2.5)
	canvas.draw_texture_rect_region(SHADOWS, dest, Rect2(frame * 192, int(front) * 156, 192, 156))

static func draw_ground(canvas: Control, effect: Dictionary, foot: Vector2) -> void:
	var age: float = VFX.LIFETIME - effect.life
	var dir: Vector2 = effect.facing
	var angle := dir.angle()
	var point: Vector2 = effect.position
	var radius: float = effect.radius
	var alpha := 0.5 * maxf(0.0, 1.0 - age / 0.23)
	match effect.kind:
		"j":
			if alpha > 0:
				var half_arc := acos(0.15)
				VFX.cue_arc(canvas, point, radius, angle - half_arc, angle + half_arc, 3, Color(COLORS[effect.combo], alpha))
			VFX.draw(canvas, effect.fx, point + dir * radius * 0.46 - Vector2(0, 47), age * 1.35, Vector2.ONE * 2, angle)
		"k":
			var color := Color(1.6, 0.72, 1.0) if effect.fx == "attack-cast-prism" else Color(0.65, 1.45, 1.2)
			color.a = maxf(0.0, 1.0 - age * 2.2)
			VFX.draw(canvas, "attack-seal", point, age * 2, Vector2.ONE * 2, 0, color, true)
		"l":
			var tint := Color(1.55, 1.04, 0.52) if effect.fx == "attack-quake-crag" else Color.WHITE
			if alpha > 0:
				VFX.cue_arc(canvas, point, radius, 0, TAU, 3, Color(tint, alpha))
			VFX.draw_quake_wave(canvas, point, age, radius, tint)
			VFX.draw(canvas, "attack-spires", point - Vector2(0, 18), age, Vector2.ONE * (radius / 43.0), 0, tint)
			VFX.draw(canvas, effect.fx, point - Vector2(0, 18), age, Vector2.ONE * 3)
		"u":
			if alpha > 0:
				VFX.cue_arc(canvas, point, radius, 0, TAU, 3, Color("#75f6eb", alpha))
			draw_whirl(canvas, point, age, false)
			VFX.draw(canvas, effect.fx, point - Vector2(0, 45), age, Vector2(5, 5))
		"p":
			if not effect.has("origin"):
				_gather(canvas, foot, age, false)
			elif age < 0:
				VFX.draw(canvas, "attack-seal", point, age + FLIGHT, Vector2(3, 2), 0, Color("#ff905b"))
			else:
				VFX.draw_quake_wave(canvas, point, age, radius, Color("#ff7344"))
		"o":
			var glow := Color(1.13, 0.86, 1.3, minf(1.0, (VFX.LIFETIME - age) * 2.5))
			if alpha > 0:
				VFX.cue_arc(canvas, point, radius, 0, TAU, 3, Color("#c2adff", minf(0.7, alpha)))
			VFX.draw(canvas, "attack-seal", point - Vector2(0, 27), age * 2 + 0.48, Vector2(3, 4), 0, glow, true)
			if age >= 0:
				VFX.draw_quake_wave(canvas, point, age, radius, glow)
				VFX.draw_lightning(canvas, VFX.Bolt.SPELL, point, age)

static func draw_front(canvas: Node2D, effect: Dictionary, foot: Vector2) -> void:
	var age: float = VFX.LIFETIME - effect.life
	var dir: Vector2 = effect.facing
	var point: Vector2 = effect.position
	match effect.kind:
		"j":
			var scale := 3 if effect.radius > 150 else 2
			var edge: Vector2 = point + dir * effect.radius * 0.54 - Vector2(0, 55)
			VFX.draw(canvas, EDGES[effect.combo], edge, age * 1.55, Vector2.ONE * scale, dir.angle())
		"k":
			VFX.draw(canvas, effect.fx, point + dir * Vector2(48, 30) - Vector2(0, 67), age * 1.4, Vector2.ONE * 2)
		"u":
			draw_whirl(canvas, point, age, true)
		"i":
			if age < 0.19:
				var hand := (foot if age < 0 else point) + dir * Vector2(46, 30) - Vector2(0, 76)
				VFX.draw(canvas, "loot-glint", hand, (age + .12) * 2, Vector2.ONE, 0, Color("#ffe994"))
		"p":
			if not effect.has("origin"):
				_gather(canvas, foot, age, true)
			elif age < 0.50:
				var progress := clampf(1.0 + age / FLIGHT, 0, 1)
				var start: Vector2 = effect.origin - Vector2(0, 182)
				var mouth := start.lerp(point - Vector2(0, 54), smoothstep(0, 0.94, progress))
				mouth.y -= 42 * sin(progress * PI)
				var frame := floori(progress * 6) if age < 0 else 6 + floori(age * 12)
				draw_dragon(canvas, mouth, frame, dir, 1.5 + 0.8 * progress)
		"o":
			if age < 0.10:
				var hand := foot + dir * Vector2(24, 15) - Vector2(0, 122)
				if age < -0.17: hand = foot + dir * Vector2(19, 12) - Vector2(0, 64)
				elif age < -0.09: hand = foot + dir * Vector2(36, 22) - Vector2(0, 88)
				elif age < 0.0: hand = foot + dir * Vector2(29, 18) - Vector2(0, 111)
				VFX.draw(canvas, "loot-glint", hand, age + 0.31, Vector2.ONE, 0, Color("#c3deff"))
