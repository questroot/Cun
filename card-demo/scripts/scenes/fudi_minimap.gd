extends Control

const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")
const FRAME = preload("res://assets/fudi/terrain/chart.png")
const MARKERS = preload("res://assets/fudi/terrain/markers.png")
const CHART := Rect2(10, 30, 234, 156)
enum Icon { GATE, SCROLL, DONE, HOUSE, CURSED, CHEST, MUTATED, BOSS, NPC, TRAVELER, HERB, STOVE }

var game
var terrain := TextureRect.new()
var map_scale: Vector2
var markers := PackedVector2Array()
var survey := Node2D.new()
var player := Node2D.new()

func _ready() -> void:
	game = get_parent()
	z_index = 4 # Above plants, NPCs and trap effects in the arena.
	size = FRAME.get_size()
	position = Vector2(game.ARENA.end.x - size.x - 12, game.ARENA.position.y + 12)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	terrain.position = CHART.position
	terrain.size = CHART.size
	terrain.mouse_filter = MOUSE_FILTER_IGNORE
	terrain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	terrain.texture_filter = TEXTURE_FILTER_LINEAR
	terrain.show_behind_parent = true
	terrain.material = game.ground.material
	add_child(terrain)
	var veil := ColorRect.new()
	veil.position = CHART.position
	veil.size = CHART.size
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.material = game.fog.material
	add_child(veil)
	survey.draw.connect(_draw_survey)
	add_child(survey)
	player.draw.connect(_draw_player)
	add_child(player)
	draw.connect(_draw_chart)

func set_region() -> void:
	terrain.texture = game.ground.texture
	map_scale = CHART.size / game.ground.size
	queue_redraw()

func project(point: Vector2) -> Vector2:
	return CHART.position + point * map_scale

func mark(point: Vector2, icon: Icon) -> void:
	var anchor := project(point).round()
	var center := anchor
	# Offset crowded symbols by one icon, without drawing lines across the map.
	for offset: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT]:
		var candidate := anchor + offset * 13
		if not CHART.grow(-6).has_point(candidate):
			continue
		var free := true
		for other in markers:
			if other.distance_squared_to(candidate) < 121:
				free = false
				break
		if free:
			center = candidate
			break
	markers.append(center)
	var target := Rect2(center - Vector2(7, 7), Vector2(15, 15))
	draw_texture_rect_region(MARKERS, target, Rect2(15 * icon, 0, 15, 15))

func _draw_chart() -> void:
	survey.queue_redraw()
	var id: String = game.region
	var data: Dictionary = Maps.MAPS[id]
	var state: Dictionary = game.states[id]
	player.position = project(game.player_foot)
	player.rotation = game.facing.angle()
	markers.clear()
	if id == "snowridge":
		draw_set_transform(CHART.position, 0, map_scale)
		Landscape.paint(self, id, Maps.bounds(id), game.get_node("Weather").elapsed)
		draw_set_transform(Vector2.ZERO)
	draw_texture(FRAME, Vector2.ZERO)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(35, 22), Catalog.REGIONS[id].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff0c3"))
	draw_string(font, Vector2(169, 21), "见闻", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#c0d9cb"))
	for i in 3:
		var p := Vector2(205 + i * 14, 16)
		var diamond := PackedVector2Array([p + Vector2.UP * 5, p + Vector2.RIGHT * 5, p + Vector2.DOWN * 5, p + Vector2.LEFT * 5, p + Vector2.UP * 5])
		draw_colored_polygon(diamond, Color("#f6bb52") if state.visited[i] else Color("#0c262c"))
		draw_polyline(diamond, Color("#ffe19b") if state.visited[i] else Color("#89afa0"), 1.2, true)
	for pickup: Dictionary in state.pickups:
		if game.Loot.ITEMS.has(pickup.item):
			draw_circle(project(pickup.position), 1.6, Color("#ffdd99"))
	_draw_view()
	for i in data.sites.size():
		var icon := Icon.DONE if state.visited[i] else Icon.SCROLL
		if id == "grove" and i == 0 and not state.visited[i]:
			icon = Icon.STOVE
		mark(Maps.site_position(id, i), icon)
	for exit: Array in data.exits:
		mark(exit[1] * data.size, Icon.GATE)
	for point: Vector2 in game.routes.markers(id):
		var p := project(point).round()
		var diamond := PackedVector2Array([p + Vector2.UP * 6, p + Vector2.RIGHT * 5, p + Vector2.DOWN * 6, p + Vector2.LEFT * 5, p + Vector2.UP * 6])
		draw_colored_polygon(diamond, Color("#50ffcf"))
		draw_polyline(diamond, Color("#092f35"), 2)
		draw_circle(p, 1.6, Color("#092f35"))
		markers.append(p)
	if game.world_events.elite_here() and game.companion.active != "cen-chi":
		_bounty(self)

func _bounty(layer: CanvasItem) -> void:
	var center := project(game.world_events.elite.position)
	layer.draw_circle(center, 8, Color("#411632"))
	layer.draw_arc(center, 7, 0, TAU, 24, Color("#ff95da"), 2)
	layer.draw_circle(center, 3, Color("#ffdef7"))

func _draw_survey() -> void:
	if game.companion.active != "cen-chi": return
	# The companion's survey sits above the minimap veil, without revealing the terrain.
	for chest: Dictionary in game.get_node("Chests").regions[game.region]:
		if chest.state == "opened": continue
		var icon := Icon.MUTATED if chest.mutated else Icon.CHEST
		var target := Rect2(project(chest.position).round() - Vector2(7, 7), Vector2(15, 15))
		survey.draw_texture_rect_region(MARKERS, target, Rect2(15 * icon, 0, 15, 15))
	if game.world_events.elite_here(): _bounty(survey)

func _draw_view() -> void:
	var view := Rect2(project(game.visible_world().position), game.VIEW_SIZE * map_scale)
	draw_rect(view, Color("#64eeed22"))
	draw_rect(view, Color("#b0ffee92"), false, 1)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := view.get_center() + view.size * Vector2(x, y) * 0.5
			var bracket := PackedVector2Array([corner - Vector2(x * 7, 0), corner, corner - Vector2(0, y * 7)])
			draw_polyline(bracket, Color("#0b2d36"), 4)
			draw_polyline(bracket, Color("#c5fffa"), 2)

func _draw_player() -> void:
	player.draw_circle(Vector2.ZERO, 9, Color("#122331ec"))
	player.draw_arc(Vector2.ZERO, 8.5, 0, TAU, 28, Color("#76ffff"), 1.5, true)
	var arrow := PackedVector2Array([Vector2(8, 0), Vector2(-5, -5), Vector2(-3, 0), Vector2(-5, 5)])
	player.draw_colored_polygon(arrow, Color.WHITE)
	player.draw_colored_polygon(PackedVector2Array([arrow[0], arrow[2], arrow[3]]), Color("#4fe9fe"))
