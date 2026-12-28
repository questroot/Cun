extends RefCounted
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
## Terrain, snowbound cliffs and roadside props.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const SCENERY := {
	"grove": [["camphor", Vector2(0.60, 0.63)], ["shrub", Vector2(0.75, 0.55)]],
	"post": [["camphor", Vector2(0.35, 0.38)], ["shrub", Vector2(0.19, 0.39)], ["camphor", Vector2(0.60, 0.88)], ["shrub", Vector2(0.62, 0.43)]],
	"quarry": [["pine", Vector2(0.46, 0.45)], ["shrub", Vector2(0.56, 0.55)], ["pine", Vector2(0.70, 0.27)], ["shrub", Vector2(0.21, 0.30)]],
	"ruins": [["lotus", Vector2(0.22, 0.24)], ["reeds", Vector2(0.26, 0.37)], ["lotus", Vector2(0.56, 0.75)], ["reeds", Vector2(0.86, 0.44)]],
	"refuge": [["pine", Vector2(0.30, 0.24)], ["shrub", Vector2(0.19, 0.43)], ["pine", Vector2(0.66, 0.44)], ["shrub", Vector2(0.77, 0.81)]],
	"wetland": [["reeds", Vector2(0.24, 0.56)], ["lotus", Vector2(0.54, 0.44)], ["reeds", Vector2(0.74, 0.70)], ["lotus", Vector2(0.77, 0.33)]],
	"causeway": [["reeds", Vector2(0.20, 0.29)], ["lotus", Vector2(0.40, 0.53)], ["reeds", Vector2(0.60, 0.72)], ["lotus", Vector2(0.81, 0.36)]],
	"kilnwood": [["charred_pine", Vector2(0.20, 0.40)], ["pine", Vector2(0.70, 0.44)], ["charred_pine", Vector2(0.43, 0.85)], ["pine", Vector2(0.39, 0.20)]],
	"archive": [["lotus", Vector2(0.18, 0.45)], ["shrub", Vector2(0.70, 0.46)], ["camphor", Vector2(0.87, 0.61)], ["reeds", Vector2(0.42, 0.40)]],
	"snowridge": [["snow_pine", Vector2(0.17, 0.44)], ["snow_pine", Vector2(0.29, 0.58)], ["snow_pine", Vector2(0.53, 0.16)], ["snow_pine", Vector2(0.66, 0.68)]],
}

const CRAGS = preload("res://assets/fudi/terrain/crags.png")
const GRID = preload("res://assets/fudi/terrain/paintings.png")
const BRUSHES = preload("res://assets/fudi/terrain/brushes.png")
const PAVING := {
	"grove": "#be9e6b", "post": "#948972", "quarry": "#b16b46",
	"ruins": "#608487", "refuge": "#94865c", "wetland": "#918858",
	"causeway": "#968d76", "kilnwood": "#775639", "archive": "#988799",
}
const TERRACES := {
	"refuge": [Vector2(2600, 1920), preload("res://assets/fudi/routes/refuge-terrace.png")],
	"causeway": [Vector2(940, 2050), preload("res://assets/fudi/routes/causeway-terrace.png")],
	"kilnwood": [Vector2(3090, 1980), preload("res://assets/fudi/routes/kilnwood-terrace.png")],
}
static var snow_grid: ImageTexture
static var snow_cells: Image

static func create_ground() -> TextureRect:
	var ground := TextureRect.new()
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.show_behind_parent = true
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://scripts/scenes/fudi_terrain.gdshader")
	shader.set_shader_parameter("brushes", BRUSHES)
	shader.set_shader_parameter("current", preload("res://assets/fudi/terrain/current.png"))
	shader.set_shader_parameter("rings", preload("res://assets/fudi/terrain/rain-rings.png"))
	shader.set_shader_parameter("foliage", preload("res://assets/fudi/terrain/foliage.png"))
	shader.set_shader_parameter("lamp_art", preload("res://assets/fudi/lantern.png"))
	ground.material = shader
	return ground

static func set_ground(ground: TextureRect, id: String) -> void:
	ground.size = Maps.MAPS[id].size
	var material := ground.material as ShaderMaterial
	material.set_shader_parameter("extent", ground.size)
	material.set_shader_parameter("snowridge", id == "snowridge")
	if id == "snowridge":
		if snow_grid == null:
			snow_cells = _snow_grid()
			snow_grid = ImageTexture.create_from_image(snow_cells)
		ground.texture = snow_grid
		material.set_shader_parameter("painting", load("res://assets/backgrounds/fudi/snowridge.webp"))
		material.set_shader_parameter("cells", ground.texture)
		material.set_shader_parameter("grid_origin", Vector2i.ZERO)
	else:
		ground.texture = Maps.Art.texture(id)
		material.set_shader_parameter("painting", ground.texture)
		material.set_shader_parameter("shore", load("res://assets/fudi/terrain/%s-shore.png" % id))
		material.set_shader_parameter("paths", Maps.Art.path_texture(id))
		var area := Rect2()
		if TERRACES.has(id):
			var ledge: Texture2D = TERRACES[id][1]
			area = Rect2(TERRACES[id][0], ledge.get_size() * 2.5)
			material.set_shader_parameter("terrace", ledge)
		material.set_shader_parameter("terrace_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
		material.set_shader_parameter("open_path", Maps.Art.opened.get(id, false))
		material.set_shader_parameter("paving", Color(PAVING[id]))
		material.set_shader_parameter("masonry", id in ["grove", "post", "archive", "ruins", "causeway"])
		material.set_shader_parameter("bridge", id == "causeway")
		var index := Maps.Art.PAINTED_REGIONS.find(id)
		material.set_shader_parameter("cells", GRID)
		material.set_shader_parameter("grid_origin", Vector2i(index % 3 * 192, floori(index / 3.0) * 128))

# Snow, frost grass, ice, gravel paths, and paved landings at the three landmarks.
static func _snow_grid() -> Image:
	var data: Dictionary = Maps.MAPS.snowridge
	var size := Vector2i(data.size / 20.0)
	var cells := Image.create(size.x, size.y, false, Image.FORMAT_L8)
	var noise := FastNoiseLite.new()
	noise.seed = 635
	noise.frequency = 0.022
	noise.fractal_octaves = 2
	for y in size.y:
		for x in size.x:
			var point := (Vector2(x, y) + Vector2(0.5, 0.5)) * 20.0
			var wind := noise.get_noise_2d(x, y * 1.7)
			var kind := 1 if wind < -0.31 else (2 if wind > 0.34 else 0)
			for road: Array in data.roads:
				for i in range(1, road.size()):
					var near := Geometry2D.get_closest_point_to_segment(point, road[i - 1] * data.size, road[i] * data.size)
					if point.distance_to(near) < 76.0 + wind * 32.0:
						kind = 3
			for site: Array in data.sites:
				if point.distance_to(site[1] * data.size) < 142:
					kind = 4
			var arena := point.distance_to(Vector2(0.76, 0.54) * data.size)
			if arena < 565 + wind * 25:
				kind = 2 if arena < 510 else 4
			cells.set_pixel(x, y, Color8(kind, kind, kind))
	return cells

static func paint(canvas: CanvasItem, id: String, visible: Rect2, clock := 0.0, wind := 0.0, sun := 0.0) -> void:
	if id == "snowridge":
		var obstacles := Maps.obstacles(id)
		# Obstacle 2 is the observatory, drawn as a separate building.
		var ridges := [0, 1, 3]
		for i in ridges.size():
			var rect: Rect2 = obstacles[ridges[i]]
			var origin := Vector2(rect.get_center().x, rect.end.y) - Vector2(120, 294) * 2.5
			var target := Rect2(origin.round(), Vector2(240, 300) * 2.5)
			if visible.intersects(target):
				canvas.draw_texture_rect_region(CRAGS, target, Rect2(240 * i, 0, 240, 300))
		canvas.draw_rect(Maps.bounds(id).grow(-20), Color("#779399"), false, 8)
	draw_scenery(canvas, id, visible, clock, wind, sun)

static func scenery_rect(kind: String, point: Vector2) -> Rect2:
	var size: Vector2 = Art.SCENERY[kind].get_size()
	size *= (260.0 if kind in ["camphor", "pine", "charred_pine", "snow_pine"] else 115.0) / size.y
	return Rect2(point - Vector2(size.x * 0.5, size.y), size)

static func shadow_transform(rect: Rect2, sun: float) -> Transform2D:
	# The seasonal atlas leaves a small transparent margin below the roots.
	var root := Vector2(rect.position.x, rect.end.y - rect.size.y * 0.03)
	var projection := Art.shadow_projection(root, sun).scaled_local(rect.size * Vector2(1.0, 0.7))
	return projection.translated_local(Vector2(0, -0.97))

static func draw_scenery(canvas: CanvasItem, id: String, visible: Rect2, clock: float, wind: float, sun := 0.0) -> void:
	const BEND := {"camphor": 5.0, "pine": 4.0, "charred_pine": 3.0, "snow_pine": 3.5, "reeds": 5.5, "lotus": 3.0, "shrub": 3.5}
	const WATER := [Vector2(0.20, 0.29), Vector2(0.40, 0.53), Vector2(0.60, 0.72)]
	var season := Art.season(clock)
	var data: Dictionary = Maps.MAPS[id]
	var building := Art.building_rect(id, Buildings.entrance(id))
	# Authored ground/water placements avoid putting tree roots into painted rivers.
	for prop: Array in SCENERY[id]:
		var point: Vector2 = prop[1] * data.size
		var rect := scenery_rect(prop[0], point)
		var size := rect.size
		if building.intersects(rect): continue
		var water: bool = id == "causeway" and prop[1] in WATER
		var bounds := rect.grow(52)
		var shadow: Transform2D
		if sun > 0.0 and not water:
			shadow = shadow_transform(rect, sun)
			bounds = bounds.merge(shadow * Rect2(0, 0, 1, 1))
		if not visible.intersects(bounds): continue
		var frame := Art.scenery_frame(prop[0], season)
		var art: Texture2D = frame[0]
		var source: Rect2 = frame[1]
		# Only the three stands out in the causeway channel have open water below.
		if water:
			var reflection := Rect2(Vector2(rect.position.x, rect.end.y - size.y * 0.04), size * Vector2(1, -0.23))
			canvas.draw_texture_rect_region(art, reflection, source, Color(0.47, 0.74, 0.88, 0.4))
		elif sun > 0.0:
			Art.draw_shadow(canvas, art, Rect2(0, 0, 1, 1), source, shadow, 0.40 * sun)
		canvas.draw_ellipse(point - Vector2(0, size.y * 0.03), size.x * 0.19, size.x * 0.04, Color(0.02, 0.04, 0.08, 0.42))
		if wind == 0.0:
			canvas.draw_texture_rect_region(art, rect, source)
			continue
		var bend: float = Art.sway(point, clock, wind) * BEND[prop[0]]
		Art.draw_foliage(canvas, art, rect, source, bend, source.size.y * 0.017, source.size.y * 0.76)

static func _box(color: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	return box

static func building(canvas: CanvasItem, rect: Rect2, wall: Color, accent: Color) -> void:
	canvas.draw_style_box(_box(Color(0.02, 0.03, 0.04, 0.35), Color.TRANSPARENT), Rect2(rect.position + Vector2(16, 20), rect.size))
	canvas.draw_style_box(_box(wall.darkened(0.22), accent.darkened(0.3)), rect)
	var roof := Rect2(rect.position - Vector2(12, 32), Vector2(rect.size.x + 24, rect.size.y * 0.52))
	canvas.draw_style_box(_box(wall.lightened(0.1), accent), roof)
	canvas.draw_line(roof.position + Vector2(12, 12), Vector2(roof.end.x - 12, roof.position.y + 12), Color(accent, 0.6), 4)
	for n in range(3):
		var point := Vector2(rect.position.x + rect.size.x * (n + 1) / 4, rect.end.y - 35)
		canvas.draw_rect(Rect2(point - Vector2(9, 18), Vector2(18, 24)), Color(accent, 0.4))

static func landmark(canvas: CanvasItem, point: Vector2, kind: String, accent: Color) -> void:
	match kind:
		"stove", "table", "workshop", "post", "archive", "camp":
			building(canvas, Rect2(point - Vector2(48, 76), Vector2(96, 76)), Color("#675e4f"), accent)
			if kind == "stove":
				canvas.draw_circle(point - Vector2(0, 18), 14, Color("#f7c178"))
			if kind == "post":
				canvas.draw_rect(Rect2(point - Vector2(22, 65), Vector2(44, 28)), Color("#e4d9b1"))
				canvas.draw_line(point - Vector2(22, 65), point - Vector2(0, 47), Color("#897a5e"), 2)
		"tower", "beacon", "terminal":
			canvas.draw_rect(Rect2(point - Vector2(20, 110), Vector2(40, 108)), Color("#647a7b"))
			canvas.draw_circle(point - Vector2(0, 108), 28, accent)
			canvas.draw_circle(point - Vector2(0, 108), 19, Color("#253c43"))
			canvas.draw_line(point - Vector2(0, 108), point - Vector2(-11, 117), accent, 3, true)
			VFX.cue_arc(canvas, point - Vector2(0, 108), 38.0, 0.0, TAU, 3.0, Color(accent, 0.28))
		"statue":
			canvas.draw_rect(Rect2(point - Vector2(33, 12), Vector2(66, 18)), Color("#758485"))
			canvas.draw_colored_polygon(PackedVector2Array([point + Vector2(-24, -12), point + Vector2(-14, -68), point + Vector2(14, -68), point + Vector2(24, -12)]), Color("#9fa9a4"))
			canvas.draw_circle(point - Vector2(0, 84), 17, Color("#b7bdb2"))
		"garden":
			for n in range(5):
				canvas.draw_circle(point + Vector2((n - 2) * 22, -25), 12, Color("#a4c58a"))
		"letters":
			canvas.draw_rect(Rect2(point - Vector2(58, 78), Vector2(116, 66)), Color("#756b56"))
			for n in range(5):
				canvas.draw_rect(Rect2(point + Vector2(-48 + n * 20, -66 + n % 2 * 16), Vector2(15, 26)), Color("#e3d6b2"))
