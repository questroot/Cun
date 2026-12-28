extends Node2D
## Low, non-interactive planting. Pots sit in front of facades but below actors.
const Maps := preload("res://scripts/scenes/fudi_maps.gd")
const Art := preload("res://scripts/scenes/fudi_material_art.gd")
const Buildings := preload("res://scripts/scenes/building_catalog.gd")
const SHEET := preload("res://assets/fudi/terrain/flowers.png")
enum Kind { ROSE, BAMBOO, LILY, IRIS, FERN, DAISY, SAGE, REED, PLUME, GOLD, BERRY, PINK }
const POTS := {
	"grove": Kind.ROSE, "post": Kind.BAMBOO, "ruins": Kind.LILY, "archive": Kind.IRIS,
	"quarry": Kind.BAMBOO, "refuge": Kind.ROSE, "wetland": Kind.LILY,
}
const VERGES := {
	"grove": [Kind.PINK, Kind.FERN, Kind.DAISY], "quarry": [Kind.PLUME, Kind.GOLD],
	"refuge": [Kind.FERN, Kind.SAGE, Kind.DAISY], "wetland": [Kind.FERN, Kind.SAGE, Kind.DAISY],
	"causeway": [Kind.PLUME, Kind.GOLD], "kilnwood": [Kind.GOLD, Kind.BERRY, Kind.PLUME],
	"snowridge": [Kind.BERRY, Kind.FERN, Kind.PLUME],
}
# The outside of river bends on the two paintings, clear of both bridge decks.
const BANKS := {
	"wetland": [
		Vector2(2010, 755), Vector2(2050, 828), Vector2(2630, 914), Vector2(2615, 1019),
		Vector2(2045, 977), Vector2(1990, 1095), Vector2(2055, 1160), Vector2(1990, 1418),
		Vector2(1950, 1490), Vector2(1940, 1615), Vector2(1865, 1690), Vector2(1880, 1783), Vector2(1810, 1974),
		Vector2(1760, 2165), Vector2(1690, 2225), Vector2(1695, 2356), Vector2(2280, 2356),
		Vector2(2230, 2430), Vector2(2190, 2547), Vector2(2020, 2676), Vector2(1925, 2738),
	],
	"causeway": [
		Vector2(2010, 408), Vector2(2000, 480), Vector2(2110, 637), Vector2(2240, 828),
		Vector2(2280, 1019), Vector2(2340, 1210), Vector2(2280, 1280), Vector2(2270, 1401),
		Vector2(2660, 255), Vector2(2770, 446), Vector2(2920, 637), Vector2(3030, 828),
		Vector2(3090, 871), Vector2(2790, 1974), Vector2(2820, 2074), Vector2(2980, 2165),
		Vector2(3150, 2356), Vector2(3155, 2440), Vector2(3230, 2547), Vector2(3690, 1974),
		Vector2(3820, 2165), Vector2(3880, 2260),
	],
}

var game
var weather: Node
var layouts := {}

func _init(scene: Control) -> void:
	game = scene
	weather = game.get_node("Weather")
	game.world_canvas.draw.connect(queue_redraw)

func _plant(bed: Array, reserved: Array, point: Vector2, kind: int) -> void:
	var id: String = game.region
	point = point.snapped(Vector2.ONE * Art.PIXEL_SCALE)
	if kind >= Kind.FERN and _on_road(Maps.MAPS[id], point): return
	if game.FieldEvents.reserved(id, point) or game.Routes.reserved(id, point) or game.Pots.reserved(id, point): return
	for other: Vector2 in reserved:
		if point.distance_squared_to(other) < 95 * 95: return
	for plant: Array in bed:
		if point.distance_squared_to(plant[0]) < 62 * 62: return
	bed.append([point, kind])

func layout() -> Array:
	var id: String = game.region
	var data: Dictionary = Maps.MAPS[id]
	var entrance := Buildings.entrance(id)
	var hall := Art.building_rect(id, entrance)
	var reserved := [entrance, Buildings.altar_position(id), data.spawn * data.size, data.spawn * data.size + Vector2(64, -10)]
	reserved.append_array(game.Lighting.LANTERNS.get(id, []))
	for entry: Array in data.sites + data.exits: reserved.append(entry[1] * data.size)
	# Keep harvested patches bare after loading a save.
	for patch: Array in game.Harvest.SITES[id].values(): reserved.append_array(patch)
	reserved.append_array(game.Harvest.PLOTS[id])
	for item: Dictionary in game.states[id].pickups + game.get_node("Chests").regions[id]: reserved.append(item.position)
	for npc: String in game.npcs.actors:
		if game.npcs.region_of(npc) == id: reserved.append(game.npcs.position_of(npc))
	if id == "quarry": reserved.append(game.jeweler.FOOT)
	if id == "grove": reserved.append(game.arena.MONUMENT)
	var gate: Dictionary = game.boss_room.entrance()
	if not gate.is_empty(): reserved.append(gate.position)
	var bed := []
	var buildings := [hall]
	for house: Array in Maps.Art.BLOCKS.get(id, []): buildings.append(house[1])
	if POTS.has(id):
		for i in buildings.size():
			var rect: Rect2 = buildings[i]
			for side: float in [0.16, 0.84]:
				var kind: int = POTS[id] if i == 0 or side < 0.5 else (POTS[id] + i) % 4
				_plant(bed, reserved, rect.position + rect.size * Vector2(side, 1.015), kind)
	for point: Vector2 in BANKS.get(id, []):
		_plant(bed, reserved, point, Kind.PLUME if int(point.y) % 3 == 0 else Kind.REED)
	if VERGES.has(id):
		var rng := RandomNumberGenerator.new()
		rng.seed = 2134 + Maps.IDS.find(id)
		var types: Array = VERGES[id]
		for road: Array in data.roads:
			for i in range(1, road.size()):
				var a: Vector2 = road[i-1] * data.size
				var b: Vector2 = road[i] * data.size
				var normal := a.direction_to(b).orthogonal()
				var count := ceili(a.distance_to(b) / 190.0)
				for n in count:
					var base := a.lerp(b, (n + rng.randf()) / count)
					var offset := normal * rng.randf_range(150, 330) * (1 if n % 2 else -1)
					for j in rng.randi_range(1, 3):
						var point := base + offset + Vector2(j * 75, rng.randf_range(-35, 35))
						if not Maps.walkable(id, point, 24): continue
						if buildings.any(func(rect: Rect2) -> bool: return rect.grow(50).has_point(point)): continue
						_plant(bed, reserved, point, types[rng.randi_range(0, types.size()-1)])
	bed.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	return bed

static func _on_road(data: Dictionary, point: Vector2) -> bool:
	for road: Array in data.roads:
		for i in range(1, road.size()):
			var closest := Geometry2D.get_closest_point_to_segment(point, road[i-1] * data.size, road[i] * data.size)
			if closest.distance_squared_to(point) < 145 * 145: return true
	return false

func _draw() -> void:
	if game.boss_room.active: return
	var id: String = game.region
	if not layouts.has(id):
		layouts[id] = layout()
	var view: Rect2 = game.visible_world().grow(120)
	var season := 3 if id == "snowridge" else Art.season(weather.elapsed)
	var wind: float = weather.visual_wind()
	var sun: float = game.field_sun()
	for plant: Array in layouts[id]:
		var foot: Vector2 = plant[0]
		if not view.has_point(foot): continue
		var kind: int = plant[1]
		var source := Rect2(kind * 48, season * 48, 48, 48)
		var target := Rect2(foot - Vector2(24, 43) * Art.PIXEL_SCALE, source.size * Art.PIXEL_SCALE)
		if sun > 0.0:
			var shadow := Art.shadow_projection(foot, sun).scaled_local(Vector2(1, 0.53))
			Art.draw_shadow(self, SHEET, Rect2(target.position - foot, target.size), source, shadow, 0.29 * sun)
		draw_ellipse(foot, 28 if kind < Kind.FERN else 38, 8, Color("#15152960"))
		var bend := Art.sway(foot, weather.elapsed, wind) * (3.2 if kind in [Kind.REED, Kind.PLUME] else 1.8)
		if absf(bend) < 0.5:
			draw_texture_rect_region(SHEET, target, source)
		else:
			Art.draw_foliage(self, SHEET, target, source, bend, 5, 30 if kind < Kind.FERN else 41)
