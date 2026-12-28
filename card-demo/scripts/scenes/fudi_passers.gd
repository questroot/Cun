extends Node

const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const PEOPLE = preload("res://scripts/scenes/fudi_passers_text.gd").PEOPLE
const SHEET := preload("res://assets/fudi/passers.png")
const REGIONS := Maps.TOWNS + Maps.MIXED
const STRIDE := 24

var game
var rng := RandomNumberGenerator.new()
var walkers: Array[Dictionary] = []
var layout := HBoxContainer.new()
var portrait := AtlasTexture.new()
var heading := UI.label("", 24, Color("#ffdb93"))
var speech := UI.label("", 21)
var identity: Button
var directions: Button
var favor: Button
var speaker: Dictionary

func _ready() -> void:
	game = get_parent()
	rng.randomize()
	for i in 3:
		var sprite := Sprite2D.new()
		sprite.texture = SHEET
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.hframes = 4
		sprite.vframes = 4
		sprite.offset = Vector2(0, -28)
		sprite.scale = Vector2(2, 2)
		game.world_canvas.add_child(sprite)
		walkers.append({"sprite": sprite})
	game.world_canvas.draw.connect(_draw_names)
	_build_dialogue()
	refresh()

func refresh() -> void:
	for walker in walkers: walker.sprite.hide()
	var id: String = game.region
	if game.boss_room.active or id not in REGIONS: return
	var local := REGIONS.find(id) * 2
	var traveler := rng.randi_range(14, 15)
	var map: Dictionary = Maps.MAPS[id]
	var rest: Vector2 = map.spawn * map.size
	var site := Maps.site_position(id, 0)
	var anchors := [rest, site, rest.lerp(site, 0.5)]
	var reserved := [rest, game.player_foot, Buildings.entrance(id), Buildings.altar_position(id)]
	if id == "grove": reserved.append(game.arena.MONUMENT)
	if game.jeweler.visible: reserved.append(game.jeweler.FOOT)
	var gate: Dictionary = game.boss_room.entrance()
	if not gate.is_empty(): reserved.append(gate.position)
	for npc: String in game.npcs.actors:
		if game.npcs.region_of(npc) == id: reserved.append(game.npcs.position_of(npc))
	for entry: Array in map.sites + map.exits: reserved.append(entry[1] * map.size)
	for item: Dictionary in game.states[id].pickups + game.get_node("Chests").regions[id] + game.pots.targets:
		reserved.append(item.position)
	for i in walkers.size():
		var walker := walkers[i]
		var sprite: Sprite2D = walker.sprite
		sprite.frame = local + i if i < 2 else traveler
		walker.home = _street_point(id, anchors[i], reserved)
		walker.phase = rng.randf_range(0, TAU)
		sprite.position = walker.home
		sprite.show()
		reserved.append(walker.home)
	tick(0)

func _street_point(id: String, center: Vector2, reserved: Array) -> Vector2:
	for radius: int in [266, 380, 520, 680, 840]:
		var start := rng.randi_range(0, 31)
		for i in 32:
			var foot := (center + Vector2.from_angle((start + i) * TAU / 32) * radius).round()
			if not Maps.safe(id, foot, -80 - STRIDE) or not Maps.walkable(id, foot, 40 + STRIDE): continue
			if id in Maps.TOWNS and Maps.Art.BLOCKS[id].any(func(block: Array) -> bool: return block[1].grow(35 + STRIDE).has_point(foot)): continue
			if _reserved(id, foot) or _reserved(id, foot + Vector2.LEFT * STRIDE) or _reserved(id, foot + Vector2.RIGHT * STRIDE): continue
			if reserved.any(func(point: Vector2) -> bool: return point.distance_to(foot) < 200): continue
			return foot
	assert(false, "找不到街坊落脚点 " + id)
	return Vector2.INF

func _reserved(id: String, foot: Vector2) -> bool:
	return game.NPCs.reserved(id, foot) or game.FieldEvents.reserved(id, foot) or game.Routes.reserved(id, foot)

func _process(delta: float) -> void:
	if game.is_processing() and not game.finished and not game._paused(): tick(delta)

func tick(delta: float) -> void:
	for walker in walkers:
		var sprite: Sprite2D = walker.sprite
		if not sprite.visible: continue
		if game.player_foot.distance_to(sprite.position) < 140:
			sprite.flip_h = game.player_foot.x < sprite.position.x
			sprite.offset.y = -28
		else:
			walker.phase += delta * 0.85
			var stride := sin(walker.phase) * 1.55
			sprite.position.x = walker.home.x + roundf(clampf(stride, -1, 1) * STRIDE)
			sprite.flip_h = cos(walker.phase) < 0
			sprite.offset.y = -29 if absf(stride) < 1 and sin(stride * TAU * 2) > 0 else -28
		sprite.z_index = 3 if sprite.position.y >= game.player_foot.y else 1

func _draw_names() -> void:
	var canvas: Control = game.world_canvas
	for walker in walkers:
		var sprite: Sprite2D = walker.sprite
		if not sprite.visible: continue
		canvas.draw_ellipse(sprite.position, 32, 10, Color("#13192566"))
		game.draw_interaction(sprite.position, PEOPLE[sprite.frame].name, game.focus.get("passer") == sprite.frame)

func target() -> Dictionary:
	var nearest := 90.0
	var result := {}
	for walker in walkers:
		var sprite: Sprite2D = walker.sprite
		if not sprite.is_visible_in_tree(): continue
		var distance: float = game.player_foot.distance_to(sprite.position)
		if distance < nearest:
			nearest = distance
			result = {"kind": "passer", "passer": sprite.frame, "name": "与%s交谈" % PEOPLE[sprite.frame].name}
	return result

func describe(targets: Array) -> void:
	for walker in walkers:
		var sprite: Sprite2D = walker.sprite
		if not sprite.is_visible_in_tree(): continue
		var named: bool = game.player_foot.distance_to(sprite.position) < 140 and (game.focus.is_empty() or game.focus.get("passer") == sprite.frame)
		game._visible_target(targets, sprite.position, PEOPLE[sprite.frame].name if named else "路人", "passer", 48)

func _build_dialogue() -> void:
	layout.hide()
	layout.add_theme_constant_override("separation", 20)
	game.dialogue.add_child(layout)
	var art := TextureRect.new()
	portrait.atlas = SHEET
	art.texture = portrait
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(192, 192)
	layout.add_child(art)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	layout.add_child(column)
	column.add_child(heading)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(speech)
	var topics := HBoxContainer.new()
	topics.add_theme_constant_override("separation", 8)
	column.add_child(topics)
	topics.add_child(UI.button("问近况", _news))
	identity = UI.button("你是谁", func() -> void: speech.text = speaker.who)
	topics.add_child(identity)
	favor = UI.button("委托后话", func() -> void: speech.text = speaker.favor)
	topics.add_child(favor)
	directions = UI.button("问路", _directions)
	topics.add_child(directions)
	topics.add_spacer(false)
	topics.add_child(UI.button("告辞  E / Esc", game.dialogue.hide))
	game.dialogue.hidden.connect(_close)

func talk(frame: int) -> void:
	speaker = PEOPLE[frame]
	portrait.region = Rect2(frame % 4 * 64, floori(frame / 4.0) * 64, 64, 64)
	heading.text = "%s  ·  %s" % [speaker.name, "行旅" if frame >= 14 else game.Catalog.REGIONS[game.region].name]
	directions.visible = game.main_quest.active
	favor.visible = game.npcs.tasks[speaker.task] == "complete"
	_news()
	game.dialogue.get_child(0).hide()
	layout.show()
	game.dialogue.show()
	game.model.update_movement(Vector2.ZERO, 0)

func _news() -> void:
	var step: int = game.main_quest.step
	if step == game.main_quest.COMPLETE:
		speech.text = speaker.ending
	else:
		speech.text = speaker.after if step >= speaker.step else speaker.before

func _directions() -> void:
	var goal: Dictionary = game.main_quest.target()
	speech.text = "你要找的地方在%s。\n%s" % [game.Catalog.REGIONS[goal.region].name, goal.label]

func _close() -> void:
	if not layout.visible: return
	layout.hide()
	game.dialogue.get_child(0).show()
