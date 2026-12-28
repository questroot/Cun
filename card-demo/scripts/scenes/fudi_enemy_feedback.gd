extends RefCounted
## Visuals outlive defeated combat targets and use the scene's active time.
const HIT_FLASH := 0.14
const IMPACT_DURATION := 0.24
const KICK_DURATION := 0.14
const BLOOD := preload("res://assets/fudi/blood.png")
const BLOOD_CELL := Vector2(96, 96)
const BLOOD_FLIGHT := 0.3
const BLOOD_LIFETIME := 1.4
const DIGITS := preload("res://assets/fudi/ecology/damage.png")
const NUMBER_LIFE := 0.82
enum NumberStyle { HIT, HEAVY, BURN, HURT }
const Guards := preload("res://scripts/scenes/fudi_guards.gd")
const Art := preload("res://scripts/scenes/fudi_material_art.gd")
const Fire := preload("res://scripts/scenes/fudi_fire.gd")
const GUARD_SHEET := preload("res://assets/fudi/ecology/guards.png")
const GUARD_MOVES := preload("res://assets/fudi/ecology/guard-moves.png")
const BEAST_SHEET := preload("res://assets/fudi/ecology/beasts.png")
const GUARD_CELL := Vector2(64, 52)
const PIXEL_SCALE := 2.5
const BOSS_SCALE := 1.08
const CHEST_BOSS_SCALE := 0.72
const Skills := preload("res://scripts/scenes/boss_skills.gd")
# Each entry names the moving parts to light during one of the five skills.
const SKILL_PARTS := {
	"H01": [["blade"], ["blade"], ["flag", "shaft"], ["blade", "gauntlet"], ["flag", "shaft"]],
	"H02": [["hoof_l", "hoof_r"], ["hook", "vine"], ["claw"], ["antler_l", "antler_r"], ["skull", "antler_l", "antler_r"]],
	"H03": [["cuff"], ["claw", "cuff"], ["claw", "pressure"], ["pressure"], ["cuff", "near"]],
	"H04": [["wing_l", "wing_r"], ["wing_l", "wing_r"], ["lance"], ["fist_l", "fist_r"], ["halo"]],
	"H05": [["wand"], ["page_r"], ["page_l", "page_r"], ["veil_l", "veil_r"], ["wand", "page_l"]],
	"H06": [["pendulum"], ["hammer"], ["claw", "chain"], ["pendulum"], ["hammer", "pendulum"]],
	"H07": [["halo"], ["trident"], ["pearl"], ["trident"], ["halo", "trident"]],
	"H08": [["near_front_leg"], ["mane", "head"], ["moon"], ["head", "mane"], ["moon", "near_front_leg"]],
}
# Highest opaque pixel above the foot across all poses, so the bar stays still.
const BOSS_HEIGHT := {"H01": 265, "H02": 221, "H03": 174, "H04": 236, "H05": 248, "H06": 233, "H07": 262, "H08": 254}
const BOSS_RELEASE := 0.49
# Wind-up uses fractions of the move's timer. The hit and recovery use seconds.
const CHARGE_FRAMES := [0.12, 0.32, 0.59, 0.78]
const RELEASE_FRAMES := [0.05, 0.10, 0.17, 0.245, 0.32, 0.41]
# Upper-body travel per unit of height, in the order of the five authored moves.
const FOLLOW := {
	"H01": [0.10, 0.16, 0.09, -0.06, 0.08],
	"H02": [0.08, 0.12, 0.06, -0.06, 0.15],
	"H03": [0.04, -0.11, 0.08, 0.03, 0.14],
	"H04": [0.08, 0.10, 0.13, 0.04, -0.05],
	"H05": [0.05, 0.11, 0.03, -0.05, 0.08],
	"H06": [0.06, 0.13, 0.12, -0.04, 0.08],
	"H07": [-0.04, 0.13, 0.04, 0.09, 0.03],
	"H08": [0.12, 0.15, 0.05, -0.09, 0.11],
}
# Connected parts share a joint in local, unmirrored foot coordinates.
const JOINTS := {
	"H01": [["cape"], Vector2(9, -154), 0.12],
	"H02": [["skull", "antler_l", "antler_r"], Vector2(0, -142), 0.10],
	"H03": [["near", "cuff"], Vector2(-26, -113), -0.17],
	"H04": [["wing_l", "wing_r"], Vector2(0, -135), 0.12],
	"H05": [["veil_l", "veil_r"], Vector2(-4, -154), 0.14],
	"H06": [["pendulum"], Vector2(8, -110), 0.36],
	"H07": [["tendril_0", "tendril_1", "tendril_2", "tendril_3"], Vector2(4, -106), 0.15],
	"H08": [["tail"], Vector2(-60, -89), 0.21],
}
const MOONS := preload("res://assets/fudi/boss-motion/moon-phases.png")
# Rear shoulder travel and return weights for the five bell strikes in metal.py.
const BELL_SWING := [Vector2(15, 6), Vector2(31, 22), Vector2(12, 6), Vector2(-4, -19), Vector2(17, 6)]
const BELL_RETURN := [1.0, 0.97, 0.90, 0.81, 0.63, 0.29, 0.0]
static var boss_sheets: Dictionary[String, Dictionary] = {}
const PixelVFX := preload("res://scripts/scenes/pixel_vfx.gd")
var bursts: Array[Dictionary] = []
var splatters: Array[Dictionary] = []
var numbers: Array[Dictionary] = []
var hitstop := 0.0
var kick_left := 0.0
var impulse := Vector2.ZERO
var contact := Vector2.ZERO
var cool_light := false
var finishing := false

func clear() -> void:
	bursts.clear()
	splatters.clear()
	numbers.clear()
	hitstop = 0.0
	kick_left = 0.0
	impulse = Vector2.ZERO
	finishing = false

func strike(point: Vector2, direction: Vector2, strength: float, bolt: bool = false, finisher: bool = false) -> void:
	# A sweep or a volley makes one impact, even when several targets connect.
	var hold := minf(0.095, strength * (0.014 if strength >= 5.0 else 0.009))
	if hold > hitstop:
		hitstop = hold
		kick_left = KICK_DURATION
		impulse = direction * minf(strength * 1.26, 9.0)
		contact = point
		cool_light = bolt
		finishing = finisher

func draw_finisher(canvas: Node2D) -> void:
	if kick_left == 0.0: return
	var progress := 1.0 - kick_left / KICK_DURATION
	var heavy := impulse.length() >= 6.0
	var gold := Color("#88f3ff" if cool_light else "#ffb544", 1.0 - progress)
	var size := 1.4 if heavy else 1.0
	# The bright core is on the contact point, even during hit stop.
	for i in (9 if heavy else 5):
		var ray := impulse.normalized().rotated(-1.42 + i * (0.35 if heavy else 0.7))
		var length := (1.0 - progress) * (14 + (i * 23) % 32) * size
		var start := contact + ray * size * (4 + 60 * progress)
		var end := start + ray * length
		canvas.draw_line(start.round(), end.round(), gold, 4.0 * size)
		canvas.draw_line(start.round(), start.lerp(end, 0.58).round(), Color("#fffad4", gold.a), 2.0 * size)
	if not finishing: return
	var t := 1.0 - kick_left / KICK_DURATION
	var alpha := 1.0 - t * t
	for turn: float in [-0.78, 0.78]:
		var axis := impulse.normalized().rotated(turn)
		var tip := axis * (56 + 54 * t)
		var side := axis.orthogonal() * (8.0 - 6.0 * t)
		var ink := Color("#ff527b" if turn < 0 else "#ffad52", alpha)
		for color: Color in [ink, Color("#fffad7", alpha)]:
			canvas.draw_colored_polygon(PackedVector2Array([contact - tip, contact + side, contact + tip, contact - side]), color)
			tip *= 0.8
			side *= 0.45

func camera_kick() -> Vector2:
	var weight := kick_left / KICK_DURATION
	return impulse * weight * cos((1.0 - weight) * TAU * 1.8)

static func rebound(weight: float) -> float:
	return weight * cos((1.0 - weight) * PI * 1.45)

func splatter(foot: Vector2, direction: Vector2, height: float, heavy: bool) -> void:
	# Five painted directions from up to down. Mirror horizontally to keep gravity vertical.
	var row := 2 + roundi(atan2(direction.y, absf(direction.x)) / (PI / 4.0))
	if heavy: row += 5
	splatters.append({"foot": foot, "row": row, "scale": Vector2(-1 if direction.x < 0 else 1, 1) * PIXEL_SCALE,
		"height": height - 16.0 * PIXEL_SCALE, "age": 0.0})

func draw_stains(canvas: Control) -> void:
	for hit: Dictionary in splatters:
		if hit.age >= BLOOD_FLIGHT: _draw_blood(canvas, hit)

func draw_spray(canvas: Node2D) -> void:
	for hit: Dictionary in splatters:
		if hit.age < BLOOD_FLIGHT: _draw_blood(canvas, hit)

static func _draw_blood(canvas: CanvasItem, hit: Dictionary) -> void:
	var frame := mini(11, floori(hit.age * 30.0))
	var point: Vector2 = hit.foot
	# Adjust the initial hit height only. The first droplets land on frame 6.
	point.y -= hit.height * maxf(0.0, 1.0 - frame / 6.0)
	var tint := Color(1, 1, 1, 1.0 - smoothstep(0.7, BLOOD_LIFETIME, hit.age))
	canvas.draw_set_transform(point.round(), 0, hit.scale)
	canvas.draw_texture_rect_region(BLOOD, Rect2(Vector2(-48, -58), BLOOD_CELL),
		Rect2(Vector2(frame, hit.row) * BLOOD_CELL, BLOOD_CELL), tint)
	canvas.draw_set_transform(Vector2.ZERO)

func damage_number(point: Vector2, height: float, amount: int, style: NumberStyle) -> void:
	if amount <= 0: return
	var lane := 0
	for previous in numbers:
		if previous.age < 0.48 and point.distance_to(previous.point) < 75:
			lane = (previous.lane + 1) % 4
	var text := ("-" if style == NumberStyle.HURT else "") + str(amount)
	numbers.append({"point": point, "height": height, "text": text, "style": style, "lane": lane, "age": 0.0})

func draw_numbers(canvas: Node2D, view: Rect2, fog: Control) -> void:
	for hit in numbers:
		if not view.has_point(hit.point) or not fog.in_sight(hit.point): continue
		var t: float = hit.age / NUMBER_LIFE
		var alpha := 1.0 - smoothstep(0.58, 1.0, t)
		var heavy: bool = hit.style == NumberStyle.HEAVY
		var scale := (3.75 if heavy else 2.5) + (1.25 if t < 0.10 else 0.0)
		var drift := (56.0 if hit.style == NumberStyle.HURT else 80.0) + 22.0 * t
		if hit.lane % 2: drift *= -1
		var rise := 71.0 * (1.0 - pow(1.0 - t, 3)) - 12.0 * t * t
		var center: Vector2 = hit.point + Vector2(drift, -hit.height - rise - 42.0 * floori(hit.lane / 2.0))
		var width: float = (hit.text.length() * 9 + 2) * scale
		center.x = clampf(center.x, view.position.x + width / 2, view.end.x - width / 2)
		center.y = maxf(center.y, view.position.y + scale * 7)
		var start := (center - Vector2(width * 0.5, scale * 6)).snapped(Vector2.ONE * 1.25)
		for i in hit.text.length():
			var digit := 10 if hit.text[i] == "-" else int(hit.text[i])
			var cell := Rect2(digit * 11, hit.style * 13, 11, 13)
			var dest := Rect2(start + Vector2(9 * i * scale, 0), cell.size * scale)
			canvas.draw_texture_rect_region(DIGITS, dest, cell, Color(1, 1, 1, alpha))

func record(enemy: Dictionary, direction: Vector2, ailment: String, impact: String, amount: int) -> void:
	var fallen: bool = enemy.hp == 0
	var boss := enemy.has("skill_index")
	if amount > 0:
		splatter(enemy.position, direction, 68.0 if boss else 34.0, fallen or amount >= 40)
		var style := NumberStyle.HEAVY if amount >= 40 or fallen else NumberStyle.HIT
		if ailment == "status-burn": style = NumberStyle.BURN
		damage_number(enemy.position, 155 if boss else 129 + Guards.lift(enemy), amount, style)
	var chest_guard := enemy.has("art") if boss else enemy.has("paid")
	var effect := {
		"point": enemy.position,
		"direction": direction,
		"boss": boss,
		"fallen": fallen,
		"age": 0.0,
		"duration": (0.80 if boss else 0.56) if fallen else IMPACT_DURATION,
		"impact": impact,
		"color": Color("#efd3ff") if chest_guard else Color.WHITE,
	}
	if fallen:
		if boss:
			var scale := CHEST_BOSS_SCALE if chest_guard else BOSS_SCALE
			var left := _boss_left(enemy, direction.x > 0)
			effect.merge({"id": boss_sheet(enemy), "scale": Vector2(-1 if left else 1, 1) * scale,
				"tint": Color("#dfb8ef") if chest_guard else Color.WHITE})
		else:
			effect.merge({"row": _guard_row(enemy), "tint": _guard_tint(enemy)})
	if ailment != "":
		effect.merge({"ailment": ailment, "target": enemy})
	bursts.append(effect)

func tick(delta: float) -> float:
	# Hold the contact pose and particles, never the game's simulation clock.
	kick_left = maxf(0.0, kick_left - delta)
	var held := minf(hitstop, delta)
	hitstop -= held
	delta -= held
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i].age += delta
		if bursts[i].age >= bursts[i].duration:
			bursts.remove_at(i)
	for i in range(splatters.size() - 1, -1, -1):
		splatters[i].age += delta
		if splatters[i].age >= BLOOD_LIFETIME:
			splatters.remove_at(i)
	for i in range(numbers.size() - 1, -1, -1):
		numbers[i].age += delta
		if numbers[i].age >= NUMBER_LIFE: numbers.remove_at(i)
	return delta

static func _guard_row(enemy: Dictionary) -> int:
	if enemy.has("paid"): return 3
	var index := Guards.KINDS.find(enemy.behavior)
	return index if index < 3 else index + 1

static func _guard_tint(enemy: Dictionary) -> Color:
	return Color.WHITE.lerp(enemy.get("tint", Color.WHITE), 0.42)

static func draw_guard(canvas: CanvasItem, enemy: Dictionary, player: Vector2, clock: float, sun := 0.0) -> void:
	var point: Vector2 = enemy.position
	var left := point.x > player.x
	if enemy.has("behavior") and enemy.guard_phase != "idle":
		left = enemy.guard_direction.x < 0
	elif enemy.has("paid") and enemy.attack_fx > PixelVFX.LIFETIME - Guards.MUTANT_RELEASE:
		left = cos(enemy.attack_angle) < 0
	var frame := Guards.pose(enemy, clock)
	var tint := _guard_tint(enemy)
	if enemy.flash > 0.0:
		var flash := minf(1.0, enemy.flash / HIT_FLASH)
		point += enemy.hit_direction * 19.0 * rebound(flash)
		frame = 22 if flash > 0.5 else 23
		tint = tint.lerp(Color(1.8, 1.32, 0.98), flash * flash)
	var row := _guard_row(enemy)
	var burning: bool = enemy.has("behavior") and enemy.weather == "heat" and enemy.hp > 0
	var power := 0.0
	var back := point
	if burning:
		if enemy.guard_phase == "windup":
			power = Guards.windup_progress(enemy)
		# Leave room behind the lifted fist and the throwing guard's wide hat.
		var offset := 10 if row == 2 else 13
		offset += roundi(power * (7 if row == 0 else 4))
		back += Vector2(offset if left else -offset, -21 if row == 2 else -18) * PIXEL_SCALE
		clock += fposmod(enemy.home.x, 1.25)
		Fire.draw(canvas, back, clock, power, Fire.SMALL, false)
	_guard_frame(canvas, point, row, frame, left, tint, Guards.lift(enemy), sun)
	if burning: Fire.draw(canvas, back, clock, power, Fire.SMALL, true)

static func _guard_frame(canvas: CanvasItem, point: Vector2, row: int, frame: int, left: bool, tint: Color, lift := 0.0, sun := 0.0) -> void:
	var radius := 38.0 if row == 2 else 31.0
	var sheet := GUARD_SHEET
	if row >= 4:
		sheet = BEAST_SHEET
		row -= 4
	elif frame >= 28:
		sheet = GUARD_MOVES
		frame -= 28
		row += floori(frame / 10.0)
		frame %= 10
	var scale := Vector2(-1 if left else 1, 1) * PIXEL_SCALE
	var target := Rect2(Vector2(-32, -44), GUARD_CELL)
	var source := Rect2(Vector2(frame, row) * GUARD_CELL, GUARD_CELL)
	var offset := Vector2.UP * roundf(lift)
	if sun > 0.0:
		var projection := Art.shadow_projection(point, sun).translated_local(offset).scaled_local(scale)
		Art.draw_shadow(canvas, sheet, target, source, projection, 0.40 * sun)
	var contact_opacity := lerpf(0.46, 0.16, smoothstep(0, 60, lift))
	canvas.draw_ellipse(point, radius, radius * 0.28, Color(0.03, 0.05, 0.09, contact_opacity * tint.a))
	canvas.draw_set_transform(point + offset, 0, scale)
	canvas.draw_texture_rect_region(sheet, target, source, tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func reset_boss(boss: Dictionary) -> void:
	boss["attack_pose"] = 0.0
	boss["stride"] = 0.0
	boss["walking"] = false

static func step_boss(boss: Dictionary, next: Vector2) -> void:
	var offset: Vector2 = next - boss.position
	boss.walking = offset != Vector2.ZERO
	boss.stride = fmod(boss.stride + offset.length(), 80.0)
	if boss.attack_pose <= 0: boss["direction"] = offset
	boss.position = next

static func _charge(boss: Dictionary) -> float:
	return 1.0 - float(boss.windup) / float(Skills.current(boss).windup)

static func boss_frame(boss: Dictionary, clock: float) -> int:
	if boss.windup > 0:
		var move: int = 2 if boss.get("shadow_bite", false) else boss.skill_index
		return 16 + move * 12 + CHARGE_FRAMES.bsearch(_charge(boss), false)
	if boss.attack_pose > 0:
		# Only chest guards still advance the index on impact.
		var released: int = (boss.skill_index + 4) % 5 if boss.has("art") else boss.skill_index
		return 16 + released * 12 + 5 + RELEASE_FRAMES.bsearch(BOSS_RELEASE - float(boss.attack_pose), false)
	# Recoil and flash still apply during a cast. Keep its telegraphed motion readable.
	if boss.flash > 0: return 14 if boss.flash > HIT_FLASH * 0.5 else 15
	if boss.walking: return 6 + floori(boss.stride / 10)
	return floori(clock * 4.8) % 6

static func _boss_left(boss: Dictionary, facing_player: bool) -> bool:
	if boss.windup > 0 or boss.attack_pose > 0 or boss.walking:
		return boss.direction.x < 0
	return facing_player

static func boss_sheet(boss: Dictionary) -> String:
	if boss.get("enraged", false):
		if boss.id == "H07": return "H07-tide"
		if boss.id == "H08": return "H08-eclipse"
	return boss.id

# A cast can wax above the persistent phase. A locked hunt always shows a full moon.
static func moon_phase(boss: Dictionary, power: float) -> int:
	if boss.get("shadow_bite", false) or boss.hp * 4 <= boss.max_hp: return 4
	var phase := mini(4, floori(power * 5.0))
	if boss.has("hunt_left"): return maxi(3, phase)
	if boss.hp * 2 <= boss.max_hp: return maxi(2, phase)
	if boss.hp * 4 <= boss.max_hp * 3: return maxi(1, phase)
	return phase

static func _boss_power(boss: Dictionary) -> float:
	if boss.windup > 0: return _charge(boss)
	return clampf((boss.attack_pose - 0.21) / 0.21, 0.0, 1.0)

# The floor basis stays horizontal, even during recoil. Only floating bodies lift.
static func boss_pose(boss: Dictionary, frame: int, clock: float, left: bool) -> Transform2D:
	var side := -1.0 if left else 1.0
	var scale := CHEST_BOSS_SCALE if boss.has("art") else BOSS_SCALE
	var breath := sin(clock * TAU / 1.25)
	var hover: bool = boss.id in ["H04", "H05", "H07"]
	var lift := 3.0 + 2.0 * breath if hover else 0.0
	var lean := 0.006 * breath
	var height := 1.0 + 0.009 * breath
	if frame >= 16:
		var travel: float = FOLLOW[boss.id][(frame - 16) / 12]
		if boss.windup > 0:
			var t := _charge(boss)
			var load := smoothstep(0.0, 0.76, t)
			lean = travel * (-0.82 * load + 0.34 * smoothstep(0.84, 1.0, t))
			height = 1.0 - load * (0.04 if hover else 0.085)
			if hover: lift += 13.0 * load
		else:
			var t := 1.0 - float(boss.attack_pose) / BOSS_RELEASE
			var reach := smoothstep(0.0, 0.14, t)
			var pull := smoothstep(0.14, 0.69, t)
			var settle := smoothstep(0.69, 1.0, t)
			lean = travel * (0.68 + 0.32 * reach - 1.18 * pull + 0.18 * settle)
			height = 0.94 + 0.075 * reach - 0.045 * pull + 0.03 * settle
			if hover: lift += 13.0 * (1.0 - smoothstep(0.0, 0.4, t))
	elif boss.walking:
		var step := sin(boss.stride * TAU / 80.0)
		lean = 0.038 + 0.016 * step
		height = 1.0 - 0.028 * absf(step)
	if boss.flash > 0:
		var hit := rebound(minf(1.0, boss.flash / HIT_FLASH))
		lean += side * boss.hit_direction.x * 0.095 * hit
		height -= (0.04 + boss.hit_direction.y * 0.045) * hit
	return Transform2D(Vector2(side, 0) * scale, Vector2(-side * lean, height) * scale, Vector2.UP * roundf(lift * scale))

static func _joint_swing(boss: Dictionary, clock: float, power: float) -> float:
	if boss.windup > 0: return -smoothstep(0.0, 0.83, power)
	if boss.attack_pose > 0:
		var t := 1.0 - float(boss.attack_pose) / BOSS_RELEASE
		return -cos(TAU * t * 1.52) * (1.0 - t) * 1.45
	if boss.flash > 0: return rebound(minf(1.0, boss.flash / HIT_FLASH))
	if boss.walking: return 0.45 * sin(boss.stride * TAU / 80.0)
	return 0.22 * sin(clock * TAU / 1.25)

static func draw_boss_shadow(canvas: Control, boss: Dictionary, player: Vector2, clock: float, sun: float) -> void:
	if sun == 0.0: return
	var frame := boss_frame(boss, clock)
	var left := _boss_left(boss, player.x < boss.position.x)
	var pose := boss_pose(boss, frame, clock, left)
	var projection := Art.shadow_projection(boss.position, sun) * pose
	var power := _boss_power(boss)
	var shade := Color(0.04, 0.07, 0.13, 0.24 * sun)
	_draw_boss_frame(canvas, boss_sheet(boss), frame, projection, shade, power, 0, _joint_swing(boss, clock, power), true)

static func draw_boss(canvas: Control, boss: Dictionary, player: Vector2, clock: float) -> void:
	var guard := boss.has("art")
	var scale := CHEST_BOSS_SCALE if guard else BOSS_SCALE
	var tint := Color("#dfb8ef") if guard else Color.WHITE
	var point: Vector2 = boss.position
	var left := _boss_left(boss, player.x < point.x)
	var frame := boss_frame(boss, clock)
	var pose := boss_pose(boss, frame, clock, left)
	var air := smoothstep(0.0, 22.0, -pose.origin.y / scale)
	var radius := (45.0 - 10.0 * air + (1.0 - pose.y.y / scale) * 42.0) * scale
	canvas.draw_ellipse(point, radius, radius * 0.27, Color(0.01, 0.02, 0.03, 0.55 - 0.32 * air))
	pose.origin += point
	var flash := minf(1.0, float(boss.flash) / HIT_FLASH)
	tint = tint.lerp(Color(1.8, 1.32, 0.98), flash * flash)
	var burning: bool = boss.id == "H06" and boss.hp > 0
	var power := _boss_power(boss)
	var back := point
	var size := Fire.MEDIUM if guard else Fire.LARGE
	if burning:
		var shoulder := Vector2(-50, -114)
		if boss.windup <= 0 and frame >= 16:
			shoulder += BELL_SWING[floori((frame - 16) / 12.0)] * BELL_RETURN[(frame - 16) % 12 - 5]
		back = pose * shoulder
		Fire.draw(canvas, back, clock, power, size, false)
	var phase := moon_phase(boss, power) if boss.id == "H08" else 0
	if boss.id == "H08" and not guard and boss.attack_pose > 0 and boss.skill_index == 1 and boss.position != boss.cast_origin:
		for i in [3, 2, 1]:
			var trail := pose
			trail.origin = point.lerp(boss.cast_origin, i * 0.28)
			_draw_boss_frame(canvas, boss_sheet(boss), 33, trail, Color(0.65, 0.38, 1.0, boss.attack_pose * (1.1 - i * 0.22)), 0.0, phase)
	_draw_boss_frame(canvas, boss_sheet(boss), frame, pose, tint, power, phase, _joint_swing(boss, clock, power))
	if burning: Fire.draw(canvas, back, clock, power, size, true)

static func boss_layers(id: String) -> Dictionary:
	if not boss_sheets.has(id):
		var path := "res://assets/fudi/boss-motion/" + id
		var sheet: Dictionary = load(path + ".json").data
		sheet.texture = load(path + ".png")
		boss_sheets[id] = sheet
	return boss_sheets[id]

static func _draw_boss_frame(canvas: Control, id: String, frame: int, pose: Transform2D, tint: Color, power := 0.0, phase := 0, swing := 0.0, shadow := false) -> void:
	var sheet := boss_layers(id)
	var base := id.left(3)
	var lit: Array = SKILL_PARTS[base][(frame - 16) / 12] if power > 0 and not shadow else []
	var highlight := tint * Color(1.0 + power * 0.54, 1.0 + power * 0.42, 1.0 + power * 0.28)
	var joint: Array = JOINTS[base]
	var pivot: Vector2 = joint[1]
	var turn := Transform2D(float(joint[2]) * swing, Vector2.ZERO)
	turn.origin = pivot - turn.basis_xform(pivot)
	var moving := false
	canvas.draw_set_transform_matrix(pose)
	for layer: Array in sheet.poses[frame]:
		if shadow and layer[0] in ["moon", "moon_face", "orbit", "halo", "orbit_front", "visor"]: continue
		var hinged: bool = layer[0] in joint[0]
		if hinged != moving:
			moving = hinged
			canvas.draw_set_transform_matrix(pose * turn if moving else pose)
		var origin := Vector2(layer[1], layer[2])
		var source := Rect2(layer[3], layer[4], layer[5], layer[6])
		var color := highlight if layer[0] in lit else tint
		if id == "H01" and layer[0] in ["halo", "visor"]:
			color = highlight
		elif layer[0] in ["moon", "moon_face", "orbit"]:
			origin += Vector2(-6, -4 - phase * 2)
			if layer[0] == "moon_face":
				# The phase tile extends 30 native pixels past the opaque disc on each side.
				var tile := Rect2(phase * 101, 101 if id == "H08-eclipse" else 0, 101, 101)
				canvas.draw_texture_rect_region(MOONS, Rect2(origin - Vector2(60, 60), tile.size * 2.0), tile, tint)
				continue
			if layer[0] == "orbit": color *= Color(1 + phase * 0.09, 1 + phase * 0.05, 1 + phase * 0.07)
		elif layer[0] in ["page_l", "page_r", "crown"] or (id == "H04" and layer[0] == "halo"):
			origin.y -= roundf(power * 5.0) * sheet.unit
		canvas.draw_texture_rect_region(sheet.texture, Rect2(origin, source.size * sheet.unit), source, color)
	canvas.draw_set_transform(Vector2.ZERO)

func draw(canvas: Control) -> void:
	for effect: Dictionary in bursts:
		var progress: float = effect.age / effect.duration
		var point: Vector2 = effect.point
		var direction: Vector2 = effect.direction
		var size := 2.0 if effect.boss else 1.0
		var center := point - Vector2(0, 34 * size)
		var color: Color = effect.color
		if effect.fallen:
			var collapse := ease(progress, 0.5)
			var recoil_distance := 33.0 if effect.boss else 20.0
			var tint: Color = effect.tint.lerp(Color(1.55, 1.30, 1.02), maxf(0, 1.0 - progress * 5.0))
			tint.a = 1.0 - smoothstep(0.12, 0.92, progress)
			var foot := point + direction * recoil_distance * collapse
			if effect.boss:
				var scale: Vector2 = effect.scale * Vector2(1.0 + 0.14 * collapse, 1.0 - 0.60 * collapse)
				var pose := Transform2D(direction.x * 0.58 * collapse, scale, 0.0, foot)
				_draw_boss_frame(canvas, effect.id, 14 if progress < 0.12 else 15, pose, tint, 0.0, 4)
			else:
				_guard_frame(canvas, foot, effect.row, 24 + floori(progress * 4.0), direction.x > 0, tint)
			PixelVFX.draw(canvas, "impact-fallen", center, progress * PixelVFX.LIFETIME, Vector2.ONE * size, 0.0, color)
		if float(effect.age) < IMPACT_DURATION:
			var ground_hit: bool = effect.impact == "impact-quake"
			var impact_point := point - Vector2(0, 12 * size) if ground_hit else center
			var angle := 0.0 if ground_hit else direction.angle()
			if not ground_hit:
				impact_point -= direction * 14.0 * size
			PixelVFX.draw(canvas, effect.impact, impact_point, float(effect.age) / IMPACT_DURATION * PixelVFX.LIFETIME,
				Vector2.ONE * size, angle, color)
			if effect.impact == "impact-enemy" and effect.age < 0.1:
				var t: float = effect.age / 0.1
				for spread: float in [-1.18, -0.46, 0.32, 1.02]:
					var ray := direction.rotated(spread)
					var base := impact_point + ray * (6.0 + 36.0 * t) * size
					var width := ray.orthogonal() * (2.5 - 2.0 * t) * size
					var tip := base + ray * (46.0 - 16.0 * absf(spread)) * (1.0 - 0.8 * t) * size
					canvas.draw_colored_polygon(PackedVector2Array([base - width, base + width, tip]), Color("#fff4be", 1.0 - t))
		if effect.has("ailment"):
			var attached: Vector2 = effect.target.position - Vector2(0, 35 * size)
			PixelVFX.draw(canvas, effect.ailment, attached, effect.age, Vector2.ONE * size, 0.0, Color(1, 1, 1, 1.0 - progress))
