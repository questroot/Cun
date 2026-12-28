extends RefCounted
## Age zero is the damage frame. The outer rim stays on the locked hit circle.
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
const ART := preload("res://assets/fudi/boss-ultimate.png")
const NAMES := {
	"H01": "焚旗天剑", "H02": "万棘王冠", "H03": "裂地重炮", "H04": "天羽裁决",
	"H05": "镜典封界", "H06": "丧钟焚城", "H07": "沧海倒灌", "H08": "血月吞天",
}
const RADIUS := 230.0
const REACH := 624.0
const WINDUP := 2.0
const COLORS := [
	Color("#ff8652"), Color("#67ffa6"), Color("#56ddff"), Color("#ffcf63"),
	Color("#abacff"), Color("#ff9543"), Color("#57ffe6"), Color("#ff4b76"),
]
const BURSTS := [
	"H01-flag", "H02-grove", "H03-burst", "H04-spears",
	"H05-spike", "H06-resonance", "H07-tide", "H08-claw",
]

static func draw(canvas: Control, id: String, origin: Vector2, target: Vector2, age: float, friendly := false) -> void:
	var row := int(id.right(1)) - 1
	var color: Color = COLORS[row]
	if age < 0.0:
		_warning(canvas, target, 1.0 + age / WINDUP, color, friendly)
	var shoulder := Vector2(126 if target.x >= origin.x else -126, -170)
	var start: Vector2 = origin + shoulder
	if age < -0.38:
		_gather(canvas, origin, shoulder, age + WINDUP, row)
	if age < -0.67: return

	# Let the apparition unfurl over the danger zone before the final downward strike.
	var flight := smoothstep(-0.67, -0.20, age)
	var drop := smoothstep(-0.18, 0.0, age)
	var fade := smoothstep(0.12, 0.46, age)
	var center := start.lerp(target - Vector2(0, RADIUS * 0.85), flight)
	center.y += RADIUS * 0.4 * drop - 55 * sin(PI * flight) - 42 * fade
	var frame := clampi(floori((age + 0.67) * 7.5), 0, 4)
	if age >= 0.0:
		frame = 5 + int(age > 0.10) + int(age > 0.19)
		VFX.draw_quake_wave(canvas, target, age, RADIUS, color.lightened(0.28))
		for i in 6:
			var dir := Vector2.from_angle(TAU * i / 6)
			VFX.draw(canvas, BURSTS[row], target + dir * RADIUS * (0.52 + 0.31 * smoothstep(0, 0.25, age)), age, Vector2(2.6, 2.6), dir.angle() + PI * 0.5)
	if fade < 1.0:
		var size := Vector2(120, 112) * (0.55 + 2.7 * flight + 0.6 * drop + 0.25 * fade)
		var tint := Color.WHITE * (1.0 + 0.7 * maxf(0.0, 1.0 - absf(age) / 0.10))
		tint.a = (1.0 - fade) * smoothstep(-0.67, -0.50, age)
		canvas.draw_texture_rect_region(ART, Rect2((center - size * 0.5).round(), size.round()), Rect2(frame * 120, row * 112, 120, 112), tint)

static func _warning(canvas: Control, target: Vector2, progress: float, color: Color, friendly: bool) -> void:
	canvas.draw_arc(target, RADIUS, 0, TAU, 88, Color("#0b3e4c" if friendly else "#450e21"), 10)
	canvas.draw_arc(target, RADIUS, 0, TAU, 88, Color("#60ffda" if friendly else "#ff554a"), 5)
	canvas.draw_arc(target, RADIUS - 7, -PI * 0.5, TAU * progress - PI * 0.5, 88, Color("#fff2b0"), 4)
	for i in 12:
		var dir := Vector2.from_angle(i * TAU / 12.0 + progress * PI * 0.5)
		var point := target + dir * (RADIUS - 14)
		var side := dir.orthogonal() * 7
		canvas.draw_colored_polygon(PackedVector2Array([point + side, point - dir * (10 + progress * 12), point - side]), color)

static func _gather(canvas: Control, foot: Vector2, shoulder: Vector2, elapsed: float, row: int) -> void:
	var rise := smoothstep(0.0, 1.1, elapsed)
	var fade := 1.0 - smoothstep(1.35, 1.62, elapsed)
	var focus := foot + Vector2(0, -32).lerp(shoulder, rise)
	var source := Rect2(row * 96, 896, 32, 18)
	for i in 20:
		var angle: float = i * 2.4 + elapsed * (5.4 + i % 3)
		var radius: float = (123 + i % 5 * 12) * (1.0 - smoothstep(0.62 + i % 4 * 0.09, 1.34, elapsed))
		var dir := Vector2(cos(angle), sin(angle) * 0.56)
		var tip := focus + dir * radius
		var tail := focus + Vector2(cos(angle - 0.36), sin(angle - 0.36) * 0.56) * (radius + 12)
		var opacity := fade * smoothstep(i % 5 * 0.06, 0.44, elapsed) * (1.0 - smoothstep(1.17, 1.34, elapsed))
		canvas.draw_set_transform(tip.round(), tail.angle_to_point(tip), Vector2.ONE * (1.35 + dir.y * 0.7))
		canvas.draw_texture_rect_region(ART, Rect2(-23, -9, 32, 18), source, Color(Color.WHITE, opacity))
	var charge := Color(Color.WHITE, rise * fade)
	canvas.draw_set_transform(focus.round(), elapsed * 6.5, Vector2.ONE * (0.5 + rise * 1.6))
	canvas.draw_texture_rect_region(ART, Rect2(-31, -32, 64, 64), Rect2(row * 96 + 32, 896, 64, 64), charge)
	canvas.draw_set_transform(Vector2.ZERO)
