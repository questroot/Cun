extends Sprite2D

const TRAVELER := preload("res://assets/characters/hero/fudi-traveler.png")
const ANCHORS := preload("res://assets/characters/hero/fudi-anchors.json")
const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const EMPTY_MOTION := preload("res://assets/characters/hero/fudi-motion-base.png")
const BASE_SCALE := 1.04
const SNOW_TOP := {
	"s1": "#ee6484", "s2": "#cd2342", "s3": "#ffc6d2", "s4": "#e23769", "s5": "#b93864",
}
# Cloth, greaves, boots, pendant and wrist setting. Each is equipped independently.
const DYES := {
	"s1": ["#46b588", "#2e7e69", "#8a5434", "#fadd78", "#a2ff88"],
	"s2": ["#d43a21", "#9a4535", "#e56429", "#ffb835", "#ff5c1a"],
	"s3": ["#5992de", "#435eaa", "#6097df", "#84fcff", "#57dfff"],
	"s4": ["#059f9f", "#145084", "#0c999d", "#40ffcf", "#efb22c"],
	"s5": ["#7851bd", "#553475", "#363065", "#fe3466", "#f24aa0"],
	"arena": ["#f4ad47", "#95404e", "#633052", "#fff1ad", "#ffe384"],
}
const ATTACK_ART := preload("res://assets/characters/hero/fudi-attacks.png")
const DODGE_ART := preload("res://assets/characters/hero/fudi-dodge.png")
const GEAR := preload("res://scripts/scenes/equipment_catalog.gd")
const DODGE_CELL := Vector2(224, 160)
const DODGE_FOOT := Vector2(112, 136)
const DODGE_DURATION := 0.18
const ACTION := {"k": 3, "l": 4, "u": 5, "i": 6, "o": 7, "p": 8}
# Weapon sheets contain one idle, eight walks and five melee motions.
const WEAPON_GRID := Vector2i(17, 18)
const CELL := Vector2(224, 224)
const FOOT := Vector2(112, 176)
# The third bow frame releases the arrow. Thunder lands on the fourth pose.
const FRAME_ENDS := {
	"dodge": [0.03, 0.09, 0.14, DODGE_DURATION],
	"j": [0.04, 0.08, 0.13, 0.18, 0.23, 0.29],
	"k": [0.04, 0.13, 0.19, 0.25, 0.32, 0.40],
	"l": [0.04, 0.12, 0.19, 0.25, 0.32, 0.40],
	"u": [0.06, 0.12, 0.18, 0.24, 0.30, 0.40],
	"i": [0.04, 0.12, 0.22, 0.30, 0.39, 0.48],
	"o": [0.07, 0.15, 0.24, 0.39, 0.50, 0.60],
	"p": [0.14, 0.40, 0.64, 0.84, 1.16, 1.40],
}
var pose_scale := BASE_SCALE
var heading := 2
var facing: String:
	get: return DIRECTIONS[heading]
var walking := false
var running := false
var step_distance := 19.5
var walk_phase := 0.0
var support := 0
var stop_left := 0.0
var turn_left := 0.0
var turn_side := 0
var motion_art: Texture2D = EMPTY_MOTION
var first_frame := 0
var elapsed := 0.0
var action := ""
var reward_material := ShaderMaterial.new()
var weapon_art: Texture2D
var dodge_row := 0
var idle_time := 0.0
var dressed := false
var arena_dye := false
var glowing := false

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reward_material.shader = preload("res://scripts/scenes/fudi_reward_aura.gdshader")
	reset_strike()

func dress(equipped: Dictionary, snow: bool) -> void:
	var dyes := PackedColorArray()
	dressed = false
	for slot: String in ["top", "legs", "boots", "necklace", "ring"]:
		if snow and slot == "top" and equipped.has(slot):
			dyes.append(Color(SNOW_TOP[equipped.top.get_slice("-", 0)]))
		elif arena_dye or equipped.has(slot):
			var id: String = "arena" if arena_dye else equipped[slot].get_slice("-", 0)
			dyes.append(Color(DYES[id][dyes.size()]))
		else:
			dyes.append(Color.TRANSPARENT)
			continue
		dressed = true
	reward_material.set_shader_parameter("dyes", dyes)
	material = reward_material if dressed or glowing else null

func set_weapon(sheet: Texture2D) -> void:
	weapon_art = sheet
	dodge_row = 0 if sheet == null else 1 + GEAR.WEAPONS.keys().find(sheet.resource_path.get_file().get_basename())
	motion_art = EMPTY_MOTION if sheet == null else load("res://assets/characters/hero/fudi-motion-%s.png" % sheet.resource_path.get_file().left(3))
	if action.is_empty():
		_show_movement()
	else:
		_show_attack()

func _weapon_frame(index: int) -> int:
	# Skip the shared K spell between the three slashes and the slam.
	return 65 + index - (48 if index >= ACTION.l * 48 else 0)

func draw_demo(art: Control, foot: Vector2, index: int) -> void:
	var armed := weapon_art != null and index / 48 == ACTION.u
	var at := _weapon_frame(index) if armed else index
	var cols := WEAPON_GRID.x if armed else 16
	var cell := Vector2(at % cols, at / cols) * CELL
	art.draw_texture_rect_region(weapon_art if armed else ATTACK_ART, Rect2(foot - FOOT, CELL), Rect2(cell, CELL))

func set_reward_progress(progress: float) -> void:
	glowing = progress < 1.0
	material = reward_material if glowing or dressed else null
	reward_material.set_shader_parameter("progress", progress)

func strike(kind: String, direction: Vector2, combo: int, hit := false) -> void:
	var sector := posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	heading = sector
	stop_left = 0.0
	turn_side = 0
	turn_left = 0.0
	walk_phase = 0.0
	walking = false
	idle_time = 0.0
	action = kind
	# Hold the extended blade during hit stop. An empty swing keeps its full wind-up.
	elapsed = FRAME_ENDS.j[1] if hit and kind == "j" else 0.0
	if kind == "dodge":
		first_frame = sector * 4
	else:
		var motion: int = combo if kind == "j" else ACTION[kind]
		first_frame = (motion * 8 + sector) * 6
	_show_attack()

func _sheet(sheet: Texture2D, grid: Vector2i, foot := FOOT) -> void:
	if texture == sheet: return
	texture = sheet
	hframes = grid.x
	vframes = grid.y
	offset = sheet.get_size() / Vector2(grid) * 0.5 - foot
	scale = Vector2.ONE * pose_scale

func _show_attack() -> void:
	var ends: Array = FRAME_ENDS[action]
	var step := ends.bsearch(elapsed, false)
	if action == "dodge":
		_sheet(DODGE_ART, Vector2i(16, 12), DODGE_FOOT)
		frame = dodge_row * 32 + first_frame + step
	elif weapon_art != null and action in ["j", "l", "u"]:
		_sheet(weapon_art, WEAPON_GRID)
		frame = _weapon_frame(first_frame) + step
	else:
		_sheet(ATTACK_ART, Vector2i(16, 27))
		frame = first_frame + step

# Rotate around the planted foot.
func lean() -> float:
	var side := cos(heading * PI / 4.0)
	if action == "j":
		var t := elapsed / FRAME_ENDS.j[-1]
		return side * (0.14 - t * 0.09) * sin(t * TAU)
	if action in ["l", "u", "k"]:
		return side * 0.09 * sin(elapsed * TAU / FRAME_ENDS[action][-1])
	if running and walking:
		return side * 0.025 * sin(walk_phase * PI / 2)
	return 0.0

func reset_strike() -> void:
	running = false
	idle_time = 0.0
	action = ""
	walking = false
	heading = 2
	support = 0
	walk_phase = 0.0
	turn_side = 0
	turn_left = 0.0
	stop_left = 0.0
	_show_movement()

func _show_movement() -> void:
	var pose := 0
	if turn_left > 0.0:
		pose = 5 if turn_side < 0 else 6
	elif stop_left > 0.0:
		pose = 1 + support * 2 + int(stop_left <= 0.08)
	elif walking and running:
		pose = 7 + int(walk_phase)
	elif not walking and idle_time >= 1.2:
		pose = 15 if idle_time < 1.32 else 16
	elif walking or heading == 2:
		if weapon_art != null:
			_sheet(weapon_art, WEAPON_GRID)
		else:
			_sheet(TRAVELER, Vector2i(13, 5))
		frame = 1 + heading * 8 + int(walk_phase) if walking else 0
		return
	_sheet(motion_art, Vector2i(8, 17))
	frame = pose * 8 + heading

func _turn_to(sector: int, displacement: Vector2, advance: float) -> void:
	# Match the planted boot in native art pixels, preserving the fractional stride.
	var feet: Array = ANCHORS.data.feet
	var old: Array = feet[heading * 8 + int(walk_phase)][support]
	var shift := displacement / (2.0 * pose_scale)
	var best := INF
	var next := 0
	for step in 8:
		var candidate: Array = feet[sector * 8 + step][support]
		if not candidate[2]: continue
		var offset := Vector2(candidate[0] - old[0], candidate[1] - old[1]) + shift
		var distance := offset.length_squared()
		var phase_gap := absi(posmod(step - int(walk_phase) + 4, 8) - 4)
		var best_gap := absi(posmod(next - int(walk_phase) + 4, 8) - 4)
		if distance < best or distance == best and phase_gap < best_gap:
			next = step
			best = distance
	walk_phase = next + fposmod(walk_phase + advance, 1.0)
	var change := posmod(sector - heading + 4, 8) - 4
	if change == -4:
		if turn_side == 0: turn_side = 1 if support == 0 else -1
	else:
		turn_side = signi(change)
	turn_left = 0.065 if absi(change) >= 2 else 0.0

func update_movement(displacement: Vector2, delta: float) -> void:
	if delta <= 0.0: return
	if action != "":
		elapsed += delta
		var ends: Array = FRAME_ENDS[action]
		if elapsed < ends.back():
			_show_attack()
			return
		# The last bit of a dash is still dash distance, never a new footstep.
		if action == "dodge": displacement = Vector2.ZERO
		action = ""
	if displacement.length_squared() > 0.0001:
		var angle := displacement.angle()
		var sector := posmod(roundi(angle / (PI / 4.0)), 8)
		if walking and absf(angle_difference(heading * PI / 4.0, angle)) < deg_to_rad(27.5):
			sector = heading
		# West-facing art swaps the near and far legs. Reverse its gait to keep
		# the planted foot moving back relative to the torso in every direction.
		var advance := displacement.length() / (step_distance * (1.36 if running else 1.0))
		if sector in [3, 4, 5]: advance = -advance
		if (walking or stop_left > 0.0) and sector != heading:
			_turn_to(sector, displacement, advance)
		else:
			walk_phase = fposmod(walk_phase + advance, 8.0)
		heading = sector
		stop_left = 0.0
		walking = true
		var contacts: Array = ANCHORS.data.feet[heading * 8 + int(walk_phase)]
		if not contacts[support][2]: support = 1 - support
	else:
		if walking:
			stop_left = 0.14
			turn_left = 0.0
		walking = false
	turn_left = maxf(0.0, turn_left - delta)
	stop_left = maxf(0.0, stop_left - delta)
	idle_time = 0.0 if walking or stop_left > 0.0 else fposmod(idle_time + delta, 2.4)
	if not walking and stop_left == 0.0:
		walk_phase = 0.0
		turn_side = 0
	_show_movement()
