extends RefCounted
## Finished map paintings. Navigation follows the visible roads, never image color guesses.
const PAINTED_REGIONS := ["grove", "post", "quarry", "ruins", "refuge", "wetland", "causeway", "kilnwood", "archive"]
# The world atlas uses the geometry in this script from other games too. Do not
# decode any Fudi painting unless its region is actually being drawn.
static var textures: Dictionary[String, Texture2D] = {}
static var paths: Dictionary[String, Texture2D] = {}
static var clearance: Dictionary[String, Image] = {}
static var opened := {"wetland": false, "causeway": false}
static var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/backgrounds/fudi/manifest.json")).maps

static func has_art(id: String) -> bool:
	return id in PAINTED_REGIONS

static func texture(id: String) -> Texture2D:
	if not has_art(id): return null
	if not textures.has(id):
		textures[id] = load("res://assets/backgrounds/fudi/%s.webp" % id) as Texture2D
	return textures[id]

static func apply_layouts(original: Dictionary) -> Dictionary:
	var result := original.duplicate(true)
	for id: String in layouts:
		var config: Dictionary = layouts[id]
		var data: Dictionary = result[id]
		data.spawn = Vector2(config.spawn[0], config.spawn[1])
		data.roads = []
		for lane: Array in config.roads:
			var points := []
			for point: Array in lane:
				points.append(Vector2(point[0], point[1]))
			data.roads.append(points)
		data.obstacles = []
		for block: Array in config.obstacles:
			data.obstacles.append(Rect2(block[0], block[1], block[2], block[3]))
		for i in range(data.sites.size()):
			data.sites[i][1] = Vector2(config.sites[i][0], config.sites[i][1])
		data.exits[0][1] = data.roads[0][0]
		data.exits[1][1] = data.roads[0][-1]
		data.exits[2][1] = data.roads[1][-1]
		data.art_radius = float(config.half_width)
	return result

static func path_texture(id: String) -> Texture2D:
	if not paths.has(id):
		paths[id] = load("res://assets/fudi/routes/%s-paths.png" % id)
		clearance[id] = paths[id].get_image()
	return paths[id]

# R = courtyards and branches, G = gated path, B = original roads.
# Resolve the narrow transition band of the original roads analytically for old saves.
static func on_ground(id: String, data: Dictionary, point: Vector2, margin: float) -> bool:
	if not clearance.has(id): path_texture(id)
	var d := clearance[id].get_pixel(int(point.x / 5), int(point.y / 5))
	if d.r8 >= margin + 32 or (opened.get(id, false) and d.g8 >= margin + 32):
		return true
	if d.b8 >= margin + 36: return true
	if d.b8 < margin + 28: return false
	var radius := float(data.art_radius) - margin
	if radius < 0:
		return false
	var extent: Vector2 = data.size
	for road: Array in data.roads:
		for i in range(road.size() - 1):
			if Geometry2D.get_closest_point_to_segment(point, road[i] * extent, road[i + 1] * extent).distance_squared_to(point) <= radius * radius:
				return true
	return false
