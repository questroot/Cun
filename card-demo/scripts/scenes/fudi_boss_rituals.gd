extends RefCounted
## Negative age is the telegraph. Every marker stays on a locked damage coordinate.
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
const PILLAR := preload("res://assets/effects/boss-areas/ritual-holy-pillar.png")
const BOLT := preload("res://assets/effects/boss-areas/ritual-thunderclap.png")
const BEAM := preload("res://assets/effects/boss-areas/ritual-arcane-beam.png")
const METEOR := preload("res://assets/effects/boss-areas/ritual-meteor.png")
const MOVES := [
	{"name":"八方镇狱", "fx":"pillars", "shape":"ring", "inner":132.0, "radius":450.0, "reach":450.0, "windup":2.2, "damage":24, "cooldown":4.1, "pose":3, "hint":"贴近首领或退出外圈"},
	{"name":"十字裂空", "fx":"rays", "shape":"cross", "arm":510.0, "radius":80.0, "reach":620.0, "windup":1.75, "damage":23, "cooldown":3.8, "pose":1, "hint":"斜移到光束夹角"},
	{"name":"三星陨火", "fx":"meteors", "shape":"multi", "radius":148.0, "reach":620.0, "windup":2.0, "damage":26, "cooldown":4.3, "pose":4, "hint":"沿落点连线的垂直方向撤离"},
]

static func _tile(canvas: Control, atlas: Texture2D, frame: int, size: Vector2, pivot: Vector2, at: Vector2, scale: Vector2, angle: float, tint: Color) -> void:
	canvas.draw_set_transform(at.round(), angle, scale)
	canvas.draw_texture_rect_region(atlas, Rect2(-pivot, size), Rect2(Vector2(frame % 4, frame / 4) * size, size), tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw(canvas: Control, move: Dictionary, target: Vector2, direction: Vector2, zones: Array, age: float, color: Color) -> void:
	var t := clampf(age / VFX.LIFETIME, 0.0, 1.0)
	var power := clampf(1.0 + age / move.windup, 0.0, 1.0)
	var fade := 1.0 - smoothstep(0.33, 0.70, age)
	var glow := Color(color.lightened(0.42), fade)
	match move.fx:
		"pillars":
			for i in 8:
				var axis := direction.rotated(i * PI * 0.25)
				var ground: Vector2 = target + axis * (move.inner + move.radius) * 0.5
				var phase := clampf((age + 1.1 - 0.10 * (i % 4)) / (1.1 - 0.10 * (i % 4)), 0, 1)
				if phase <= 0: continue
				var frame := int(phase * 14.0 + t * 9.0)
				_tile(canvas, PILLAR, frame, Vector2(192,232), Vector2(96,204), ground, Vector2(1.7,1.3), 0, Color(glow, (0.24 + 0.76 * power) * fade))
				if age >= 0:
					_tile(canvas, BOLT, mini(11, int(t * 12)), Vector2(288,156), Vector2(144,124), ground, Vector2.ONE * 1.15, 0, glow)
					VFX.draw_quake_wave(canvas, ground, age, 132, glow)
		"rays":
			for i in 4:
				var axis := direction.rotated(i * PI * 0.5)
				var tip := target + axis * float(move.arm)
				if age < 0:
					for k in 6:
						var f := fposmod(k / 6.0 - power * 1.45, 1.0)
						var p := target.lerp(tip, f)
						canvas.draw_line(p, p + axis * (12.0 + 45 * power), Color(color, 0.85), 3.0)
						canvas.draw_circle(p, 4 + power * 3, Color.WHITE)
				else:
					_tile(canvas, BEAM, mini(15, int(t * 16)), Vector2(264,100), Vector2(41,60), target, Vector2(move.arm / 168.0, 4.8 * fade + 0.3), axis.angle(), glow)
					VFX.draw_quake_wave(canvas, tip, age, 80, glow)
			if age >= 0:
				_tile(canvas, BOLT, mini(11, int(t * 12)), Vector2(288,156), Vector2(144,124), target, Vector2.ONE * 1.6, 0, glow)
		"meteors":
			if age < -0.62: return
			var frame := clampi(int((age + 0.62) * 16) if age < 0 else 10 + int(t * 14), 0, 23)
			for i in zones.size():
				var at: Vector2 = zones[i]
				_tile(canvas, METEOR, frame, Vector2(272,232), Vector2(150,208), at, Vector2(-2.2 if i == 1 else 2.2, 2.2), 0, Color(Color.WHITE, fade))
				if age >= 0:
					VFX.draw_quake_wave(canvas, at, age, move.radius, glow)
