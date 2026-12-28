extends RefCounted
## Five authored moves per boss. Geometry is shared by telegraphs, damage and observations.
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
const Rituals := preload("res://scripts/scenes/fudi_boss_rituals.gd")
const Ultimate := preload("res://scripts/scenes/fudi_boss_ultimate.gd")
const CHEST_MOVES := {
	"H01": [
		{"name":"断旗斩", "fx":"H01-slash", "shape":"circle", "radius":110.0, "reach":140.0, "windup":1.05, "damage":18, "cooldown":3.4, "hint":"退出红圈"},
		{"name":"破阵穿刺", "fx":"H01-thrust", "shape":"line", "radius":34.0, "reach":330.0, "windup":1.15, "damage":21, "cooldown":3.6, "hint":"向侧面躲避"},
		{"name":"血旗横扫", "fx":"H01-banner", "shape":"sector", "radius":165.0, "reach":180.0, "windup":1.3, "damage":19, "cooldown":3.8, "hint":"绕到剑士身后"},
		{"name":"回身剑轮", "fx":"H01-spin", "shape":"ring", "radius":180.0, "inner":92.0, "reach":240.0, "windup":1.5, "damage":22, "cooldown":4.2, "hint":"贴近或远离剑士"},
		{"name":"血旗三插", "fx":"H01-flag", "shape":"multi", "radius":105.0, "reach":300.0, "windup":1.45, "damage":20, "cooldown":4.0, "hint":"离开三面旗桩"}],
	"H02": [
		{"name":"荆棘践踏", "fx":"H02-stomp", "shape":"circle", "radius":120.0, "reach":160.0, "windup":1.2, "damage":16, "cooldown":3.6, "hint":"退出红圈"},
		{"name":"地脉藤枪", "fx":"H02-vine", "shape":"line", "radius":30.0, "reach":310.0, "windup":1.25, "damage":18, "cooldown":3.7, "hint":"横移避开藤枪"},
		{"name":"飞种围猎", "fx":"H02-seed", "shape":"multi", "radius":58.0, "reach":320.0, "windup":1.6, "damage":17, "cooldown":4.1, "hint":"离开三处种荚"},
		{"name":"森冠禁环", "fx":"H02-grove", "shape":"ring", "radius":190.0, "inner":95.0, "reach":250.0, "windup":1.55, "damage":20, "cooldown":4.3, "hint":"进入内圈空地"},
		{"name":"荆冠冲撞", "fx":"H02-charge", "shape":"sector", "radius":175.0, "reach":200.0, "windup":1.35, "damage":19, "cooldown":3.9, "hint":"绕至鹿骑身后"}],
	"H03": [
		{"name":"高压爆破", "fx":"H03-burst", "shape":"circle", "radius":105.0, "reach":270.0, "windup":1.4, "damage":20, "cooldown":4.0, "hint":"离开锁定落点"},
		{"name":"深潜水炮", "fx":"H03-jet", "shape":"line", "radius":42.0, "reach":370.0, "windup":1.45, "damage":23, "cooldown":4.2, "hint":"向水炮两侧移动"},
		{"name":"浮雷列阵", "fx":"H03-mine", "shape":"multi", "radius":65.0, "reach":340.0, "windup":1.8, "damage":21, "cooldown":4.5, "hint":"离开三处浮雷"},
		{"name":"逆潮冲环", "fx":"H03-tide", "shape":"ring", "radius":200.0, "inner":100.0, "reach":260.0, "windup":1.6, "damage":22, "cooldown":4.4, "hint":"贴近重装避开潮环"},
		{"name":"铁壁激流", "fx":"H03-surge", "shape":"sector", "radius":180.0, "reach":205.0, "windup":1.55, "damage":22, "cooldown":4.3, "hint":"绕到重装侧后"}],
	"H04": [
		{"name":"落羽裁决", "fx":"H04-feather", "shape":"circle", "radius":125.0, "reach":300.0, "windup":1.5, "damage":22, "cooldown":4.2, "hint":"离开羽落圈"},
		{"name":"灰翼肃清", "fx":"H04-wing", "shape":"sector", "radius":190.0, "reach":210.0, "windup":1.4, "damage":23, "cooldown":4.0, "hint":"绕至灰翼身后"},
		{"name":"十字圣枪", "fx":"H04-spears", "shape":"cross", "arm":180.0, "radius":32.0, "reach":330.0, "windup":1.65, "damage":24, "cooldown":4.5, "hint":"走进十字夹角"},
		{"name":"天秤终审", "fx":"H04-verdict", "shape":"multi", "radius":72.0, "reach":360.0, "windup":1.9, "damage":25, "cooldown":4.8, "hint":"离开三处审判落点"},
		{"name":"裁决光环", "fx":"H04-halo", "shape":"ring", "radius":185.0, "inner":100.0, "reach":260.0, "windup":1.75, "damage":24, "cooldown":4.6, "hint":"贴近或远离审判者"}],
	"H05": [
		{"name":"霜文封印", "fx":"H05-seal", "shape":"circle", "radius":100.0, "reach":360.0, "windup":1.3, "damage":18, "cooldown":3.8, "hint":"离开霜文圈"},
		{"name":"冰页穿心", "fx":"H05-icicle", "shape":"line", "radius":30.0, "reach":390.0, "windup":1.25, "damage":20, "cooldown":3.7, "hint":"侧移避开冰页"},
		{"name":"禁典十字", "fx":"H05-script", "shape":"cross", "arm":180.0, "radius":29.0, "reach":340.0, "windup":1.55, "damage":21, "cooldown":4.1, "hint":"走进符文夹角"},
		{"name":"零度书环", "fx":"H05-frost", "shape":"ring", "radius":195.0, "inner":100.0, "reach":270.0, "windup":1.7, "damage":22, "cooldown":4.4, "hint":"贴近记录者避开冰环"},
		{"name":"霜钉标记", "fx":"H05-spike", "shape":"multi", "radius":62.0, "reach":330.0, "windup":1.5, "damage":20, "cooldown":4.2, "hint":"离开三处霜钉"}],
	"H06": [
		{"name":"震钟回响", "fx":"H06-echo", "shape":"circle", "radius":150.0, "reach":190.0, "windup":1.5, "damage":20, "cooldown":4.0, "hint":"退出钟声圈"},
		{"name":"铜锤撼地", "fx":"H06-hammer", "shape":"sector", "radius":185.0, "reach":205.0, "windup":1.6, "damage":24, "cooldown":4.3, "hint":"绕至铜锤身后"},
		{"name":"锈链贯击", "fx":"H06-chain", "shape":"line", "radius":36.0, "reach":350.0, "windup":1.4, "damage":22, "cooldown":4.0, "hint":"横移避开锈链"},
		{"name":"暮钟禁域", "fx":"H06-resonance", "shape":"ring", "radius":210.0, "inner":110.0, "reach":280.0, "windup":1.8, "damage":25, "cooldown":4.6, "hint":"进入钟下安全区"},
		{"name":"钟摆十字", "fx":"H06-pendulum", "shape":"cross", "arm":180.0, "radius":33.0, "reach":320.0, "windup":1.6, "damage":23, "cooldown":4.4, "hint":"走进十字夹角"}],
	"H07": [
		{"name":"逆潮环", "fx":"H07-tide", "shape":"ring", "inner":55.0, "radius":200.0, "reach":200.0, "windup":1.45, "damage":20, "cooldown":3.5, "hint":"贴近渊君或退到外圈"},
		{"name":"渊戟贯流", "fx":"H07-spear", "shape":"line", "radius":38.0, "reach":370.0, "windup":1.2, "damage":22, "cooldown":3.6, "hint":"向两侧避开戟锋"},
		{"name":"三重海眼", "fx":"H07-abyss", "shape":"multi", "radius":68.0, "reach":325.0, "windup":1.65, "damage":21, "cooldown":3.8, "hint":"离开三处漩涡"},
		{"name":"劈浪斩", "fx":"H07-cleave", "shape":"sector", "radius":185.0, "reach":185.0, "windup":1.35, "damage":23, "cooldown":3.7, "hint":"绕到渊君身后"},
		{"name":"镜潮十字", "fx":"H07-mirror", "shape":"cross", "arm":180.0, "radius":34.0, "reach":340.0, "windup":1.6, "damage":24, "cooldown":4.0, "hint":"走进水柱夹角"}],
	"H08": [
		{"name":"弦月裂爪", "fx":"H08-claw", "shape":"sector", "radius":175.0, "reach":175.0, "windup":1.1, "damage":19, "cooldown":3.4, "hint":"绕到狼王背后"},
		{"name":"穿影疾扑", "fx":"H08-pounce", "shape":"line", "radius":35.0, "reach":330.0, "windup":1.25, "damage":22, "cooldown":3.6, "hint":"侧闪避开扑击"},
		{"name":"群影围猎", "fx":"H08-pack", "shape":"multi", "radius":66.0, "reach":320.0, "windup":1.55, "damage":21, "cooldown":3.9, "hint":"离开三处狼影"},
		{"name":"残月长嗥", "fx":"H08-howl", "shape":"ring", "radius":205.0, "inner":90.0, "reach":245.0, "windup":1.5, "damage":23, "cooldown":4.1, "hint":"贴近躲开音浪"},
		{"name":"夜猎封途", "fx":"H08-hunt", "shape":"cross", "arm":180.0, "radius":32.0, "reach":330.0, "windup":1.55, "damage":24, "cooldown":4.2, "hint":"走进十字夹角"}],
}
const RANGE_SCALE := 1.3
static var MOVES := _room_moves()

# Scale the eight room bosses once. Chest guards keep the original geometry.
static func _room_moves() -> Dictionary:
	var moves := CHEST_MOVES.duplicate(true)
	for group: Array in moves.values():
		for skill: Dictionary in group:
			skill.radius = roundf(skill.radius * RANGE_SCALE)
			skill.reach = roundf(skill.reach * RANGE_SCALE)
			if skill.shape == "cross": skill.arm *= RANGE_SCALE
	return moves

const CHAINS := {
	"H01": {1: 2, 4: 3}, "H02": {1: 4, 2: 3}, "H03": {1: 4, 2: 3}, "H04": {2: 1, 3: 4},
	"H05": {1: 2, 4: 3}, "H06": {2: 1, 4: 3}, "H07": {1: 3, 2: 0}, "H08": {1: 0, 2: 3},
}
const SHADOW_BITE := {"name":"猎印追咬", "fx":"H08-pack", "shape":"circle", "radius":108.0, "reach":494.0, "windup":1.1, "damage":12, "hint":"离开脚下狼影"}
const INVERTED_TIDE := {"name":"倒悬海心", "fx":"H07-tide", "shape":"circle", "radius":215.0, "reach":215.0, "windup":1.55, "damage":25, "cooldown":3.5, "hint":"中心爆发，远离渊君"}
const HALF_ANGLE := PI * 0.36
const AREA_SHAPES := ["circle", "line", "cross", "sector", "ring", "multi"]
const SIGILS := preload("res://assets/effects/boss-areas/sigils.png")
const TIDE_SIGIL := preload("res://assets/effects/boss-areas/H07-sigil.png")
const MOON_SIGIL := preload("res://assets/effects/boss-areas/H08-sigil.png")
const ERUPTIONS := {
	"H01": preload("res://assets/effects/boss-areas/H01.png"),
	"H02": preload("res://assets/effects/boss-areas/H02.png"),
	"H03": preload("res://assets/effects/boss-areas/H03.png"),
	"H04": preload("res://assets/effects/boss-areas/H04.png"),
	"H05": preload("res://assets/effects/boss-areas/H05.png"),
	"H06": preload("res://assets/effects/boss-areas/H06.png"),
	"H07": preload("res://assets/effects/boss-areas/H07.png"),
	"H08": preload("res://assets/effects/boss-areas/H08.png"),
}
const SHAPE_NAMES := {"circle":"圆形","ring":"环形","line":"直线","sector":"扇形","multi":"多点","cross":"十字"}
const HIT_AILMENTS := {"H05": "status-freeze"}
const CAST_STYLE := {
	"H01": ["boss-steel", Color("#ff5031")],
	"H02": ["boss-leaves", Color("#51f592")],
	"H03": ["boss-spray", Color("#39d9ff")],
	"H04": ["boss-feather", Color("#ffda65")],
	"H05": ["boss-frost", Color("#998bff")],
	"H06": ["boss-rubble", Color("#ff8a2a")],
	"H07": ["boss-spray", Color("#2cf6ce")],
	"H08": ["boss-frost", Color("#be87ff")],
}

static func inverted(boss: Dictionary) -> bool:
	return boss.id == "H07" and boss.get("enraged", false)

static var rng := RandomNumberGenerator.new()

static func regular(boss: Dictionary, index: int) -> Dictionary:
	if boss.has("art"): return CHEST_MOVES[boss.id][index]
	if inverted(boss) and index == 0: return INVERTED_TIDE
	return MOVES[boss.id][index]

static func current(boss: Dictionary) -> Dictionary:
	if boss.has("ultimate"): return boss.ultimate
	if boss.has("ritual"): return boss.ritual
	if boss.get("shadow_bite", false): return SHADOW_BITE
	return regular(boss, int(boss.get("skill_index", 0)))

static func weights(boss: Dictionary, distance: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in MOVES[boss.id].size():
		var skill := regular(boss, i)
		if i == boss.get("last_skill", -1) or distance > skill.reach:
			result.append(0)
			continue
		var melee: bool = skill.shape in ["circle", "sector", "ring"]
		result.append(4 if melee == (distance < 175) else 1)
	return result

static func choose(boss: Dictionary, distance: float) -> int:
	if boss.has("follow_up"):
		if distance <= regular(boss, boss.follow_up).reach: return boss.follow_up
		boss.erase("follow_up")
	# Preserve the signature opener at close range, including the tide transformation.
	if not boss.has("last_skill") and distance < 175 and distance <= regular(boss, 0).reach:
		return 0
	var chances := weights(boss, distance)
	return rng.rand_weighted(chances) if chances.has(1) or chances.has(4) else -1

static func lock(boss: Dictionary, player: Vector2) -> void:
	var skill := current(boss)
	var direction: Vector2 = boss.position.direction_to(player)
	if direction == Vector2.ZERO: direction = Vector2.RIGHT
	if inverted(boss) and skill.shape == "cross": direction = direction.rotated(PI / 4)
	boss["direction"] = direction
	boss["cast_origin"] = boss.position
	boss.target = player if skill.shape in ["multi", "cross"] or (skill.shape == "circle" and float(skill.reach) >= 250) else boss.position
	boss["zones"] = [boss.target]
	if skill.shape == "multi" and boss.has("ritual"):
		var spread := direction.orthogonal() * 280.0
		boss.zones = [player, player + spread, player - spread]
	elif skill.shape == "multi":
		var scale := 1.0 if boss.has("art") else RANGE_SCALE
		var axis := direction if inverted(boss) else direction.orthogonal()
		var center := player if inverted(boss) else player + direction * (45.0 * scale)
		var offset := axis * (130.0 * scale)
		boss.zones = [player, center + offset, center - offset]

static func hits(boss: Dictionary, point: Vector2) -> bool:
	var s := current(boss)
	var d: Vector2 = boss.get("direction", Vector2.RIGHT)
	var origin: Vector2 = boss.get("cast_origin", boss.position)
	var relative: Vector2 = point - boss.target
	match str(s.shape):
		"line": return point.distance_to(Geometry2D.get_closest_point_to_segment(point, origin, origin + d * float(s.reach))) <= float(s.radius)
		"cross":
			for axis: Vector2 in [d, d.orthogonal()]:
				if point.distance_to(Geometry2D.get_closest_point_to_segment(point, boss.target - axis * float(s.arm), boss.target + axis * float(s.arm))) <= float(s.radius): return true
			return false
		"sector": return relative.length() <= float(s.radius) and absf(d.angle_to(relative)) <= HALF_ANGLE
		"ring": return relative.length() <= float(s.radius) and relative.length() >= float(s.inner)
		"multi":
			for zone: Vector2 in boss.get("zones", [boss.target]):
				if point.distance_to(zone) <= float(s.radius): return true
			return false
	return relative.length() <= float(s.radius)

static func polygons(boss: Dictionary) -> Array[PackedVector2Array]:
	var s := current(boss)
	var d: Vector2 = boss.get("direction", Vector2.RIGHT)
	var origin: Vector2 = boss.get("cast_origin", boss.position)
	var result: Array[PackedVector2Array] = []
	if s.shape in ["line", "cross"]:
		var axes: Array[Vector2] = [d]
		if s.shape == "cross": axes.append(d.orthogonal())
		for axis: Vector2 in axes:
			var a: Vector2 = origin if s.shape == "line" else boss.target - axis * float(s.arm)
			var b: Vector2 = origin + axis * float(s.reach) if s.shape == "line" else boss.target + axis * float(s.arm)
			# Rounded capsules exactly match closest-point collision, including both caps.
			var pts := PackedVector2Array()
			for i in range(17): pts.append(b + Vector2.from_angle(axis.angle() - PI/2 + PI*i/16.0) * float(s.radius))
			for i in range(17): pts.append(a + Vector2.from_angle(axis.angle() + PI/2 + PI*i/16.0) * float(s.radius))
			result.append(pts)
	elif s.shape == "ring":
		# Annulus as quads keeps the safe center transparent.
		for i in range(64):
			var a := Vector2.from_angle(TAU*i/64.0)
			var b := Vector2.from_angle(TAU*(i+1)/64.0)
			result.append(PackedVector2Array([boss.target+a*float(s.inner),boss.target+a*float(s.radius),boss.target+b*float(s.radius),boss.target+b*float(s.inner)]))
	else:
		for zone: Vector2 in boss.get("zones", [boss.target]):
			var pts := PackedVector2Array()
			var sector: bool = s.shape == "sector"
			if sector: pts.append(zone)
			for i in range(65 if sector else 64):
				var a: float = d.angle() - HALF_ANGLE + HALF_ANGLE*2*i/64.0 if sector else TAU*i/64.0
				pts.append(zone + Vector2.from_angle(a)*float(s.radius))
			result.append(pts)
	return result

static func bounds(boss: Dictionary) -> Rect2:
	var rect := Rect2(boss.target, Vector2.ZERO)
	for polygon: PackedVector2Array in polygons(boss):
		for p: Vector2 in polygon: rect = rect.expand(p)
	return rect

# A region can have both a resident boss and one mutated chest.
# Keep separate floor layers so simultaneous casts never replace each other.
static func create_area() -> ColorRect:
	var area := ColorRect.new()
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://scripts/scenes/fudi_boss_area.gdshader")
	ink.set_shader_parameter("half_angle", HALF_ANGLE)
	area.material = ink
	area.show_behind_parent = true
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.hide()
	return area

static func _project(area: ColorRect, skill: Dictionary, target: Vector2, direction: Vector2,
		zones: Array, color: Color, progress: float, released: bool) -> void:
	var ink := area.material as ShaderMaterial
	var half := Vector2.ONE * (float(skill.radius) + (38.0 if released else 4.0))
	var center := target
	match skill.shape:
		"line":
			var arm := direction * (float(skill.reach) * .5)
			center += arm
			half += arm.abs()
			ink.set_shader_parameter("run", skill.reach)
		"cross":
			half += Vector2.ONE * float(skill.arm)
			ink.set_shader_parameter("run", skill.arm)
		"multi":
			var b: Vector2 = zones[1] - target
			var c: Vector2 = zones[2] - target
			half += b.abs().max(c.abs())
			ink.set_shader_parameter("zone_b", b)
			ink.set_shader_parameter("zone_c", c)
		"ring":
			ink.set_shader_parameter("inner_radius", skill.inner)
	area.position = center - half
	area.size = half * 2.0
	ink.set_shader_parameter("extent", area.size)
	ink.set_shader_parameter("shape", AREA_SHAPES.find(skill.shape))
	ink.set_shader_parameter("aim", direction)
	ink.set_shader_parameter("radius", skill.radius)
	ink.set_shader_parameter("element", color)
	ink.set_shader_parameter("progress", progress)
	ink.set_shader_parameter("released", released)

static func draw_sigil(canvas: Control, id: String, rect: Rect2, tint := Color.WHITE) -> void:
	if id in ["H07", "H08"]:
		canvas.draw_texture_rect(TIDE_SIGIL if id == "H07" else MOON_SIGIL, rect, false, tint)
	else:
		canvas.draw_texture_rect_region(SIGILS, rect, Rect2((int(id.right(1)) - 1) * 32, 0, 32, 32), tint)

static func draw_warning(canvas: Control, boss: Dictionary, area: ColorRect) -> void:
	var s := current(boss)
	var progress := 1.0 - float(boss.windup) / float(s.windup)
	var color: Color = CAST_STYLE[boss.id][1]
	var d: Vector2 = boss.direction
	var target: Vector2 = boss.target
	var radius := float(s.radius)
	_project(area, s, target, d, boss.zones, color, progress, false)
	if s.fx == "ultimate":
		Ultimate.draw(canvas, boss.id, boss.cast_origin, target, -boss.windup)
		return
	if boss.has("ritual"):
		Rituals.draw(canvas, s, target, d, boss.zones, -boss.windup, color)
	if s.fx == "H08-pack":
		for zone: Vector2 in boss.zones:
			VFX.draw(canvas, s.fx, zone - Vector2(0, 25), 0.16 + progress * 0.12, Vector2(2, 2) * (radius / (66.0 if s.shape == "multi" else 83.0)), 0, Color(0.7, 0.55, 1.0, 0.35 + progress * 0.4))
	var seals: Array[Vector2] = []
	match s.shape:
		"line":
			seals.append(target + d * float(s.reach))
		"cross":
			for axis: Vector2 in [d, -d, d.orthogonal(), -d.orthogonal()]:
				seals.append(target + axis * float(s.arm))
		"sector":
			seals.append(target + d * (radius - 39.0))
		"ring":
			for i in 4:
				seals.append(target + d.rotated(i * PI * .5 - progress * .52) * ((radius + s.inner) * .5))
		_:
			for zone: Vector2 in boss.zones:
				seals.append(zone + Vector2.DOWN * (radius * .42))
	for point in seals:
		var tip := -PI * .5 + TAU * progress
		canvas.draw_circle(point, 21, Color("#2b0f20", .82))
		canvas.draw_arc(point, 21, -PI * .5, tip, 40, Color("#ffedac"), 2.75)
		canvas.draw_circle(point + Vector2.from_angle(tip) * 21, 3.4, Color.WHITE)
		draw_sigil(canvas, boss.id, Rect2(point - Vector2(20,20), Vector2(40,40)))
	VFX.draw(canvas, "boss-charge", boss.position, progress * .92, Vector2(2, 1),
		0.0, Color(color.lightened(.36), lerpf(.45, 1.0, progress)), true)

static func _erupt(canvas: Control, id: String, foot: Vector2, age: float, scale: float, lean: float) -> void:
	if age < 0 or age >= .60: return
	var frame := 0
	for time: float in [.04, .10, .17, .24, .32, .41, .51]:
		if age < time: break
		frame += 1
	canvas.draw_set_transform(foot.round(), lean, Vector2(-1 if lean < 0 else 1, 1) * scale)
	canvas.draw_texture_rect_region(ERUPTIONS[id], Rect2(-32, -68, 64, 80), Rect2(frame * 64, 0, 64, 80))
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_cast(canvas: Control, cast: Dictionary, area: ColorRect) -> void:
	var skill: Dictionary = cast.skill
	var id: String = cast.boss_id
	var age := VFX.LIFETIME - float(cast.life)
	var angle: float = cast.direction.angle()
	var target: Vector2 = cast.target
	var radius := float(skill.radius)
	var style: Array = CAST_STYLE[id]
	_project(area, skill, target, cast.direction, cast.zones, style[1], age / VFX.LIFETIME, true)
	if skill.has("pose"):
		Rituals.draw(canvas, skill, target, cast.direction, cast.zones, age, style[1])
		return
	if skill.fx == "ultimate":
		Ultimate.draw(canvas, id, cast.origin, target, age)
		return
	match skill.shape:
		"line", "cross":
			var line: bool = skill.shape == "line"
			var reach := float(skill.reach) if line else float(skill.arm)
			var count := 5 if line else 2
			for i in (1 if line else 4):
				var axis := Vector2.from_angle(angle + i * PI * .5)
				if line:
					VFX.draw(canvas, skill.fx, target + axis * reach * .5, age, Vector2(reach / 70.0, radius / 14.0), angle)
				elif i < 2:
					VFX.draw(canvas, skill.fx, target, age, Vector2(4, 2) * (reach / 180.0), axis.angle())
				for j in count:
					var f := float(j + 1) / count
					var height := 1.55 if j == count - 1 else .67 + .45 * (j % 2)
					_erupt(canvas, id, target + axis * reach * f, age - f * .135, height, axis.x * (.52 if line else .20))
				VFX.draw(canvas, style[0], target + axis * reach, age, Vector2.ONE, axis.angle())
		"ring":
			var middle := (float(skill.inner) + radius) * .5
			for i in 12:
				var heading := angle + TAU * i / 12.0
				var axis := Vector2.from_angle(heading)
				var point := target + axis * middle
				if i % 2 == 0:
					VFX.draw(canvas, skill.fx, point, age, Vector2.ONE, heading + PI * .5)
				if i % 3 == 0:
					VFX.draw(canvas, style[0], point, age, Vector2.ONE, heading)
				_erupt(canvas, id, point, age - (i % 4) * .045, 1.36 if i % 2 == 0 else .76, axis.x * .48)
		"sector":
			var center: Vector2 = target + cast.direction * radius * .42
			VFX.draw(canvas, skill.fx, center, age, Vector2.ONE * (radius / 62.0), angle)
			for i in range(-3, 4):
				var axis := Vector2.from_angle(angle + HALF_ANGLE * i / 3.5)
				var point := target + axis * radius * (.85 if i % 2 == 0 else .70)
				_erupt(canvas, id, point, age - absf(i) * .04, 1.54 - absf(i) * .22, axis.x * .42)
				if abs(i) == 2: VFX.draw(canvas, style[0], point, age, Vector2.ONE, axis.angle())
		_:
			for k in cast.zones.size():
				var zone: Vector2 = cast.zones[k]
				if skill.fx != "H08-pack": VFX.draw(canvas, skill.fx, zone, age, Vector2.ONE * (radius / 34.0))
				_erupt(canvas, id, zone, age, 1.60, sin(k * 2.0) * .28)
				var count := 3 if skill.shape == "multi" else 7
				for i in count:
					var axis := Vector2.from_angle(angle + TAU * i / count + .66 * k)
					var point := zone + axis * radius * (.75 + .085 * sin(i * 5.0))
					var height := (.9 + .28 * cos(i * 3.7)) * minf(1.0, radius / 88.0)
					_erupt(canvas, id, point, age - .05 - (i % 3)*.042, height, axis.x * .64)
					if i % 3 == 0: VFX.draw(canvas, style[0], point, age, Vector2.ONE, axis.angle())
				if skill.fx == "H08-pack":
					var scale := radius / (66.0 if skill.shape == "multi" else 83.0)
					var lunge := lerpf(-52.0, 52.0, smoothstep(0, 0.36, age))
					VFX.draw(canvas, skill.fx, zone + Vector2(lunge, -34) * scale, age, Vector2(2, 2) * scale)
