extends Control
## Indoor puzzles keep the expedition at the door. Only completed actions are saved.
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const INITIAL := {"grove": 0, "post": 0, "quarry": 0, "archive": 0}
const STEPS := {
	"grove": ["greens", "stove", "green_guest", "berry", "stove", "red_guest"],
	"post": ["desk", "east", "west", "letters"],
	"quarry": ["steam", "right", "left", "right", "forge"],
	"archive": ["moon", "sun", "star"],
}
const HINTS := {
	"grove": ["青衣客要鲜菜汤，去左上角取青菜", "青菜已备，到中间的大锅煮汤", "鲜菜汤出锅，端给左桌青衣客",
		"红衣客要甜羹，去右上角取甘露莓", "甘露莓已备，到大锅熬甜羹", "甜羹出锅，端给右桌红衣客", "两桌都已上菜"],
	"post": ["去左下方的书桌读分拣簿", "分拣簿写着「先日出，后日落」", "日出印已盖，去找日落印", "书架已移开，去密室找未寄出的信", "已找回失落的家书"],
	"quarry": ["沿下方过道向左走，再往上靠近汽阀按 E", "乘右侧升降梯上楼，按右、左、右加压",
		"锻压完成一击，顺序为右、左、右", "锻压完成两击，顺序为右、左、右", "回到底层的熔炉取出玄铁", "玄铁已出炉，锻造完成"],
	"archive": ["与镜影同时踏上「月」印", "月落日升，与镜影踏上下一枚印", "日隐星现，和镜影一同归位", "日月星三印已合，镜阵解开"],
}
const REWARDS := {"grove": ["herb", 3], "post": ["paper_ash", 2], "quarry": ["ore", 4], "archive": ["crystal", 2]}
const ART := {
	"grove": preload("res://assets/fudi/interiors/grove.png"),
	"post": preload("res://assets/fudi/interiors/post.png"),
	"chamber": preload("res://assets/fudi/interiors/chamber.png"),
	"quarry": preload("res://assets/fudi/interiors/quarry.png"),
	"hoist": preload("res://assets/fudi/interiors/hoist.png"),
	"archive": preload("res://assets/fudi/interiors/archive.png"),
}
# Match the outdoor shader's warm (+) and cool (-) light convention.
const LIGHTS := {
	"grove": [Vector4(92, 56, 256, 1), Vector4(316, 56, 280, 1), Vector4(640, 182, 366, 1.2), Vector4(964, 56, 280, 1), Vector4(1188, 88, 256, 1)],
	"post": [Vector4(476, 64, 340, 1), Vector4(804, 64, 340, 1), Vector4(315, 365, 262, 0.6)],
	"chamber": [Vector4(340, 96, 305, -1), Vector4(640, 96, 305, -1), Vector4(920, 96, 305, -1), Vector4(714, 230, 318, 1)],
	"quarry": [Vector4(588, 159, 482, 1.6), Vector4(1040, 96, 282, 0.8)],
	"hoist": [Vector4(584, 200, 344, 1.1), Vector4(1040, 154, 260, 0.8)],
	"archive": [Vector4(640, 112, 456, -1), Vector4(640, 434, 284, -0.9), Vector4(76, 60, 255, -1), Vector4(1204, 60, 255, -1)],
}
# Interaction points and solid footprints use the native 320 × 144 art coordinates.
const POINTS := {
	"grove": {"greens": Vector2(57, 67), "berry": Vector2(263, 67), "stove": Vector2(160, 67),
		"green_guest": Vector2(74, 116), "red_guest": Vector2(246, 116)},
	"post": {"desk": Vector2(70, 116), "west": Vector2(67, 67), "east": Vector2(252, 67), "door": Vector2(160, 67)},
	"chamber": {"letters": Vector2(160, 95), "back": Vector2(160, 133)},
	"quarry": {"steam": Vector2(60, 85), "lift": Vector2(260, 79), "forge": Vector2(146, 67)},
	"hoist": {"left": Vector2(75, 96), "right": Vector2(184, 96), "lift": Vector2(260, 79)},
	"archive": {"moon": Vector2(48, 102), "sun": Vector2(109, 124), "star": Vector2(121, 77)},
}
const ACTION := {
	"greens": "取青菜", "berry": "取甘露莓", "stove": "开火烹煮", "green_guest": "上菜给青衣客", "red_guest": "上菜给红衣客",
	"desk": "读分拣簿", "east": "盖东印", "west": "盖西印", "door": "进入密室", "letters": "查看信封", "back": "返回邮驿",
	"steam": "扭转汽阀", "lift": "乘升降梯", "forge": "从炉中取铁", "left": "转动左轮", "right": "转动右轮",
	"moon": "合月印", "sun": "合日印", "star": "合星印",
}
const MACHINE_NAMES := {"steam": "汽阀", "lift": "升降梯", "forge": "熔炉", "left": "左轮", "right": "右轮"}
const SOLIDS := {
	"grove": [Rect2(44, 84, 60, 29), Rect2(216, 84, 60, 29), Rect2(12, 104, 27, 33), Rect2(280, 104, 27, 33)],
	"post": [Rect2(38, 93, 65, 20), Rect2(232, 86, 70, 33)],
	"chamber": [Rect2(20, 58, 67, 81), Rect2(234, 58, 67, 81), Rect2(124, 71, 72, 21)],
	"quarry": [Rect2(42, 58, 37, 25), Rect2(222, 58, 76, 18), Rect2(16, 111, 33, 26), Rect2(272, 111, 33, 26)],
	"hoist": [Rect2(57, 73, 37, 20), Rect2(166, 73, 37, 20), Rect2(222, 58, 76, 18), Rect2(16, 111, 33, 26), Rect2(272, 111, 33, 26)],
	"archive": [],
}
const ORIGIN := Vector2(0, 72)
const SCALE := 4
const VIEW := Rect2(ORIGIN, Vector2(1280, 576))
var state := INITIAL.duplicate()
var active := false
var game
var room := ""
var foot := Vector2.ZERO
var canvas := Control.new()
var machines := Node2D.new()
var lighting := ShaderMaterial.new()
var hero := Hero.new()
var reflection := Hero.new()
var fog := preload("res://scripts/scenes/fudi_fog.gd").new()
var heading := UI.label("", 23, Color("#ffda93"))
var goal := UI.label("", 20)
var count := UI.label("", 18, Color("#8ee4cb"))
var prompt := UI.label("", 20, Color("#ffda93"))
var controls := UI.label("WASD 移动      E 交互      Esc 离开", 18, Color("#a2c5c1"))
var message_left := 0.0
var elapsed := 0.0

func valid_state(value: Variant) -> bool:
	if not value is Dictionary or value.size() != INITIAL.size(): return false
	for id: String in INITIAL:
		if not value.get(id) is int or value[id] < 0 or value[id] > STEPS[id].size(): return false
	return true

func summary(id: String) -> String:
	return HINTS[id][state[id]]

func _ready() -> void:
	add_to_group("cun_play_visible")
	hide()
	set_process(false)
	canvas.size = Vector2(1280, 720)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_paint)
	add_child(canvas)
	var copy := BackBufferCopy.new()
	copy.rect = VIEW
	canvas.add_child(copy)
	var overlay := ColorRect.new()
	overlay.position = ORIGIN
	overlay.size = copy.rect.size
	lighting.shader = preload("res://scripts/scenes/fudi_lighting.gdshader")
	lighting.set_shader_parameter("view", Vector4(0, 0, 1280, 576))
	lighting.set_shader_parameter("sky", Color(0.57, 0.64, 0.82, 0.022))
	overlay.material = lighting
	canvas.add_child(overlay)
	canvas.add_child(hero)
	canvas.add_child(reflection)
	fog.position = ORIGIN
	canvas.add_child(fog)
	reflection.modulate = Color(0.60, 0.92, 1.0, 0.64)
	reflection.flip_h = true
	machines.draw.connect(_draw_machines)
	canvas.add_child(machines)
	for label: Label in [heading, goal, count, prompt, controls]:
		canvas.add_child(label)
	heading.position = Vector2(32, 19)
	goal.position = Vector2(430, 21)
	count.position = Vector2(1110, 22)
	prompt.position = Vector2(32, 670)
	controls.position = Vector2(915, 670)

func target() -> Dictionary:
	if not INITIAL.has(game.region): return {}
	var distance: float = game.player_foot.distance_to(Buildings.entrance(game.region))
	if distance > Buildings.DOOR_RADIUS: return {}
	return {"kind": "interior", "name": "进入" + Buildings.REGIONS[game.region].name, "distance": distance}

func enter() -> void:
	active = true
	# The indoor canvas has its own layer. Hide the outdoor HUD from both the screen and UI observers.
	game.hide()
	show()
	set_process(true)
	_open(game.region, Vector2(75 if game.region == "archive" else 160, 128))

func _open(area: String, spawn: Vector2, cue: String = "discovery") -> void:
	room = area
	machines.visible = room in ["quarry", "hoist"]
	fog.visible = room in fog.ROOMS
	if fog.visible:
		fog.enter(room, ART[room], Vector2(320, 144), SOLIDS[room])
		fog.scale = Vector2.ONE * SCALE
	foot = spawn
	lighting.set_shader_parameter("count", LIGHTS[room].size())
	lighting.set_shader_parameter("lights", PackedVector4Array(LIGHTS[room]))
	reflection.visible = room == "archive"
	heading.text = Buildings.REGIONS[game.region].name
	match room:
		"quarry": heading.text += " · 底层"
		"hoist": heading.text += " · 锻压层"
		"chamber": heading.text += " · 密室"
	message_left = 0.0
	_refresh()
	_move(Vector2.ZERO, 0.0)
	game.sound_requested.emit(cue)

func _input(event: InputEvent) -> void:
	if not active: return
	get_viewport().set_input_as_handled()
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode if event.physical_keycode != 0 else event.keycode:
		KEY_ESCAPE:
			active = false
			set_process(false)
			hide()
			game.show()
		KEY_E: _act(_nearby())

func _walkable(at: Vector2) -> bool:
	if at.x < 20 or at.x > (149 if room == "archive" else 300) or at.y < 65 or at.y > 136: return false
	for rect: Rect2 in SOLIDS[room]:
		if rect.has_point(at): return false
	return true

func _process(delta: float) -> void:
	elapsed += delta
	message_left -= delta
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	_move(direction.normalized() * 77.0 * minf(delta, 0.1), delta)

func _move(step: Vector2, delta: float) -> void:
	var previous := foot
	if _walkable(foot + Vector2(step.x, 0)): foot.x += step.x
	if _walkable(foot + Vector2(0, step.y)): foot.y += step.y
	hero.position = ORIGIN + (foot * SCALE).round()
	if fog.visible: fog.explore(foot)
	lighting.set_shader_parameter("clock", elapsed)
	lighting.set_shader_parameter("hero", hero.position - ORIGIN)
	hero.update_movement(foot - previous, delta)
	if reflection.visible:
		reflection.position = Vector2(1280 - hero.position.x, hero.position.y)
		reflection.update_movement(foot - previous, delta)
	if message_left <= 0:
		var spot := _nearby()
		prompt.text = "靠近标记后按 E" if spot.is_empty() else "E    " + ACTION[spot]
		if room == "chamber" and state.post == 4 and spot == "letters":
			prompt.text = "信封背面写着「娘，等我回来，咱们一起吃团圆饭。」"
		elif _done() and spot.is_empty():
			prompt.text = "本轮委托已完成，按 Esc 离开"
	canvas.queue_redraw()
	if machines.visible: machines.queue_redraw()

func _done() -> bool:
	return state[game.region] == STEPS[game.region].size()

func _available(spot: String) -> bool:
	if spot == "door": return state.post >= 3
	return not _done() or spot in ["lift", "letters", "back"]

func _marked(spot: String) -> bool:
	if room == "archive": return STEPS.archive.find(spot) < state.archive
	return _available(spot) and fog.in_sight(POINTS[room][spot])

func play_visible() -> Dictionary:
	var objects := []
	for spot: String in POINTS[room]:
		if not _marked(spot): continue
		var at: Vector2 = ORIGIN + POINTS[room][spot] * SCALE
		var title := "已点亮的印记" if room == "archive" else "交互标记"
		if machines.visible: title = MACHINE_NAMES[spot]
		objects.append({"kind": "interior", "title": title, "x": at.x, "y": at.y})
	var terrain := []
	for block: Rect2 in SOLIDS[room]:
		for part: Rect2 in _visible_parts(block):
			var pos := ORIGIN + part.position * SCALE
			terrain.append({"visible_bounds": {"x": pos.x, "y": pos.y, "width": part.size.x * SCALE, "height": part.size.y * SCALE}})
	return {"location": heading.text, "controls": controls.text, "objects": objects, "visible_terrain": terrain,
		"player_room": {"x": foot.x, "y": foot.y},
		"player_screen": {"x": hero.position.x, "y": hero.position.y},
		"world_view": {"x": ORIGIN.x, "y": ORIGIN.y, "width": VIEW.size.x, "height": VIEW.size.y}}

func _visible_parts(block: Rect2) -> Array:
	if not fog.visible: return [block]
	# A machine can block sight of its own back. Only describe visible runs of cells.
	var parts := []
	var start := Vector2i((block.position / fog.cell).floor())
	var end := Vector2i((block.end / fog.cell).ceil())
	for y in range(start.y, end.y):
		var run := Rect2()
		for x in range(start.x, end.x):
			var tile := Rect2(Vector2(x, y) * fog.cell, fog.cell)
			if fog.in_sight(tile.get_center()):
				run = run.merge(tile) if run.has_area() else tile
			elif run.has_area():
				parts.append(block.intersection(run))
				run = Rect2()
		if run.has_area(): parts.append(block.intersection(run))
	return parts

func _nearby() -> String:
	var nearest := ""
	var radius := 13.0 if room == "archive" else 22.0
	for spot: String in POINTS[room]:
		var distance := foot.distance_to(POINTS[room][spot])
		if _available(spot) and distance <= radius:
			radius = distance
			nearest = spot
	return nearest

func _refresh() -> void:
	var id: String = game.region
	goal.text = summary(id)
	if room == "quarry" and state.quarry in [1, 2, 3]: goal.text = "到右侧升降梯按 E 上楼，按右、左、右加压"
	if room == "hoist" and state.quarry == 1: goal.text = "沿下方过道向左走，按右、左、右加压"
	if room == "hoist" and state.quarry == 4: goal.text = "乘右侧升降梯下楼，到熔炉取出玄铁"
	if room == "chamber" and state.post == 3: goal.text = "烛火未尽，查看桌上的旧信封"
	count.text = "进度   %d / %d" % [state[id], STEPS[id].size()]
	if _done():
		var reward: Array = REWARDS[id]
		goal.text += "   ·   已获%s × %d" % [Items.MATERIALS[reward[0]].name, reward[1]]

func _act(spot: String) -> void:
	if spot.is_empty(): return
	if spot == "lift" and state.quarry > 0:
		_open("quarry" if room == "hoist" else "hoist", Vector2(260, 83), "mechanism")
		return
	if spot == "door":
		_open("chamber", Vector2(160, 128))
		return
	if spot == "back":
		_open("post", Vector2(160, 71))
		return
	var id: String = game.region
	if _done(): return
	message_left = 1.4
	if STEPS[id][state[id]] != spot:
		if room == "hoist" and state.quarry < 4 and spot in ["left", "right"]:
			state.quarry = 1
			prompt.text = "失压了，从右轮重新开始"
		elif room == "archive":
			state.archive = 0
			prompt.text = "镜阵错位，重新从月印开始"
		else:
			prompt.text = "还没到这一步，先看上方提示"
			return
	else:
		state[id] += 1
		prompt.text = ACTION[spot] + "   ·   完成"
		if _done():
			if spot == "letters": message_left = 0.0
			var reward: Array = REWARDS[id]
			game.inventory[reward[0]] += reward[1]
			game.rewards.announce("委托完成", "%s ×%d" % [Items.MATERIALS[reward[0]].name, reward[1]])
		if id in ["quarry", "archive"]:
			game.sound_requested.emit("mechanism")
		else:
			game.sound_requested.emit("pickup" if _done() else "discovery")
	_refresh()
	game.persistence.request_save()

func _paint() -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("#10252c"))
	canvas.draw_texture_rect(ART[room], VIEW, false)
	if room == "post" and state.post >= 3:
		canvas.draw_rect(Rect2(544, 132, 192, 154), Color("#101329"))
		for i in range(4):
			canvas.draw_rect(Rect2(548 + i * 9, 274 - i * 15, 184 - i * 18, 8), Color("#6285a8"))
	if room == "grove":
		if state.grove >= 3: canvas.draw_circle(ORIGIN + Vector2(74, 97) * SCALE, 12, Color("#81ba67"))
		if state.grove >= 6: canvas.draw_circle(ORIGIN + Vector2(246, 97) * SCALE, 12, Color("#cf5442"))
	for model: Sprite2D in [hero, reflection]:
		if not model.visible: continue
		canvas.draw_set_transform(model.position - Vector2(0, 5), 0, Vector2(1, 0.28))
		canvas.draw_circle(Vector2.ZERO, 36, Color("#0b0c228c"))
		canvas.draw_set_transform(Vector2.ZERO)
	if machines.visible: return
	var nearby := _nearby()
	for spot: String in POINTS[room]:
		if not _marked(spot): continue
		var pos: Vector2 = ORIGIN + POINTS[room][spot] * SCALE
		if room == "archive":
			for x: float in [pos.x, 1280.0 - pos.x]:
				canvas.draw_set_transform(Vector2(x, pos.y), 0, Vector2(1, 0.8))
				canvas.draw_arc(Vector2.ZERO, 59, 0, TAU, 40, Color("#fffabc"), 5)
				canvas.draw_set_transform(Vector2.ZERO)
		else:
			var color := Color("#ffdf8f")
			if spot == nearby: color = Color("#96ffe3")
			pos.y += 4.0 * sin(elapsed * 3.4)
			canvas.draw_circle(pos, 16, Color("#111524b0"))
			canvas.draw_line(pos - Vector2(9, 3), pos + Vector2(0, 5), color, 4)
			canvas.draw_line(pos + Vector2(9, -3), pos + Vector2(0, 5), color, 4)

func _draw_machines() -> void:
	var next := ""
	if not _done():
		next = STEPS.quarry[state.quarry]
		if not POINTS[room].has(next): next = "lift"
	var nearby := _nearby()
	for spot: String in POINTS[room]:
		if not _marked(spot): continue
		var pos: Vector2 = ORIGIN + POINTS[room][spot] * SCALE
		var color := Color("#ffda88") if spot == next else Color("#d5e0ec")
		var label: String = MACHINE_NAMES[spot]
		if spot == nearby:
			color = Color("#96ffe3")
			label = "E  " + label
		var plate := Rect2(pos - Vector2(52, 193), Vector2(104, 34))
		machines.draw_rect(plate, Color("#101b2bef"))
		machines.draw_rect(plate, color, false, 2 if spot == next else 1)
		machines.draw_string(goal.get_theme_font("font"), plate.position + Vector2(0, 24), label, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 19, color)
		if spot == next:
			machines.draw_arc(pos, 24 + 3 * sin(elapsed * 3.4), 0, TAU, 32, color, 3)
		machines.draw_circle(pos, 15, Color("#101b2bd0"))
		machines.draw_polyline(PackedVector2Array([pos + Vector2(-8, -3), pos + Vector2(0, 5), pos + Vector2(8, -3)]), color, 4)
