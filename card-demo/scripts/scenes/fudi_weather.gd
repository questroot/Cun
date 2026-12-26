extends Node
## Scene-owned ecology. Existing wild pickups remain; six renewable plots grow per map.
const Ecology = preload("res://scripts/scenes/weather_ecology.gd")
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const PixelVFX = preload("res://scripts/scenes/pixel_vfx.gd")
const MaterialArt = preload("res://scripts/scenes/fudi_material_art.gd")
const CLOUDS := preload("res://assets/fudi/terrain/rain-clouds.png")
const BOOTS := preload("res://assets/fudi/terrain/snowprints.png")
const STRIDE := 47.5
const TRACK_LIFE := 6.0
const LABEL_RANGE := 145.0
const LABEL_Y := 32.0
var tracks: Array[Dictionary] = []
var stride := 0.0
var boot := 0
var game: Control
var elapsed := 0.0
var climates: Dictionary = {}
var plots: Dictionary = {}
var overlay: Control
var clouds := TextureRect.new()
var garden: Control
var weather_label: Label
var initialized := false

func _plot_label(plot: Dictionary) -> String:
	var state := "成熟 · 靠近采集"
	if not plot.ripe:
		var percent := int(100.0 * plot.growth / Ecology.PLANTS[plot.item].time)
		state = ("生长 %d%%" if Ecology.compatible(plot.item, climates[game.region]) else "待候 %d%%") % percent
	return "%s · %s" % [Catalog.ITEMS[plot.item].name, state]

func play_visible() -> Array:
	var result: Array = []
	if not initialized or not garden.is_visible_in_tree() or game._paused() or game.finished: return result
	for plot: Dictionary in plots[game.region]:
		var point: Vector2 = game.world_to_screen(plot.position)
		if not game.ARENA.has_point(point) or not game.fog.in_sight(plot.position): continue
		var entry := {"x":point.x,"y":point.y,"appearance":"药圃植株"}
		# Match the draw-time proximity rule and require the complete label to fit.
		if game.player_foot.distance_to(plot.position) < LABEL_RANGE:
			var label := _plot_label(plot)
			var font := ThemeDB.fallback_font
			var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			var offset := Vector2(-size.x * 0.5, LABEL_Y - font.get_ascent(16))
			var label_bounds := Rect2(point + offset * game.WORLD_ZOOM, size * game.WORLD_ZOOM)
			if game.ARENA.encloses(label_bounds): entry["visible_label"] = label
		result.append(entry)
	return result

func _ready() -> void:
	process_priority = 10 # Run after collection/combat, so harvest and kill events are visible.
	call_deferred("initialize")

func initialize() -> void:
	game = get_parent()
	for id: String in Maps.IDS:
		climates[id] = Ecology.weather_at(id, 0)
		plots[id] = []
		var rng := RandomNumberGenerator.new()
		rng.seed = 93001 + Maps.IDS.find(id) * 97
		for item: String in Ecology.CLIMATES[id].plants:
			for n in range(2):
				var occupied: Array = game.states[id].pickups.duplicate()
				occupied.append_array(plots[id])
				plots[id].append({"item": item, "position": game._free_point(id, rng, occupied), "growth": 0.0, "ripe": false, "pickup": {}, "harvests": 0})
		adapt_enemies(id)
		game.states[id]["weather"] = climates[id]
		game.states[id]["weather_plots"] = plots[id]
	garden = Control.new()
	garden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	garden.draw.connect(_draw_garden)
	game.ground.add_child(garden)
	garden.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.minimap.draw.connect(_draw_garden_map)
	# Behind actors and field labels, above the lit terrain.
	clouds.texture = CLOUDS
	clouds.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clouds.size = Vector2(game.ARENA.size.x, CLOUDS.get_height()) * 0.5
	clouds.scale = Vector2.ONE * 2.0 / game.WORLD_ZOOM
	clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clouds.show_behind_parent = true
	clouds.material = ShaderMaterial.new()
	clouds.material.shader = preload("res://scripts/scenes/fudi_rain_clouds.gdshader")
	game.world_canvas.add_child(clouds)
	overlay = Control.new()
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay.size = game.ARENA.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_weather)
	game.world_view.add_child(overlay)
	var panel := PanelContainer.new()
	panel.z_index = 5
	panel.position = Vector2(12, 12)
	panel.add_theme_stylebox_override("panel", UI.hud_panel(Color(0.04, 0.09, 0.12, 0.82)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(panel)
	weather_label = UI.label("", 14)
	panel.add_child(weather_label)
	game.tools.atlas.set_meta("weather_provider", summary)
	initialized = true
	_refresh()

func summary(id: String) -> String:
	if not Ecology.CLIMATES.has(id):
		return ""
	var ripe := 0
	var growing := 0
	for plot: Dictionary in plots[id]:
		if plot.ripe:
			ripe += 1
		elif Ecology.compatible(plot.item, climates[id]):
			growing += 1
	var monster: Dictionary = Ecology.WEATHER[climates[id]]
	return "%s\n再生药圃：成熟 %d · 生长 %d · 等待天气 %d\n%s：生命%d · 伤害%d · 移速%.0f\n掉落%s；转天气保留受伤比例，不复活守卫。" % [Ecology.describe(id, elapsed), ripe, growing, plots[id].size() - ripe - growing, monster.monster, monster.hp, monster.damage, monster.speed, Catalog.ITEMS[monster.drop].name]

func _process(delta: float) -> void:
	if not initialized:
		return
	# Honors the parent scene being intentionally suspended by a test or future menu.
	if game.is_processing() and not game.finished and not game._paused():
		tick(delta)
	_refresh()

func tick(delta: float) -> void:
	if not initialized or game.finished or game._paused() or delta <= 0:
		return
	# Split at weather boundaries: a long frame must not give plants the wrong climate.
	var remaining := delta
	while remaining > 0.00001:
		var step := minf(remaining, Ecology.PERIOD - fmod(elapsed, Ecology.PERIOD))
		for id: String in Maps.IDS:
			_grow(id, step)
		elapsed += step
		remaining -= step
		for id: String in Maps.IDS:
			var next := Ecology.weather_at(id, elapsed)
			if next != climates[id]:
				climates[id] = next
				game.states[id].weather = next
				adapt_enemies(id)
	while not tracks.is_empty() and elapsed - tracks.front().time >= TRACK_LIFE:
		tracks.pop_front()

func _grow(id: String, delta: float) -> void:
	if MaterialArt.season(elapsed) == 0: delta *= 1.3
	for plot: Dictionary in plots[id]:
		if plot.ripe:
			if game.states[id].pickups.has(plot.pickup):
				continue
			plot.ripe = false
			plot.growth = 0.0
			plot.harvests += 1
		if not Ecology.compatible(plot.item, climates[id]):
			continue
		plot.growth = minf(float(Ecology.PLANTS[plot.item].time), float(plot.growth) + delta)
		if float(plot.growth) >= float(Ecology.PLANTS[plot.item].time):
			plot.ripe = true
			plot.pickup = {"item": plot.item, "position": plot.position, "weather_growth": true}
			game.states[id].pickups.append(plot.pickup)

func adapt_enemies(id: String) -> void:
	var weather: Dictionary = Ecology.WEATHER[climates[id]]
	for enemy: Dictionary in game.states[id].enemies:
		var ratio := clampf(float(enemy.hp) / float(enemy.get("max_hp", 60)), 0, 1)
		enemy["max_hp"] = int(weather.hp)
		enemy.hp = ceili(ratio * float(weather.hp)) if ratio > 0 else 0
		enemy["weather"] = climates[id]
		enemy["name"] = game.Guards.NAMES[enemy.behavior] if enemy.behavior in game.Guards.BEASTS else weather.monster
		enemy["speed"] = weather.speed
		enemy["damage"] = weather.damage
		enemy["tint"] = Color(weather.color)
		enemy["drop"] = weather.drop

func current_weather(region: String) -> String:
	return climates[region]

func is_wet_combat(region: String, point: Vector2) -> bool:
	if current_weather(region) in ["rain", "storm"]: return true
	if region != "wetland" or game.routes.state.wetland < 2: return false
	# The green navigation channel marks the riverbed exposed by the sluice.
	Maps.Art.path_texture(region)
	return Maps.Art.clearance[region].get_pixel(int(point.x / 5), int(point.y / 5)).g8 >= 32

func hour() -> float:
	return fposmod(7.0 + elapsed * 0.08, 24.0)

func _snowing(time: float) -> bool:
	var sky := Ecology.weather_at(game.region, time)
	return sky == "snow" or (MaterialArt.season(time) == 3 and sky in ["wind", "clear"])

# Seasons change on weather boundaries. Rebuild the snow depth on travel and load.
func snow_cover() -> float:
	var age := fmod(elapsed, Ecology.PERIOD)
	var settled := elapsed >= Ecology.PERIOD and _snowing(elapsed - Ecology.PERIOD)
	if _snowing(elapsed):
		return 1.0 if settled else minf(age / 12.0, 1.0)
	if not settled: return 0.0
	var thaw := 9.0 if climates[game.region] in ["rain", "storm", "heat"] else 36.0
	return maxf(0.0, 1.0 - age / thaw)

func reset_tracks() -> void:
	tracks.clear()
	stride = 0.0
	boot = 0

func _snow_at(point: Vector2, cover: float) -> float:
	if game.region == "snowridge":
		var kind: int = game.Landscape.snow_cells.get_pixelv(Vector2i(point / 20)).r8
		if kind == 2: return 0.0 # Exposed ice.
		if kind == 0: return 1.0
	else:
		var tile: Color = Maps.Art.clearance[game.region].get_pixelv(Vector2i(point / 5))
		if maxf(tile.r8, tile.b8) <= 32: return 0.0
		if tile.g8 > 32 and Maps.Art.opened.get(game.region, false): return 0.0
	return cover

func walk(from: Vector2, to: Vector2) -> void:
	var direction := from.direction_to(to)
	var spacing := STRIDE * 2 if game.smooth_graphics else STRIDE
	stride += from.distance_to(to)
	while stride >= spacing:
		stride -= spacing
		var sole := to - direction * stride + direction.orthogonal() * (10 if boot else -10)
		sole = sole.snapped(Vector2.ONE * 2.5)
		if _snow_at(sole, snow_cover()) > 0.35:
			var sector := posmod(roundi(direction.angle() / (PI / 4)), 8)
			tracks.append({"point": sole, "frame": Vector2(sector, boot), "time": elapsed})
		boot = 1 - boot

func draw_tracks(canvas: Node2D, view: Rect2, cover: float) -> void:
	for mark: Dictionary in tracks:
		if not view.grow(20).has_point(mark.point): continue
		var fade := 1.0 - smoothstep(2.0, TRACK_LIFE, elapsed - mark.time)
		var tint := Color(1, 1, 1, fade * smoothstep(0.12, 0.72, _snow_at(mark.point, cover)))
		canvas.draw_texture_rect_region(BOOTS, Rect2(mark.point - Vector2(20,20), Vector2(40,40)),
			Rect2(mark.frame * 16, Vector2(16,16)), tint)

func _refresh() -> void:
	var climate: Dictionary = Ecology.WEATHER[climates[game.region]]
	var minutes := int(hour() * 60)
	var season := MaterialArt.season(elapsed)
	weather_label.text = "%s · %02d:%02d   %s · %s属性" % [["春", "夏", "秋", "冬"][season], minutes / 60, minutes % 60, climate.name, climate.attribute]
	weather_label.text += "  ·  " + ["药圃生长 +30%", "炎阳怪物多掉矿材", "开箱破罐有赠礼", "霜雪 L / O 减速"][season]
	overlay.queue_redraw()
	garden.queue_redraw()

func visual_wind() -> float:
	return 0.0 if game.smooth_graphics else MaterialArt.wind_strength(climates[game.region])

func _draw_garden() -> void:
	if not initialized:
		return
	var font := ThemeDB.fallback_font
	var view: Rect2 = game.visible_world().grow(LABEL_RANGE)
	var wind := visual_wind()
	for plot: Dictionary in plots[game.region]:
		var point: Vector2 = plot.position
		if not view.has_point(point): continue
		var stage := 2 if plot.ripe else int(plot.growth >= Ecology.PLANTS[plot.item].time * 0.5)
		MaterialArt.draw_plant(garden, plot.item, point, stage, elapsed, wind)
		if game.player_foot.distance_to(point) < LABEL_RANGE:
			var label := _plot_label(plot)
			var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var baseline := point + Vector2(-width * 0.5, LABEL_Y)
			garden.draw_string_outline(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 3, Color("#122a2a"))
			garden.draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#d3f4cf"))

func _draw_garden_map() -> void:
	if not initialized:
		return
	for plot: Dictionary in plots[game.region]:
		if plot.ripe:
			game.minimap.mark(plot.position, game.minimap.Icon.HERB)
		else:
			game.minimap.draw_circle(game.minimap.project(plot.position), 2, Color("#669b6e"))

func _draw_weather() -> void:
	if not initialized:
		return
	var weather: String = climates[game.region]
	clouds.visible = weather in ["rain", "storm"]
	if clouds.visible:
		var storm := weather == "storm"
		# Follow the local strike in PixelVFX.draw_weather.
		var flash := 1.0 - smoothstep(0.08, 0.35, fmod(elapsed, 8.0)) if storm else 0.0
		clouds.position = game.visible_world().position - Vector2(0, 0 if storm else 16.0 / game.WORLD_ZOOM)
		clouds.material.set_shader_parameter("clock", elapsed)
		clouds.material.set_shader_parameter("storm", storm)
		clouds.material.set_shader_parameter("flash", flash)
	var boost: float = game.get_node("Chests").weather_boost()
	if _snowing(elapsed):
		weather = "snow"
	PixelVFX.draw_weather(overlay, weather, overlay.size, elapsed, boost, game.smooth_graphics)
