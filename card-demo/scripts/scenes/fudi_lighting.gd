extends Node2D
## Draw the scenery and light it before interaction markers, combat and the HUD.
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Mailbox = preload("res://scripts/scenes/fudi_mailbox.gd")
const Ecology = preload("res://scripts/scenes/weather_ecology.gd")
const LANTERN = preload("res://assets/fudi/lantern.png")
const BRIDGE_RAIL = preload("res://assets/fudi/routes/rope-rail.png")
var facade := preload("res://scripts/scenes/fudi_facade.gd").new()

# Stone lanterns are anchored at the base. Painted lights use the flame centre.
const LANTERNS := {
	"grove": [Vector2(181, 1124), Vector2(1085, 1028), Vector2(511, 916)],
	"post": [Vector2(373, 1146), Vector2(1240, 1212)],
	"ruins": [Vector2(805, 1336)],
	"wetland": [Vector2(852, 1533)],
	"kilnwood": [Vector2(456, 1444), Vector2(1214, 1635)],
	"archive": [Vector2(454, 1510), Vector2(1040, 1698)],
	"snowridge": [Vector2(586, 1618), Vector2(1030, 1780)],
}
const WARM := {
	"grove": [
		Vector2(142, 1319), Vector2(669, 371), Vector2(1122, 484), Vector2(1515, 978),
		Vector2(1696, 172), Vector2(1907, 172), Vector2(2050, 1769), Vector2(2975, 1264),
		Vector2(3154, 1368),
	],
	"post": [Vector2(69, 1592)],
	"quarry": [
		Vector2(507, 1111), Vector2(1105, 1065), Vector2(1897, 496), Vector2(2306, 1075),
		Vector2(2522, 997), Vector2(2801, 1332), Vector2(3124, 481),
	],
	"refuge": [
		Vector2(868, 1288), Vector2(855, 872), Vector2(1422, 842), Vector2(2141, 623),
		Vector2(2356, 623), Vector2(2720, 1619), Vector2(3614, 1188), Vector2(3522, 1894),
		Vector2(4169, 1458), Vector2(2170, 2287),
	],
	"wetland": [
		Vector2(162, 1437), Vector2(1424, 1343), Vector2(1502, 1000), Vector2(2248, 344),
		Vector2(2418, 253), Vector2(3058, 1387), Vector2(3583, 1452), Vector2(4290, 895),
		Vector2(1873, 1625), Vector2(1721, 1625), Vector2(2427, 2366), Vector2(2278, 2629),
		Vector2(2850, 2583), Vector2(744, 136), Vector2(1008, 223), Vector2(1328, 284),
		Vector2(136, 439), Vector2(373, 95), Vector2(283, 681), Vector2(611, 752),
	],
	"causeway": [
		Vector2(442, 1085), Vector2(820, 1142), Vector2(1167, 1090), Vector2(1448, 688),
		Vector2(2145, 1678), Vector2(2502, 1705), Vector2(3217, 972), Vector2(3367, 978),
		Vector2(3686, 644), Vector2(3880, 644), Vector2(4420, 1098),
	],
	"kilnwood": [Vector2(1908, 1729), Vector2(3212, 845), Vector2(3443, 645)],
	"archive": [Vector2(189, 2060), Vector2(604, 480), Vector2(3439, 598), Vector2(4634, 2655)],
}
const COOL := {
	"grove": [Vector2(225, 964)],
	"post": [Vector2(1453, 731)],
	"ruins": [
		Vector2(342, 1575), Vector2(1039, 896), Vector2(1695, 1206), Vector2(332, 234),
		Vector2(890, 220), Vector2(1631, 319), Vector2(2957, 124), Vector2(3788, 638),
		Vector2(398, 2153),
	],
	"archive": [Vector2(251, 937), Vector2(969, 914), Vector2(2655, 1392), Vector2(4634, 205)],
}
# Window, furnace or crystal positions relative to each building sprite.
const WINDOWS := {
	"grove": [Vector2(0.28, 0.37), Vector2(0.50, 0.74), Vector2(0.72, 0.37)],
	"post": [Vector2(0.35, 0.72), Vector2(0.59, 0.72)],
	"quarry": [Vector2(0.44, 0.73)],
	"ruins": [Vector2(0.50, 0.08), Vector2(0.50, 0.68)],
	"refuge": [Vector2(0.22, 0.52), Vector2(0.50, 0.61), Vector2(0.77, 0.52)],
	"wetland": [Vector2(0.19, 0.48), Vector2(0.50, 0.51), Vector2(0.81, 0.48)],
	"causeway": [Vector2(0.41, 0.64), Vector2(0.59, 0.64)],
	"kilnwood": [Vector2(0.50, 0.64)],
	"archive": [Vector2(0.50, 0.46)],
	"snowridge": [Vector2(0.50, 0.73)],
}
# RGB is diffuse skylight, alpha controls the amount of low mist.
const SKY := {
	"rain": Color(0.31, 0.46, 0.70, 0.048), "clear": Color(0.61, 0.69, 0.85, 0.022),
	"fog": Color(0.39, 0.47, 0.68, 0.108), "wind": Color(0.46, 0.60, 0.77, 0.045),
	"heat": Color(0.70, 0.61, 0.67, 0.035), "storm": Color(0.31, 0.41, 0.65, 0.072),
	"snow": Color(0.42, 0.55, 0.77, 0.074),
}

var game: Control
var weather: Node
var lighting := ShaderMaterial.new()
var overlay := ColorRect.new()
var lights := PackedVector4Array()
var lit_region := ""
const TIMES := [0.0, 4.5, 5.8, 7.0, 9.0, 12.0, 15.0, 17.6, 18.6, 20.0, 24.0]
const DAY := ["#573e56", "#55394e", "#ad7787", "#ffdfba", "#fff6ed", "#ffffff", "#fff6ea", "#ffbd89", "#b4758e", "#603f6a", "#573e56"]

func _init(scene: Control) -> void:
	game = scene
	weather = game.get_node("Weather")
	show_behind_parent = true
	game.world_canvas.draw.connect(queue_redraw)
	lighting.shader = preload("res://scripts/scenes/fudi_lighting.gdshader")
	overlay.material = lighting
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.size = game.VIEW_SIZE
	add_child(facade)
	add_child(overlay)

func _light(point: Vector2, radius: float, power: float) -> void:
	if game.smooth_graphics and lights.size() >= 8: return
	if overlay.get_rect().grow(radius).has_point(point):
		var t: float = weather.elapsed
		var flicker := 1.0 + 0.035 * sin(t * 3.6 + point.x) + 0.025 * sin(t * 6.8 + point.y)
		lights.append(Vector4(point.x, point.y, radius, power * flicker))

func _draw() -> void:
	var id: String = game.region
	var view: Rect2 = game.visible_world()
	overlay.position = view.position
	lights.clear()
	var wind: float = weather.visual_wind()
	var cover: float = weather.snow_cover()
	game.ground.material.set_shader_parameter("snow_cover", cover)
	weather.draw_tracks(self, view, cover)
	Landscape.paint(self, id, view, weather.elapsed, wind)
	var rect := Art.building_rect(id, Buildings.entrance(id))
	if view.intersects(rect.expand(rect.end + Vector2(235, 160))):
		facade.draw(self, game, id, rect, weather.hour(), cover)
	else:
		facade.hide()
	for window: Vector2 in WINDOWS[id]:
		_light(rect.position + rect.size * window, 270, -0.88 if id == "ruins" else 0.94)
	for foot: Vector2 in LANTERNS.get(id, []):
		draw_set_transform(foot, 0, Vector2(1, 0.26))
		draw_circle(Vector2.ZERO, 34, Color(0.02, 0.02, 0.04, 0.54))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(LANTERN, Rect2(foot - Vector2(32, 96), LANTERN.get_size() * 2), false)
		_light(foot - Vector2(0, 58), 370, 1.02)
	for point: Vector2 in WARM.get(id, []):
		_light(point, 350, 1.05)
	for point: Vector2 in COOL.get(id, []):
		_light(point, 350, -0.78)
	if id == "snowridge":
		_light(Maps.site_position(id, 0) - Vector2(0, 35), 275, 0.94)
		for i in [1, 2]:
			_light(Maps.site_position(id, i) - Vector2(0, 108), 335, -0.90)
	_draw_field(id, view.grow(100), wind)
	_event_lights(id)
	game.ground.material.set_shader_parameter("wind", wind)
	_update_shader(id, view)

func _draw_field(id: String, view: Rect2, wind: float) -> void:
	var data: Dictionary = Maps.MAPS[id]
	var state: Dictionary = game.states[id]
	for i in data.sites.size():
		var point := Maps.site_position(id, i)
		if id == "snowridge":
			Landscape.landmark(self, point, data.sites[i][3], Color(data.accent))
		elif id != "post" or i != 0:
			Art.draw_prop(self, Art.Prop.STOVE if id == "grove" and i == 0 else Art.Prop.NOTICE, point)
	var camp: Vector2 = data.spawn * data.size + Vector2(64, -10)
	Art.draw_prop(self, Art.Prop.ASHES if state.rested else Art.Prop.CAMP, camp)
	if not state.rested:
		_light(camp - Vector2(0, 18), 190, 0.76)
	for gate: Array in data.exits:
		if game.gate_vfx.openings.get(gate[0], 0.0) > 0: continue
		draw_set_transform(gate[1] * data.size, 0, Vector2(-1 if gate[1].x < 0.5 else 1, 1))
		Art.draw_prop(self, Art.Prop.SIGN, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	for pickup: Dictionary in state.pickups:
		if pickup.get("weather_growth", false) or not view.has_point(pickup.position): continue
		if Art.HERBS.has(pickup.item):
			Art.draw_plant(self, pickup.item, pickup.position, 2, weather.elapsed, wind)
		elif not game.Loot.ITEMS.has(pickup.item):
			Art.draw_prop(self, Art.RESOURCES.find(pickup.item), pickup.position)

func _event_lights(id: String) -> void:
	game.field_events.add_lights(self)
	if id == "causeway" and Maps.Art.opened.causeway:
		for y: float in [1124.0, 1344.0]:
			draw_texture_rect(BRIDGE_RAIL, Rect2(2235, y - 80, 1000, 80), false)
			for x: float in [2255.0, 3215.0]:
				_light(Vector2(x, y - 64), 250, 0.97)
	if id == "grove":
		_light(game.Routes.MARKET - Vector2(0, 84), 280, 1.1)
	if id == "wetland":
		_light(game.Routes.SLUICE - Vector2(0, 106), 240, -1.0 if Maps.Art.opened.wetland else 1.1)
	if id == "grove" and game.story.state.stage == 3:
		_light(Maps.site_position(id, 0) - Vector2(0, 28), 300, 1.18)
	if id == "post":
		var stage := Mailbox.stage(game.states.post.visited)
		var slot := Maps.site_position(id, 0) - Vector2(0, 80)
		if stage == Mailbox.Stage.IDLE:
			_light(slot, 150, 0.62)
		elif stage == Mailbox.Stage.BURNING:
			_light(slot, 370, 1.55)
	var data: Dictionary = Maps.MAPS[id]
	for gate: Array in data.exits:
		var opening: float = game.gate_vfx.openings.get(gate[0], 0.0)
		if opening > 0.0:
			_light(gate[1] * data.size - Vector2(0, 85 * opening), 345, -1.25 * opening)
	var hit = game.enemy_feedback
	var flame: float = game.equipment.effects.flame_left
	if flame > 0.0 and lights.size() < 32:
		_light(game.player_foot - Vector2(0, 58), 220, smoothstep(0.0, 0.44, flame))
	if hit.kick_left > 0.0 and lights.size() < 32:
		var power: float = hit.kick_left / hit.KICK_DURATION
		_light(hit.contact, 185, -power if hit.cool_light else power)
	for effect: Dictionary in game.effects:
		if lights.size() == 32: break
		var age: float = game.PixelVFX.LIFETIME - effect.life
		if age < 0.0 or age >= 0.32: continue
		var power := pow(1.0 - age / 0.32, 2)
		var point: Vector2 = effect.position - Vector2(0, 35)
		match effect.kind:
			"j": _light(point + effect.facing * 75, 205, -power if effect.combo == 1 else power)
			"l", "u", "o": _light(point, 310, power if effect.fx == "attack-quake-crag" else -power)
	for shot: Dictionary in game.projectiles:
		if lights.size() == 32: break
		_light(shot.position, 138, 0.7 if shot.fx == "attack-arrow" else -0.65)

func _update_shader(id: String, view: Rect2) -> void:
	var time: float = weather.elapsed
	var hour: float = weather.hour()
	var index := TIMES.bsearch(hour, false)
	var tint := Color(DAY[index-1]).lerp(Color(DAY[index]), smoothstep(TIMES[index-1], TIMES[index], hour))
	var daylight := smoothstep(4.8, 7.6, hour) * (1.0 - smoothstep(17.0, 19.7, hour))
	var climate := Ecology.weather_at(id, time)
	var sky: Color = SKY[climate]
	var age := fmod(time, Ecology.PERIOD)
	var previous := Ecology.weather_at(id, time - Ecology.PERIOD)
	if age < 3.0 and time >= Ecology.PERIOD:
		sky = SKY[previous].lerp(sky, smoothstep(0.0, 3.0, age))
	# A climate lasts longer than both wetting and drying. Reconstruct from
	# exploration time, including after travel and loading a saved expedition.
	var was_wet := time >= Ecology.PERIOD and previous in ["rain", "storm"]
	var wetness := maxf(0.0, 1.0 - age / 40.0) if was_wet else 0.0
	if climate in ["rain", "storm"]:
		wetness = 1.0 if was_wet else minf(1.0, age / 6.0)
	var sun := Color(sky.r*1.44, sky.g*1.30, sky.b*1.10) * tint
	sky = Color(sun.r, sun.g, sun.b, sky.a)
	lighting.set_shader_parameter("sky", sky)
	lighting.set_shader_parameter("daylight", daylight)
	lighting.set_shader_parameter("clock", time)
	lighting.set_shader_parameter("hero", game.player_foot)
	lighting.set_shader_parameter("view", Vector4(view.position.x, view.position.y, view.size.x, view.size.y))
	if id != lit_region:
		lit_region = id
		var lamps := PackedVector2Array(LANTERNS.get(id, []))
		game.ground.material.set_shader_parameter("lantern_count", lamps.size())
		if not lamps.is_empty(): game.ground.material.set_shader_parameter("lanterns", lamps)
		lighting.set_shader_parameter("extent", game.ground.size)
		lighting.set_shader_parameter("shore", game.ground.material.get_shader_parameter("shore"))
	lighting.set_shader_parameter("water", not game.smooth_graphics and id != "snowridge")
	lighting.set_shader_parameter("relief", not game.smooth_graphics)
	game.ground.material.set_shader_parameter("clock", time)
	game.ground.material.set_shader_parameter("season", Art.season(time))
	game.ground.material.set_shader_parameter("wetness", wetness)
	var rain := 1.0 if climate == "storm" else (0.55 if climate == "rain" else 0.0)
	game.ground.material.set_shader_parameter("rain", 0.0 if game.smooth_graphics else rain)
	lighting.set_shader_parameter("count", lights.size())
	lighting.set_shader_parameter("lights", lights)
