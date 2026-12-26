extends "res://scripts/scenes/hero_walk_sprite.gd"

const ATTACK_ART := preload("res://assets/characters/hero/fudi-attacks.png")
const DODGE_ART := preload("res://assets/characters/hero/fudi-dodge.png")
const GEAR := preload("res://scripts/scenes/equipment_catalog.gd")
const DODGE_CELL := Vector2(224, 160)
const DODGE_FOOT := Vector2(112, 136)
const DODGE_DURATION := 0.18
const ACTION := {"k": 3, "l": 4, "u": 5, "i": 6, "o": 7}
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
}
var pose_scale := BASE_SCALE
var first_frame := 0
var elapsed := 0.0
var action := ""
var reward_material := ShaderMaterial.new()
var weapon_art: Texture2D
var dodge_row := 0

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
	if progress >= 1.0:
		material = null
		return
	if material == null:
		reward_material.shader = preload("res://scripts/scenes/fudi_reward_aura.gdshader")
		material = reward_material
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
	pose_scale = BASE_SCALE * 4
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
		_sheet(ATTACK_ART, Vector2i(16, 24))
		frame = first_frame + step

func reset_strike() -> void:
	action = ""
	if weapon_art != null:
		_sheet(weapon_art, WEAPON_GRID)
		frame = 0
		return
	offset = Vector2(0, -248)
	pose_scale = BASE_SCALE
	scale = Vector2.ONE * pose_scale
	_show_idle()

func update_movement(displacement: Vector2, delta: float) -> void:
	if action != "":
		elapsed += delta
		var ends: Array = FRAME_ENDS[action]
		if elapsed < ends.back():
			_show_attack()
			return
		reset_strike()
	if weapon_art == null:
		super.update_movement(displacement, delta)
		return
	walking = displacement.length_squared() > 0.0001
	if not walking:
		walk_elapsed = 0.0
		frame = 0
		return
	var sector := posmod(roundi(displacement.angle() / (PI / 4.0)), 8)
	facing = DIRECTIONS[sector]
	walk_elapsed = fposmod(walk_elapsed + delta, 8.0 / FPS)
	frame = 1 + sector * 8 + int(walk_elapsed * FPS)
