extends Sprite2D

const TRAVELER := preload("res://assets/characters/hero/fudi-traveler.png")
const REGALIA := preload("res://assets/characters/hero/regalia.png")
const ANCHORS := preload("res://assets/characters/hero/fudi-anchors.json")
const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const FPS := 10.0
const BASE_SCALE := 1.04
const MANTLES := ["s4", "s5", "s1", "s2", "s3"]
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
var facing := "S"
var walking := false
var walk_elapsed := 0.0
var first_frame := 0
var elapsed := 0.0
var action := ""
var reward_material := ShaderMaterial.new()
var weapon_art: Texture2D
var dodge_row := 0
var mantle := Sprite2D.new()
const STANDING := [0, -90, 2]
var cloth_time := 0.0
var collar := STANDING
var dressed := false
var arena_dye := false
var glowing := false

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reward_material.shader = preload("res://scripts/scenes/fudi_reward_aura.gdshader")
	mantle.texture = REGALIA
	mantle.hframes = 30
	mantle.vframes = MANTLES.size()
	mantle.offset = Vector2(0, 32)
	mantle.show_behind_parent = true
	mantle.hide()
	add_child(mantle)
	reset_strike()

func dress(equipped: Dictionary) -> void:
	var dyes := PackedColorArray()
	dressed = false
	for slot: String in ["top", "legs", "boots", "necklace", "ring"]:
		if arena_dye or equipped.has(slot):
			var id: String = "arena" if arena_dye else equipped[slot].get_slice("-", 0)
			dyes.append(Color(DYES[id][dyes.size()]))
			dressed = true
		else:
			dyes.append(Color.TRANSPARENT)
	mantle.visible = equipped.has("top")
	if mantle.visible:
		mantle.frame_coords = Vector2i(0, MANTLES.find(equipped.top.get_slice("-", 0)))
		_fit_cape(collar)
	reward_material.set_shader_parameter("dyes", dyes)
	material = reward_material if dressed or glowing else null

func set_weapon(sheet: Texture2D) -> void:
	weapon_art = sheet
	dodge_row = 0 if sheet == null else 1 + GEAR.WEAPONS.keys().find(sheet.resource_path.get_file().get_basename())
	if action.is_empty():
		reset_strike()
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

func strike(kind: String, direction: Vector2, combo: int) -> void:
	var sector := posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	facing = DIRECTIONS[sector]
	walking = false
	action = kind
	elapsed = 0.0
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

func _fit_cape(anchor: Array) -> void:
	collar = anchor
	if not mantle.visible: return
	var view: int = anchor[2]
	var side := -1 if flip_h else 1
	mantle.position = Vector2(side * anchor[0], anchor[1])
	mantle.flip_h = (view in [3, 4, 5]) != flip_h
	mantle.show_behind_parent = view < 5
	# The collar holds at the neck while the hem trails behind a lunge or tucks on a dodge.
	mantle.rotation = mantle.position.x * 0.008
	mantle.scale.y = minf(1.0, -mantle.position.y / 84.0)
	var column: int = [2, 1, 0, 1, 2, 3, 4, 3][view]
	mantle.frame_coords = Vector2i(column * 6 + int(cloth_time / 0.14), mantle.frame_coords.y)

func _show_attack() -> void:
	var ends: Array = FRAME_ENDS[action]
	var step := ends.bsearch(elapsed, false)
	_fit_cape(ANCHORS.data["dodge" if action == "dodge" else "attack"][first_frame + step])
	if action == "dodge":
		_sheet(DODGE_ART, Vector2i(16, 12), DODGE_FOOT)
		frame = dodge_row * 32 + first_frame + step
	elif weapon_art != null and action in ["j", "l", "u"]:
		_sheet(weapon_art, WEAPON_GRID)
		frame = _weapon_frame(first_frame) + step
	else:
		_sheet(ATTACK_ART, Vector2i(16, 27))
		frame = first_frame + step

func reset_strike() -> void:
	action = ""
	if weapon_art != null:
		_sheet(weapon_art, WEAPON_GRID)
	else:
		_sheet(TRAVELER, Vector2i(13, 5))
	frame = 0
	_fit_cape(STANDING)

func update_movement(displacement: Vector2, delta: float) -> void:
	if mantle.visible:
		cloth_time = fposmod(cloth_time + delta, 0.84)
	if action != "":
		elapsed += delta
		var ends: Array = FRAME_ENDS[action]
		if elapsed < ends.back():
			_show_attack()
			return
		reset_strike()
	walking = displacement.length_squared() > 0.0001
	if not walking:
		walk_elapsed = 0.0
		frame = 0
		_fit_cape(STANDING)
		return
	var sector := posmod(roundi(displacement.angle() / (PI / 4.0)), 8)
	facing = DIRECTIONS[sector]
	walk_elapsed = fposmod(walk_elapsed + delta, 8.0 / FPS)
	frame = 1 + sector * 8 + int(walk_elapsed * FPS)
	_fit_cape(ANCHORS.data.walk[frame - 1])
