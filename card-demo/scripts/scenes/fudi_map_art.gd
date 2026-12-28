extends RefCounted
## Finished map paintings. Navigation follows the visible roads, never image color guesses.
const PAINTED_REGIONS := ["grove", "post", "quarry", "ruins", "refuge", "wetland", "causeway", "kilnwood", "archive"]
# Street buildings share one layout with navigation. Each rectangle includes the eaves.
const BLOCKS := {
	"grove": [
		["wetland", Rect2(2600, 120, 425, 250)],
		["refuge", Rect2(1420, 275, 270, 180)],
		["post", Rect2(2025, 360, 290, 200)],
		["wetland", Rect2(190, 845, 390, 225)],
		["grove", Rect2(2045, 1020, 440, 275)],
		["kilnwood", Rect2(2850, 1675, 380, 245)],
		["refuge", Rect2(1300, 1900, 325, 210)],
	],
	"post": [
		["grove", Rect2(1410, 275, 420, 265)],
		["kilnwood", Rect2(2150, 340, 420, 275)],
		["post", Rect2(1790, 770, 420, 290)],
		["refuge", Rect2(155, 940, 360, 235)],
		["grove", Rect2(1460, 1160, 360, 225)],
		["quarry", Rect2(2960, 1280, 320, 295)],
		["grove", Rect2(2520, 1430, 430, 275)],
		["wetland", Rect2(1040, 1715, 345, 205)],
	],
	"ruins": [
		["archive", Rect2(1600, 230, 405, 290)],
		["wetland", Rect2(2585, 390, 365, 215)],
		["ruins", Rect2(2070, 350, 430, 385)],
		["refuge", Rect2(1450, 820, 420, 275)],
		["wetland", Rect2(155, 885, 420, 245)],
		["grove", Rect2(2970, 1170, 395, 250)],
		["archive", Rect2(1140, 1730, 410, 290)],
		["ruins", Rect2(2350, 2140, 380, 350)],
	],
	"archive": [
		["ruins", Rect2(2450, 540, 425, 385)],
		["wetland", Rect2(2930, 670, 465, 270)],
		["archive", Rect2(1960, 640, 460, 330)],
		["ruins", Rect2(795, 910, 320, 290)],
		["post", Rect2(1465, 1030, 465, 315)],
		["post", Rect2(3970, 1360, 425, 290)],
		["archive", Rect2(3610, 1520, 360, 260)],
		["ruins", Rect2(1350, 2090, 370, 335)],
		["refuge", Rect2(3410, 2345, 390, 260)],
		["wetland", Rect2(1845, 2690, 435, 255)],
	],
}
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
		data.bases = []
		if BLOCKS.has(id):
			for block: Array in BLOCKS[id]:
				var rect: Rect2 = block[1]
				data.bases.append(Rect2(rect.position + rect.size * Vector2(0.10, 0.40), rect.size * Vector2(0.80, 0.48)))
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
	for base: Rect2 in data.bases:
		if base.grow(margin).has_point(point): return false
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
