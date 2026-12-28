extends Node
## Round-local rolls and two timed status slots. No loot or equipment state is mutated.
const Catalog = preload("res://scripts/scenes/building_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const RIPPLE_PERIOD := 2.4
var game
var rng := RandomNumberGenerator.new()
var states: Dictionary = {}
var active: Dictionary = {}
var region := ""
var banner: Label
var ripple_time := 0.0

func _label_offset(id: String) -> Vector2:
	# Leave the open forge and the bell guardian's health bar clear.
	if id == "quarry": return Vector2(-188, -455)
	return Vector2(-Catalog.footprint(id).size.x * 0.45, -132)

func _description(effect: Dictionary) -> String:
	var action := "靠近自动生效" if effect.positive else "石碑按 E 缔约"
	return "【%s】%s · %s 60秒" % [effect.name, effect.description, action]

func _near_door(door: Vector2) -> bool:
	return game.player_foot.distance_to(door) < 140 and game.focus.get("kind") != "contract"

func play_visible() -> Dictionary:
	if game == null or game._paused() or game.finished: return {}
	var entrance := Catalog.entrance(game.region)
	var door: Vector2 = game.world_to_screen(entrance)
	var effect: Dictionary = Catalog.EFFECTS[states[game.region].effect]
	var result := {}
	if not effect.positive:
		var altar := Catalog.altar_position(game.region)
		var point: Vector2 = game.world_to_screen(altar)
		if game.ARENA.has_point(point) and game.fog.in_sight(altar):
			result["altar"] = {"x":point.x, "y":point.y}
			result["interaction_radius"] = Catalog.ALTAR_RADIUS * game.WORLD_ZOOM
			result["appearance"] = "契约石碑，按 E 缔约"
	if not game.ARENA.has_point(door) or not game.fog.in_sight(entrance): return result
	result["entrance"] = {"x":door.x, "y":door.y}
	if effect.positive:
		result["activation_radius"] = Catalog.RADIUS * game.WORLD_ZOOM
		result["appearance"] = "建筑入口，靠近自动生效"
	if not _near_door(entrance): return result
	var label_origin: Vector2 = door + _label_offset(game.region) * game.WORLD_ZOOM
	var text := _description(effect)
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17)
	var bounds := Rect2(label_origin-Vector2(0,font.get_ascent(17))*game.WORLD_ZOOM,text_size*game.WORLD_ZOOM)
	var start := entrance + _label_offset(game.region)
	if game.ARENA.encloses(bounds) and game.fog.in_sight(start) and game.fog.in_sight(start + Vector2(text_size.x, 0)):
		result["visible_label"] = text
	return result

func _ready() -> void:
	game = get_parent()
	rng.randomize()
	for id: String in Maps.IDS:
		var choices: Array = Catalog.REGIONS[id].pool
		states[id] = {"effect": choices[rng.randi_range(0, choices.size() - 1)], "inside": false, "visits": 0}
	region = game.region
	game.world_canvas.draw.connect(draw_world)
	game.minimap.draw.connect(draw_minimap)
	game.tools.atlas.set_meta("building_provider", summary)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 142)
	panel.z_index = 5
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := UI.hud_panel(Color(0.04, 0.10, 0.12, 0.84))
	panel.add_theme_stylebox_override("panel", skin)
	banner = UI.label("", 13, Color("#d5e9d5"))
	banner.custom_minimum_size.x = 296
	banner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	panel.add_child(banner)
	game.world_view.add_child(panel)
	refresh()

func _process(delta: float) -> void:
	if game.is_processing():
		tick(delta)
	refresh()

func tick(delta: float) -> void:
	if delta <= 0 or game.finished or game._paused():
		return
	ripple_time = fmod(ripple_time + delta, RIPPLE_PERIOD)
	if game.region != region:
		states[region].inside = false
		region = game.region
		states[region].inside = false
	var state: Dictionary = states[region]
	var inside: bool = not game.boss_room.active and game.player_foot.distance_to(Catalog.entrance(region)) <= Catalog.RADIUS
	if inside and not state.inside and Catalog.EFFECTS[state.effect].positive:
		activate(region)
	state.inside = inside
	for slot: String in active.keys():
		var status: Dictionary = active[slot]
		var time := minf(delta, float(status.left))
		var config: Dictionary = Catalog.EFFECTS[status.effect]
		if config.has("healing"):
			status.healing += float(config.healing) * time
			var restored := floori(float(status.healing) + 0.000001)
			# The epsilon can round a nearly whole point up. Never carry a negative fraction.
			status.healing = maxf(0.0, status.healing - restored)
			game.health = mini(100, game.health + restored)
		status.left = maxf(0, float(status.left) - delta)
		if float(status.left) <= 0:
			active.erase(slot)
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func target() -> Dictionary:
	var effect: Dictionary = Catalog.EFFECTS[states[game.region].effect]
	if effect.positive: return {}
	var distance: float = game.player_foot.distance_to(Catalog.altar_position(game.region))
	if distance > Catalog.ALTAR_RADIUS or not game.interiors.target().is_empty(): return {}
	return {"kind": "contract", "distance": distance, "name": "缔结" + str(effect.name)}

func interact() -> void:
	activate(game.region)
	game.sound_requested.emit("discovery")
	game.persistence.request_save()

func activate(id: String) -> void:
	var effect: String = states[id].effect
	var slot := "buff" if Catalog.EFFECTS[effect].positive else "debuff"
	active[slot] = {"effect": effect, "source": id, "left": Catalog.DURATION, "healing": 0.0}
	states[id].visits += 1
	refresh()

func multiplier(stat: String) -> float:
	var value := 1.0
	for status: Dictionary in active.values():
		value *= float(Catalog.EFFECTS[status.effect].get(stat, 1.0))
	return value

func camera_height() -> float:
	var distance: float = game.player_foot.distance_to(Catalog.entrance(game.region))
	# Keep the stone and its prompt below the doorway in view.
	var near_height := 0.90 if Catalog.EFFECTS[states[game.region].effect].positive else 0.75
	return lerpf(near_height, 0.65, smoothstep(220.0, 480.0, distance))

func summary(id: String) -> String:
	if not states.has(id):
		return ""
	var data: Dictionary = Catalog.REGIONS[id]
	var effect: String = states[id].effect
	var config: Dictionary = Catalog.EFFECTS[effect]
	var door := Catalog.entrance(id)
	var location := "入口 %d,%d" % [int(door.x), int(door.y)]
	if not config.positive:
		var altar := Catalog.altar_position(id)
		location += " · 石碑 %d,%d" % [int(altar.x), int(altar.y)]
	return "%s · %s\n%s · 增益与契约各保留一种 · 本轮触发%d次" % [data.name, _description(config), location, states[id].visits]

func status_text() -> String:
	var lines: Array[String] = []
	for slot: String in ["buff", "debuff"]:
		if active.has(slot):
			var status: Dictionary = active[slot]
			var data: Dictionary = Catalog.EFFECTS[status.effect]
			lines.append("%s · %s · %d秒" % [data.name, data.description, ceili(status.left)])
	return "\n".join(lines) if not lines.is_empty() else "绿光入口自动增益，紫光石碑按 E 缔约。持续 60 秒。"

func refresh() -> void:
	if banner != null:
		banner.get_parent().visible = not active.is_empty()
		if not active.is_empty():
			banner.get_parent().position.y = game.supplies.status.get_rect().end.y + 4
			banner.text = status_text()

func draw_minimap() -> void:
	var positive: bool = Catalog.EFFECTS[states[game.region].effect].positive
	var point := Catalog.entrance(game.region) if positive else Catalog.altar_position(game.region)
	game.minimap.mark(point, game.minimap.Icon.HOUSE if positive else game.minimap.Icon.CURSED)

func draw_world() -> void:
	if game.boss_room.active: return
	var id: String = game.region
	var door := Catalog.entrance(id)
	var view: Rect2 = game.visible_world()
	if not view.intersects(Rect2(door - Vector2(360, 510), Vector2(760, 680))):
		return
	var canvas: Control = game.world_canvas
	_draw_entrance(canvas, id, door, Color(Maps.MAPS[id].accent), Catalog.color(states[id].effect))

func _draw_altar(canvas: Control, foot: Vector2, tint: Color) -> void:
	var stone := Color("#706682")
	var edge := Color("#30283e")
	canvas.draw_rect(Rect2(foot + Vector2(-22, -10), Vector2(44, 12)), edge)
	canvas.draw_rect(Rect2(foot + Vector2(-19, -8), Vector2(38, 5)), stone)
	canvas.draw_rect(Rect2(foot + Vector2(-15, -52), Vector2(30, 42)), edge)
	canvas.draw_rect(Rect2(foot + Vector2(-12, -50), Vector2(24, 38)), stone)
	canvas.draw_rect(Rect2(foot + Vector2(-9, -47), Vector2(18, 32)), edge)
	canvas.draw_rect(Rect2(foot + Vector2(-9, -56), Vector2(18, 5)), tint)
	var center := foot - Vector2(0, 32)
	canvas.draw_polyline(PackedVector2Array([center + Vector2.UP * 10, center + Vector2.RIGHT * 6, center + Vector2.DOWN * 10, center + Vector2.LEFT * 6, center + Vector2.UP * 10]), tint, 2.5)
	game.draw_interaction(foot, "缔结" + str(Catalog.EFFECTS[states[game.region].effect].name), game.focus.get("kind") == "contract")

func _draw_entrance(canvas: Control, id: String, door: Vector2, trim: Color, tint: Color) -> void:
	var data: Dictionary = Catalog.REGIONS[id]
	var effect: Dictionary = Catalog.EFFECTS[states[id].effect]
	var source := door if effect.positive else Catalog.altar_position(id)
	if not effect.positive:
		_draw_altar(canvas, source, tint)
	game.draw_interaction(door, "进入" + str(data.name), game.focus.get("kind") == "interior")
	if game.player_foot.distance_to(source) < 220.0:
		for i in 3:
			var phase := fmod(ripple_time / RIPPLE_PERIOD + i / 3.0, 1.0)
			var point := source + Vector2((i - 1) * 18, -floorf(phase * 8) * 2.5)
			canvas.draw_rect(Rect2(point, Vector2(2.5, 2.5)), Color(tint, sin(phase * PI)))
	if not _near_door(door): return
	var alpha := 1.0 - smoothstep(110, 140, game.player_foot.distance_to(door))
	var description := _description(effect)
	var font := ThemeDB.fallback_font
	var label_width := maxf(font.get_string_size(data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x, font.get_string_size(description, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
	var origin := door + _label_offset(id)
	canvas.draw_style_box(UI.hud_panel(Color(0.04, 0.10, 0.12, 0.9 * alpha)), Rect2(origin - Vector2(10, 54), Vector2(label_width + 20, 66)))
	canvas.draw_string(font, origin - Vector2(0, 28), data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(trim, alpha))
	canvas.draw_string(font, origin, description, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(tint, alpha))
