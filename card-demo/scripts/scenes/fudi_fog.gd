extends ColorRect
## R = current sight, G = previously seen. The save only carries one bit per cell.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")
const ROOMS := ["chamber", "hoist"]
const RANGE := 19
var radius := RANGE
var memory := {}
var mask: Image
var sight: ImageTexture
var walls: Image
var cell: Vector2
var center: Vector2i
var area := ""
var seen := PackedByteArray()
var roof := Rect2i()
var sheltered := false

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/scenes/fudi_fog.gdshader")

static func grid(id: String) -> Vector2i:
	if id in ROOMS: return Vector2i(64, 29)
	return Vector2i((Maps.MAPS[id].size / 40.0).ceil())

static func byte_count(dims: Vector2i) -> int:
	return (dims.x * dims.y + 7) >> 3

static func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	for key: String in data:
		if not (key in Maps.IDS or key in ROOMS): return false
		var bits: Variant = data[key]
		if not bits is String or bits.length() != byte_count(grid(key)) * 2 or not bits.is_valid_hex_number() or bits.begins_with("-") or bits.begins_with("+"): return false
	return true

func remember() -> void:
	if area != "": memory[area] = seen.hex_encode()

func enter(id: String, art: Texture2D, extent: Vector2, obstacles: Array) -> void:
	remember()
	area = id
	size = extent
	visible = id not in Maps.TOWNS
	sheltered = false
	var dims := grid(id)
	cell = extent / Vector2(dims)
	center = Vector2i(-1, -1)
	seen = PackedByteArray()
	if memory.has(id):
		seen = memory[id].hex_decode()
	else:
		seen.resize(byte_count(dims))
	mask = Image.create_empty(dims.x, dims.y, false, Image.FORMAT_RG8)
	if not visible:
		# Visited town keys also unlock return travel to the outer ring.
		seen.fill(255)
		mask.fill(Color.YELLOW)
		return
	material.set_shader_parameter("town_edge", Maps.TOWN_FRACTION if id in Maps.MIXED else 0.0)
	material.set_shader_parameter("sheltered", false)
	walls = Image.create_empty(dims.x, dims.y, false, Image.FORMAT_L8)
	for block: Rect2 in obstacles:
		walls.fill_rect(Rect2i((block.position / cell).floor(), (block.size / cell).ceil()), Color.WHITE)
	for i in dims.x * dims.y:
		if seen[i >> 3] & (1 << (i % 8)): mask.set_pixel(i % dims.x, i / dims.x, Color.GREEN)
	sight = ImageTexture.create_from_image(mask)
	material.set_shader_parameter("vision", sight)
	material.set_shader_parameter("land", art)
	material.set_shader_parameter("snow", id == "snowridge")
	var routes := Maps.Art.has_art(id)
	material.set_shader_parameter("roads", routes)
	if routes: material.set_shader_parameter("paths", Maps.Art.path_texture(id))

func outside(game) -> void:
	var id: String = game.region
	# Only the snowfield still has solid ridges at the old map rectangles.
	var blocks: Array[Rect2] = []
	if id == "snowridge": blocks = Maps.obstacles(id)
	var building := Landscape.Art.building_rect(id, Landscape.Buildings.entrance(id))
	blocks.append(Rect2(building.position + building.size * Vector2(0.14, 0.72), building.size * Vector2(0.72, 0.18)))
	for prop: Array in Landscape.SCENERY[id]:
		if prop[0] in ["pine", "camphor", "snow_pine", "charred_pine"]:
			blocks.append(Rect2(prop[1] * game.ground.size - Vector2(34, 55), Vector2(68, 55)))
	enter(id, game.ground.texture, game.ground.size, blocks)
	roof = Rect2i((building.position / cell).floor(), (building.size / cell).ceil()).grow(1)

func in_sight(point: Vector2) -> bool:
	if not visible or Maps.safe(area, point): return true
	if sheltered: return false
	var p := Vector2i((point / cell).floor())
	return Rect2i(Vector2i.ZERO, mask.get_size()).has_point(p) and mask.get_pixelv(p).r > 0

func explore(foot: Vector2, scout := false) -> void:
	var next_radius := roundi(RANGE * 1.25) if scout else RANGE
	if not visible:
		radius = next_radius
		return
	var safe := Maps.safe(area, foot)
	material.set_shader_parameter("foot", foot / cell)
	var tile := Vector2i((foot / cell).floor())
	if safe == sheltered and radius == next_radius and (safe or tile == center): return
	sheltered = safe
	material.set_shader_parameter("sheltered", sheltered)
	var dims := mask.get_size()
	var bounds := Rect2i(Vector2i.ZERO, dims)
	# Clear only the last patch, keeping the green exploration channel.
	if center.x >= 0:
		var patch := Rect2i(center, Vector2i.ONE).grow(radius).intersection(bounds)
		for y in range(patch.position.y, patch.end.y):
			for x in range(patch.position.x, patch.end.x):
				if mask.get_pixel(x, y).r > 0: mask.set_pixel(x, y, Color.GREEN)
	radius = next_radius
	if sheltered:
		center = Vector2i(-1, -1)
		sight.update(mask)
		return
	center = tile
	var rays := 8 * radius + 8
	for i in rays:
		var step := Vector2.from_angle(TAU * i / rays)
		for d in radius + 1:
			var at := center + Vector2i((step * d).round())
			if not bounds.has_point(at): break
			var index := at.y * dims.x + at.x
			mask.set_pixelv(at, Color.YELLOW)
			seen[index >> 3] |= 1 << (index % 8)
			if d > 1 and walls.get_pixelv(at).r > 0: break
	# A wall blocks sight beyond it, but the roof above the doorway is still visible.
	if roof.has_area() and roof.grow(7).has_point(center):
		var surface := roof.intersection(bounds).intersection(Rect2i(center, Vector2i.ONE).grow(radius))
		mask.fill_rect(surface, Color.YELLOW)
		for y in range(surface.position.y, surface.end.y):
			for x in range(surface.position.x, surface.end.x):
				var i := y * dims.x + x
				seen[i >> 3] |= 1 << (i % 8)
	sight.update(mask)
