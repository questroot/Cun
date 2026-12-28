extends RefCounted
## Fudi paintings and the pixel atlases used in the field.

const BUILDINGS := {
	"grove": preload("res://assets/fudi/fine/buildings/grove.png"),
	"post": preload("res://assets/fudi/fine/buildings/post.png"),
	"quarry": preload("res://assets/fudi/fine/buildings/quarry.png"),
	"ruins": preload("res://assets/fudi/fine/buildings/ruins.png"),
	"refuge": preload("res://assets/fudi/fine/buildings/refuge.png"),
	"wetland": preload("res://assets/fudi/fine/buildings/wetland.png"),
	"causeway": preload("res://assets/fudi/fine/buildings/causeway.png"),
	"kilnwood": preload("res://assets/fudi/fine/buildings/kilnwood.png"),
	"archive": preload("res://assets/fudi/fine/buildings/archive.png"),
	"snowridge": preload("res://assets/fudi/fine/buildings/snowridge.png"),
}

const SCENERY := {
	"camphor": preload("res://assets/fudi/fine/scenery/camphor.png"),
	"pine": preload("res://assets/fudi/fine/scenery/pine.png"),
	"charred_pine": preload("res://assets/fudi/fine/scenery/charred_pine.png"),
	"snow_pine": preload("res://assets/fudi/fine/scenery/snow_pine.png"),
	"reeds": preload("res://assets/fudi/fine/scenery/reeds.png"),
	"lotus": preload("res://assets/fudi/fine/scenery/lotus.png"),
	"shrub": preload("res://assets/fudi/fine/scenery/shrub.png"),
}
const SEASONS := preload("res://assets/fudi/fine/scenery/seasons.png")
static var scenery_columns := SCENERY.keys()

static func building_rect(id: String, door: Vector2) -> Rect2:
	# Keep the full sprite outside the existing painted travel lanes.
	const LAYOUT := {
		"grove": [Vector2(0, -135), 720.0], "post": [Vector2(0, -135), 720.0],
		"quarry": [Vector2(0, -175), 720.0], "ruins": [Vector2(0, -175), 720.0],
		"refuge": [Vector2(0, -135), 720.0], "wetland": [Vector2(280, -215), 640.0],
		"causeway": [Vector2(-480, -135), 600.0], "kilnwood": [Vector2(40, -135), 720.0],
		"archive": [Vector2(0, -175), 720.0], "snowridge": [Vector2(0, -135), 720.0],
	}
	var size: Vector2 = BUILDINGS[id].get_size()
	size *= minf(LAYOUT[id][1] / size.x, 440.0 / size.y)
	return Rect2(door + LAYOUT[id][0] - Vector2(size.x * 0.5, size.y), size)

const CHESTS := {
	"normal_closed": preload("res://assets/fudi/ecology/chests/normal_closed.png"),
	"normal_open": preload("res://assets/fudi/ecology/chests/normal_open.png"),
	"mutated_closed": preload("res://assets/fudi/ecology/chests/mutated_closed.png"),
	"mutated_guarding": preload("res://assets/fudi/ecology/chests/mutated_guarding.png"),
	"mutated_cleared": preload("res://assets/fudi/ecology/chests/mutated_cleared.png"),
	"mutated_open": preload("res://assets/fudi/ecology/chests/mutated_open.png"),
}

const HERBS := {
	"bloodgrass": preload("res://assets/fudi/fine/herbs/bloodgrass.png"),
	"dewleaf": preload("res://assets/fudi/fine/herbs/dewleaf.png"),
	"berry": preload("res://assets/fudi/fine/herbs/berry.png"),
	"wakeleaf": preload("res://assets/fudi/fine/herbs/wakeleaf.png"),
	"restflower": preload("res://assets/fudi/fine/herbs/restflower.png"),
	"herb": preload("res://assets/fudi/fine/herbs/herb.png"),
	"warmflower": preload("res://assets/fudi/fine/herbs/warmflower.png"),
	"moss": preload("res://assets/fudi/fine/herbs/moss.png"),
	"mint": preload("res://assets/fudi/fine/herbs/mint.png"),
	"rush": preload("res://assets/fudi/fine/herbs/rush.png"),
	"bitterroot": preload("res://assets/fudi/fine/herbs/bitterroot.png"),
}

const PLANTS := preload("res://assets/fudi/ecology/plants.png")
const PROPS := preload("res://assets/fudi/ecology/props.png")
const RESOURCES := ["wood", "fiber", "ore", "crystal", "iron", "copper", "resin", "sand", "paper_ash", "memory_sand", "spirit_stone"]
enum Prop { STOVE = 11, CAMP, ASHES, NOTICE, SIGN }
const PIXEL_SCALE := 2.5
static var plant_rows := HERBS.keys()

static func chest_texture(mutated: bool, state: String) -> Texture2D:
	if not mutated:
		return CHESTS.normal_open if state == "opened" else CHESTS.normal_closed
	match state:
		"guarding":
			return CHESTS.mutated_guarding
		"cleared":
			return CHESTS.mutated_cleared
		"opened":
			return CHESTS.mutated_open
		_:
			return CHESTS.mutated_closed

static func draw_chest(canvas: CanvasItem, art: Texture2D, point: Vector2, extent: float, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect(art, Rect2(point - Vector2(extent * 0.5, extent), Vector2.ONE * extent), false, tint)

static func sun_height(hour: float) -> float:
	return maxf(0.0, sin((hour - 6.0) * PI / 12.0))

# Local sprite coordinates are relative to the planted foot. Mirror the sprite
# before projecting so its facing never flips the direction of the sunlight.
static func shadow_projection(foot: Vector2, sun: float) -> Transform2D:
	var reach := Vector2(11, 8).normalized() * lerpf(1.4, 0.73, sun)
	return Transform2D(Vector2.RIGHT, -reach, foot)

static func draw_shadow(canvas: CanvasItem, art: Texture2D, target: Rect2, source: Rect2, projection: Transform2D, opacity: float) -> void:
	canvas.draw_set_transform_matrix(projection)
	canvas.draw_texture_rect_region(art, target, source, Color(0.04, 0.07, 0.13, opacity))
	canvas.draw_set_transform(Vector2.ZERO)

static func season(elapsed: float) -> int:
	return floori(elapsed / 300.0) % 4

static func scenery_frame(kind: String, season_id: int) -> Array:
	return [SEASONS, Rect2(scenery_columns.find(kind) * 224, season_id * 224, 224, 224)]

static func wind_strength(climate: String) -> float:
	const STRENGTH := {"wind": 1.0, "storm": 0.85, "rain": 0.60, "snow": 0.50, "clear": 0.42, "fog": 0.30, "heat": 0.25}
	return STRENGTH[climate]

static func sway(point: Vector2, clock: float, wind: float) -> float:
	var phase := clock * 2.5 - point.x * 0.006 - point.y * 0.002
	var ripple := clock * 4.3 - point.x * 0.012 + point.y * 0.018
	return wind * (0.22 + 0.78 * sin(phase) + 0.20 * sin(ripple))

# Fixed cuts keep nearest sampling identical between frames, even for
# downscaled trees. The final strip anchors the roots, soil and shadow.
static func draw_foliage(canvas: CanvasItem, art: Texture2D, target: Rect2, source: Rect2, bend: float, tip: float, root: float) -> void:
	var sections := 3 if art == PLANTS else 7
	var scale_y := target.size.y / source.size.y
	var top := 0.0
	for step in range(sections, -1, -1):
		var bottom := source.size.y if step == 0 else roundf(lerpf(root, tip, sqrt((step - 0.5) / sections)))
		var strip := Rect2(source.position + Vector2(0, top), Vector2(source.size.x, bottom - top))
		var offset := Vector2(roundf(bend * step / sections) * PIXEL_SCALE, top * scale_y)
		canvas.draw_texture_rect_region(art, Rect2(target.position + offset, Vector2(target.size.x, strip.size.y * scale_y)), strip)
		top = bottom

static func draw_plant(canvas: CanvasItem, item: String, point: Vector2, stage: int, clock: float, wind: float, sun := 0.0) -> void:
	var row := plant_rows.find(item)
	assert(row >= 0)
	var source := Rect2(stage * 32, row * 32, 32, 32)
	var target := Rect2(point - Vector2(16, 28) * PIXEL_SCALE, source.size * PIXEL_SCALE)
	if sun > 0.0:
		# The low leaves spread outwards from the centre of the soil patch.
		var root := point - Vector2(0, 6)
		var projection := shadow_projection(root, sun).scaled_local(Vector2(1, 0.38))
		draw_shadow(canvas, PLANTS, Rect2(target.position - root, target.size), source, projection, 0.35 * sun)
	canvas.draw_ellipse(point - Vector2(0, 4), 19 + stage * 3, 6, Color(0.02, 0.04, 0.08, 0.36))
	if wind == 0.0:
		canvas.draw_texture_rect_region(PLANTS, target, source)
		return
	var bend := sway(point, clock, wind) * (1.4 + 0.55 * stage)
	draw_foliage(canvas, PLANTS, target, source, bend, 13 - 3 * stage, 21)

static func draw_prop(canvas: CanvasItem, index: int, point: Vector2) -> void:
	var source := Rect2(index * 48, 0, 48, 48)
	var target := Rect2(point - Vector2(24, 40) * PIXEL_SCALE, source.size * PIXEL_SCALE)
	canvas.draw_texture_rect_region(PROPS, target, source)
