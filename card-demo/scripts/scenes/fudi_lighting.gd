extends Node2D
## Draw the scenery and light it before interaction markers, combat and the HUD.
const Flowers := preload("res://scripts/scenes/fudi_flowers.gd")
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Mailbox = preload("res://scripts/scenes/fudi_mailbox.gd")
const Ecology = preload("res://scripts/scenes/weather_ecology.gd")
const Fire = preload("res://scripts/scenes/fudi_fire.gd")
const LANTERN = preload("res://assets/fudi/lantern.png")
const BRIDGE_RAIL = preload("res://assets/fudi/routes/rope-rail.png")
const Facade = preload("res://scripts/scenes/fudi_facade.gd")
var facade := Facade.new()
var street := Node2D.new()

# Stone lanterns are anchored at the base. Painted lights use the flame centre.
const LANTERNS := {
	"grove": [Vector2(181, 1124), Vector2(1085, 1028), Vector2(613, 1022)],
	"post": [Vector2(549, 1155), Vector2(1240, 1212)],
	"ruins": [Vector2(805, 1336)],
	"wetland": [Vector2(852, 1533)],
	"kilnwood": [Vector2(456, 1444), Vector2(1214, 1635)],
	"archive": [Vector2(454, 1510), Vector2(1040, 1698)],
	"snowridge": [Vector2(586, 1618), Vector2(1030, 1780)],
}
const WARM := {
	"grove": [
		Vector2(246, 523), Vector2(330, 349), Vector2(708, 216), Vector2(1031, 91),
		Vector2(2658, 291), Vector2(2674, 1983),
	],
	"post": [
		Vector2(430, 391), Vector2(799, 183), Vector2(3399, 203), Vector2(3595, 279),
		Vector2(604, 2052), Vector2(3585, 2049), Vector2(2974, 2440),
	],
	"quarry": [
		Vector2(345, 657), Vector2(3591, 510), Vector2(3920, 634), Vector2(3710, 1954),
		Vector2(3380, 2350),
	],
	"ruins": [
		Vector2(424, 689), Vector2(936, 326), Vector2(3826, 592), Vector2(423, 2055),
		Vector2(830, 2509), Vector2(3148, 2586),
	],
	"refuge": [
		Vector2(796, 349), Vector2(1216, 252), Vector2(3788, 359), Vector2(884, 2528),
		Vector2(3825, 2556),
	],
	"wetland": [
		Vector2(335, 418), Vector2(504, 270), Vector2(962, 272), Vector2(3908, 222),
		Vector2(4100, 302), Vector2(4378, 578), Vector2(431, 2464), Vector2(764, 2745),
		Vector2(458, 2873), Vector2(3833, 2713), Vector2(4195, 2605), Vector2(3970, 2532),
	],
	"causeway": [Vector2(192, 766), Vector2(4106, 457), Vector2(822, 2423), Vector2(4322, 2168)],
	"kilnwood": [
		Vector2(617, 457), Vector2(872, 322), Vector2(3824, 263), Vector2(4119, 474),
		Vector2(404, 2897), Vector2(498, 2666), Vector2(3790, 2778), Vector2(4193, 2894),
	],
	"archive": [
		Vector2(1110, 220), Vector2(153, 577), Vector2(4148, 230), Vector2(4728, 650),
		Vector2(300, 2560), Vector2(369, 2924), Vector2(3910, 2948), Vector2(4800, 2801),
	],
	"snowridge": [
		Vector2(465, 275), Vector2(744, 445), Vector2(4919, 221), Vector2(4404, 465),
		Vector2(367, 2527), Vector2(1098, 2843), Vector2(3995, 2762), Vector2(4327, 2992),
	],
}
const COOL := {
	"quarry": [Vector2(310, 2283)],
	"ruins": [
		Vector2(1075, 148), Vector2(4162, 457), Vector2(3607, 2715), Vector2(309, 1933),
		Vector2(3940, 2198), Vector2(4030, 1865), Vector2(227, 612), Vector2(3273, 118),
		Vector2(952, 2589),
	],
	"archive": [
		Vector2(4447, 2919), Vector2(244, 791), Vector2(755, 3059), Vector2(4108, 484),
		Vector2(4388, 709),
	],
	"snowridge": [Vector2(4543, 149), Vector2(5109, 2593), Vector2(510, 3100), Vector2(4622, 2960)],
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
	lighting.set_shader_parameter("drift", game.ground.material.get_shader_parameter("current"))
	lighting.set_shader_parameter("foliage", game.ground.material.get_shader_parameter("foliage"))
	lighting.set_shader_parameter("branches", Art.SEASONS)
	overlay.material = lighting
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.size = game.VIEW_SIZE
	add_child(facade)
	street.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(street)
	for row: Array in Maps.Art.BLOCKS.values():
		while street.get_child_count() < row.size():
			street.add_child(Facade.new())
	add_child(Flowers.new(game))
	add_child(overlay)

func _light(point: Vector2, radius: float, power: float) -> void:
	if game.smooth_graphics and lights.size() >= 8: return
	if overlay.get_rect().grow(radius).has_point(point):
		var t: float = weather.elapsed
		var flicker := 1.0 + 0.055 * sin(t * 3.6 + point.x) + 0.03 * sin(t * 6.8 + point.y)
		lights.append(Vector4(point.x, point.y, radius, power * flicker))

func _draw() -> void:
	overlay.visible = not game.boss_room.active
	street.visible = overlay.visible and game.region in Maps.TOWNS
	if game.boss_room.active:
		facade.hide()
		return
	var id: String = game.region
	var view: Rect2 = game.visible_world()
	overlay.position = view.position
	lights.clear()
	var wind: float = weather.visual_wind()
	var cover: float = weather.snow_cover()
	game.ground.material.set_shader_parameter("snow_cover", cover)
	weather.draw_tracks(self, view, cover)
	var sun: float = game.field_sun()
	Landscape.paint(self, id, view, weather.elapsed, wind, sun)
	var rect := Art.building_rect(id, Buildings.entrance(id))
	if view.intersects(rect.expand(rect.end + Vector2(235, 160))):
		facade.draw(self, game, id, rect, weather.hour(), cover)
	else:
		facade.hide()
	# Reserve the stove's lights before distant lamps take the eight smooth-mode slots.
	if id == "grove":
		var stove := Maps.site_position(id, 0)
		if game.story.state.stage == 3: _light(stove - Vector2(0, 28), 355, 1.48)
		if game.main_quest.step >= 15: _light(stove - Vector2(70, 48), 195, 0.86)
		if game.main_quest.step == game.main_quest.COMPLETE: _light(stove + Vector2(106, -48), 170, 0.92)
	for window: Vector2 in WINDOWS[id]:
		_light(rect.position + rect.size * window, 285, -0.88 if id == "ruins" else 1.04)
	if street.visible: _draw_street(id, view, cover)
	for foot: Vector2 in LANTERNS.get(id, []):
		var lamp := Rect2(Vector2(-32, -96), LANTERN.get_size() * 2)
		if sun > 0.0:
			Art.draw_shadow(self, LANTERN, lamp, Rect2(Vector2.ZERO, LANTERN.get_size()), Art.shadow_projection(foot, sun), 0.35 * sun)
		draw_set_transform(foot, 0, Vector2(1, 0.26))
		draw_circle(Vector2.ZERO, 34, Color(0.02, 0.02, 0.04, 0.54))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(LANTERN, Rect2(foot + lamp.position, lamp.size), false)
		_light(foot - Vector2(0, 58), 370, 1.02)
	for point: Vector2 in WARM.get(id, []):
		_light(point, 350, 1.05)
	for point: Vector2 in COOL.get(id, []):
		_light(point, 350, -0.78)
	if id == "snowridge":
		_light(Maps.site_position(id, 0) - Vector2(0, 35), 275, 0.94)
		for i in [1, 2]:
			_light(Maps.site_position(id, i) - Vector2(0, 108), 335, -0.90)
	_draw_field(id, view.grow(160), wind, sun)
	_event_lights(id)
	game.ground.material.set_shader_parameter("wind", wind)
	_update_shader(id, view, wind)

func _draw_street(id: String, view: Rect2, cover: float) -> void:
	var blocks: Array = Maps.Art.BLOCKS[id]
	var hour: float = weather.hour()
	for i in street.get_child_count():
		var house: Facade = street.get_child(i)
		if i >= blocks.size() or not view.grow(180).intersects(blocks[i][1]):
			house.hide()
			continue
		var kind: String = blocks[i][0]
		var rect: Rect2 = blocks[i][1]
		house.draw(self, game, kind, rect, hour, cover, true)
		_light(rect.position + rect.size * Vector2(0.50, 0.70), 185, -0.76 if kind == "ruins" else 0.82)

func _draw_field(id: String, view: Rect2, wind: float, sun: float) -> void:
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
		var flame := camp - Vector2(0, 12)
		if not game.smooth_graphics and view.has_point(camp):
			Fire.draw(self, flame, weather.elapsed, 0.55, Fire.SMALL, false)
			Fire.draw(self, flame, weather.elapsed, 0.55, Fire.SMALL, true)
		_light(flame - Vector2(0, 9), 240, 1.1)
	for gate: Array in data.exits:
		if game.gate_vfx.openings.get(gate[0], 0.0) > 0: continue
		draw_set_transform(gate[1] * data.size, 0, Vector2(-1 if gate[1].x < 0.5 else 1, 1))
		Art.draw_prop(self, Art.Prop.SIGN, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	for pickup: Dictionary in state.pickups:
		if pickup.get("weather_growth", false) or not view.has_point(pickup.position): continue
		if pickup.get("hp", 0) > 0:
			if pickup.item == "wood":
				game.harvest.draw_tree(self, id, pickup, weather.elapsed, wind, sun)
			else:
				game.Harvest.draw_mineral(self, pickup, weather.elapsed)
		elif Art.HERBS.has(pickup.item):
			Art.draw_plant(self, pickup.item, pickup.position, 2, weather.elapsed, wind, sun)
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

func _update_shader(id: String, view: Rect2, wind: float) -> void:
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
	# Diffuse cloud cover softens the shafts before the colour of dusk is applied.
	var direct := smoothstep(0.38, 0.60, sky.r) * (1.0 - smoothstep(0.045, 0.074, sky.a))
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
		var tile := Maps.Art.PAINTED_REGIONS.find(id)
		lighting.set_shader_parameter("tile", Vector2(tile % 3, floori(tile / 3.0)))
	lighting.set_shader_parameter("water", not game.smooth_graphics and id != "snowridge")
	lighting.set_shader_parameter("relief", not game.smooth_graphics)
	game.ground.material.set_shader_parameter("clock", time)
	var season := Art.season(time)
	game.ground.material.set_shader_parameter("season", season)
	var density := 1.0 if id in ["refuge", "kilnwood"] else (0.68 if id in ["grove", "post"] else 0.26)
	if season == 3: density *= 0.44
	lighting.set_shader_parameter("canopy", density * daylight * direct)
	lighting.set_shader_parameter("wind", wind)
	var kind := "pine" if id in ["refuge", "kilnwood", "quarry"] else ("reeds" if id in ["wetland", "causeway", "ruins"] else "camphor")
	lighting.set_shader_parameter("crown", Vector2(Art.scenery_columns.find(kind), season))
	game.ground.material.set_shader_parameter("wetness", wetness)
	var rain := 1.0 if climate == "storm" else (0.55 if climate == "rain" else 0.0)
	game.ground.material.set_shader_parameter("rain", 0.0 if game.smooth_graphics else rain)
	lighting.set_shader_parameter("count", lights.size())
	lighting.set_shader_parameter("lights", lights)
