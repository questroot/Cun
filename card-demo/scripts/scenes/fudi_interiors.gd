extends Control
## Indoor puzzles keep the expedition at the door. Only completed actions are saved.
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const INITIAL := {"grove": 0, "post": 0, "quarry": 0, "archive": 0,
	"ruins": 0, "refuge": 0, "wetland": 0, "causeway": 0, "kilnwood": 0, "snowridge": 0}
const INNER := {"ruins": "调音室", "refuge": "包扎室", "wetland": "灯油库", "causeway": "绞盘室", "kilnwood": "控火室", "snowridge": "星历室"}
const PEOPLE := preload("res://assets/fudi/interiors/residents.png")
# Sprite column, name, puzzle clue, completion and epilogue.
const RESIDENTS := {
	"grove": [0, "掌勺人 · 桑禾", "我刚接灶，怕上错菜。左桌鲜菜汤，右桌甘露莓羹。", "两桌都喝光了！南市的薄荷饮，半价留给你。", "拾一夹的头一颗豆子，祝婶舍不得下锅，拿去种了。"],
	"post": [1, "分拣员 · 程砚", "师父留了封画太阳的信。帮我翻翻分拣簿，先盖哪枚印？", "信里说要陪娘吃饭。我把信封夹平了，等他来寄。", "红筷子的存根送回来了。瞧，拾一这两个字写得多端正。"],
	"quarry": [2, "炉匠 · 范铁", "我这手怕烫。替我开左边汽阀，上楼转右、左、右。", "四块玄铁都给你。护像架的铆钉，我已经打好了。", "拿铁钳夹豆子的事，温师傅留下的旧工单里真有！"],
	"ruins": [3, "听泉人 · 清漪", "爹教我辨泉声，头一课就难。去北屋敲低、高、低。", "听见回音了！屋外三根泉柱，爹把敲法刻在石头上了。", "那七分钟的原声里，陆姑娘喊了好几回，快点灯！"],
	"refuge": [4, "医师 · 林苏", "担架上颠得慌。去北屋捣药，用布裹紧些，别洒了。", "这包跟担架走，绷带你带上。东边补给旗还缺人守。", "拾一捎来了干布。这回我给他的伞柄也缠厚了些。"],
	"wetland": [5, "掌灯人 · 芦舟", "我弟还在摆渡。去北库搓灯芯、浸桐油，再点引路灯。", "船头也亮灯了！岸上要过浅滩，去渡口南边转绞盘。", "铜管一响，我弟就把灯挑高了。山上也能望见这条船。"],
	"causeway": [6, "关尉 · 石岭", "桥索咬住了，我得扶着。去北屋松右闸、转左轮、扣右闸。", "好险！桥材在西南崖台。你当心桥上的伏兵。", "石坡上那盏灯，我往下挪了两尺。担架上也看得见。"],
	"kilnwood": [7, "看窑人 · 余烬", "师父的旧账簿还在梁上！去北屋关风门，再给炉膛覆沙。", "账簿保住了。外头的柴堆先淋湿，火就过不去。", "北窑的碗一打喷嚏，我就知道山上有人在试铃。"],
	"archive": [8, "校书人 · 闻笺", "我跟镜影总走岔。你走左边，先合月印，再合日、星。", "合上了！南廊的镜台，靠近按 E 就能穿过去。", "闻昼叫我多抄一份更正。报头那四个字，我另起一行。"],
	"snowridge": [9, "测星师 · 白晷", "我报的时辰慢了一刻。去北屋看北辰，再校星盘。", "时辰对上了！带暖意进战场，把灰翼引进中央风雪圈。", "值班册给梁穗他们留着。今夜我先记下山下的应声。"],
}
const STEPS := {
	"grove": ["greens", "stove", "green_guest", "berry", "stove", "red_guest"],
	"post": ["desk", "east", "west", "letters"],
	"quarry": ["steam", "right", "left", "right", "forge"],
	"archive": ["moon", "sun", "star"],
	"ruins": ["resident", "low", "high", "low", "resident"],
	"refuge": ["resident", "grind", "wrap", "resident"],
	"wetland": ["resident", "twist", "soak", "light", "resident"],
	"causeway": ["resident", "brake", "winch", "brake", "resident"],
	"kilnwood": ["resident", "draft", "sand", "resident"],
	"snowridge": ["resident", "north", "starwheel", "resident"],
}
const HINTS := {
	"grove": ["青衣客要鲜菜汤，去左上角取青菜", "青菜已备，到中间的大锅煮汤", "鲜菜汤出锅，端给左桌青衣客",
		"红衣客要甜羹，去右上角取甘露莓", "甘露莓已备，到大锅熬甜羹", "甜羹出锅，端给右桌红衣客", "两桌都已上菜"],
	"post": ["去左下方的书桌读分拣簿", "分拣簿写着「先日出，后日落」", "日出印已盖，去找日落印", "书架已移开，去密室找未寄出的信", "已找回失落的家书"],
	"quarry": ["沿下方过道向左走，再往上靠近汽阀按 E", "乘右侧升降梯上楼，按右、左、右加压",
		"锻压完成一击，顺序为右、左、右", "锻压完成两击，顺序为右、左、右", "回到底层的熔炉取出玄铁", "玄铁已出炉，锻造完成"],
	"ruins": ["与清漪交谈，修复泉声", "进调音室，按低、高、低敲磬", "低声已起，接着敲高磬", "最后敲一次低磬", "泉声复原，回主厅找清漪", "泉水重新与钟声共鸣"],
	"refuge": ["与林苏交谈，准备急救包", "进包扎室，在药臼捣药", "到布案包扎药粉", "带急救包回主厅找林苏", "伤员已备好急救包"],
	"wetland": ["与芦舟交谈，点亮引路灯", "进灯油库，在麻绳架搓灯芯", "将灯芯浸入油罐", "到灯架点亮引路灯", "带灯回主厅找芦舟", "渡船有了引路灯"],
	"causeway": ["与石岭交谈，检修桥索", "进绞盘室，先松开右闸", "转动左侧绞盘", "扣紧右闸锁住桥索", "回主厅向石岭交差", "桥索已经收紧"],
	"kilnwood": ["与余烬交谈，压住窑火", "进控火室，关闭风门", "给炉膛覆盖细沙", "回主厅找余烬报平安", "余火已封"],
	"snowridge": ["与白晷交谈，修正星历", "进星历室，用北辰校准方向", "转动星盘校时", "回主厅向白晷报时", "星历已校准"],
	"archive": ["与镜影同时踏上「月」印", "月落日升，与镜影踏上下一枚印", "日隐星现，和镜影一同归位", "日月星三印已合，镜阵解开"],
}
const REWARDS := {"grove": ["herb", 3], "post": ["paper_ash", 2], "quarry": ["ore", 4], "archive": ["crystal", 2],
	"ruins": ["spirit_stone", 1], "refuge": ["field_bandage", 1], "wetland": ["rush", 3],
	"causeway": ["iron", 3], "kilnwood": ["resin", 2], "snowridge": ["memory_sand", 2]}
const ART := {
	"ruins": preload("res://assets/fudi/interiors/ruins.png"),
	"ruins_inner": preload("res://assets/fudi/interiors/ruins_inner.png"),
	"refuge": preload("res://assets/fudi/interiors/refuge.png"),
	"refuge_inner": preload("res://assets/fudi/interiors/refuge_inner.png"),
	"wetland": preload("res://assets/fudi/interiors/wetland.png"),
	"wetland_inner": preload("res://assets/fudi/interiors/wetland_inner.png"),
	"causeway": preload("res://assets/fudi/interiors/causeway.png"),
	"causeway_inner": preload("res://assets/fudi/interiors/causeway_inner.png"),
	"kilnwood": preload("res://assets/fudi/interiors/kilnwood.png"),
	"kilnwood_inner": preload("res://assets/fudi/interiors/kilnwood_inner.png"),
	"snowridge": preload("res://assets/fudi/interiors/snowridge.png"),
	"snowridge_inner": preload("res://assets/fudi/interiors/snowridge_inner.png"),
	"grove": preload("res://assets/fudi/interiors/grove.png"),
	"post": preload("res://assets/fudi/interiors/post.png"),
	"chamber": preload("res://assets/fudi/interiors/chamber.png"),
	"quarry": preload("res://assets/fudi/interiors/quarry.png"),
	"hoist": preload("res://assets/fudi/interiors/hoist.png"),
	"archive": preload("res://assets/fudi/interiors/archive.png"),
}
# Match the outdoor shader's warm (+) and cool (-) light convention.
const LIGHTS := {
	"ruins": [Vector4(640, 138, 390, -1.1), Vector4(172, 120, 255, -0.8)],
	"ruins_inner": [Vector4(270, 155, 300, -1.0), Vector4(995, 155, 300, -1.0)],
	"refuge": [Vector4(310, 126, 310, 0.9), Vector4(980, 146, 340, 0.9)],
	"refuge_inner": [Vector4(324, 186, 310, 1.1), Vector4(940, 148, 300, 1)],
	"wetland": [Vector4(280, 76, 265, 1.2), Vector4(952, 90, 295, 1.1)],
	"wetland_inner": [Vector4(640, 154, 345, 1), Vector4(1060, 76, 290, 1.2)],
	"causeway": [Vector4(295, 154, 335, 1), Vector4(985, 154, 335, 1)],
	"causeway_inner": [Vector4(375, 156, 280, 0.9), Vector4(906, 156, 280, 0.9)],
	"kilnwood": [Vector4(308, 124, 385, 1.3), Vector4(950, 124, 385, 1.3)],
	"kilnwood_inner": [Vector4(650, 164, 495, 1.5), Vector4(165, 96, 305, 0.9)],
	"snowridge": [Vector4(640, 124, 432, -1), Vector4(160, 102, 284, 0.9)],
	"snowridge_inner": [Vector4(640, 132, 392, -1.1), Vector4(1000, 96, 274, -0.8)],
	"grove": [Vector4(92, 56, 256, 1), Vector4(316, 56, 280, 1), Vector4(640, 182, 366, 1.2), Vector4(964, 56, 280, 1), Vector4(1188, 88, 256, 1)],
	"post": [Vector4(476, 64, 340, 1), Vector4(804, 64, 340, 1), Vector4(315, 365, 262, 0.6)],
	"chamber": [Vector4(340, 96, 305, -1), Vector4(640, 96, 305, -1), Vector4(920, 96, 305, -1), Vector4(714, 230, 318, 1)],
	"quarry": [Vector4(588, 159, 482, 1.6), Vector4(1040, 96, 282, 0.8)],
	"hoist": [Vector4(584, 200, 344, 1.1), Vector4(1040, 154, 260, 0.8)],
	"archive": [Vector4(640, 112, 456, -1), Vector4(640, 434, 284, -0.9), Vector4(76, 60, 255, -1), Vector4(1204, 60, 255, -1)],
}
# Interaction points and solid footprints use the native 320 × 144 art coordinates.
const POINTS := {
	"ruins": {"resident": Vector2(96, 97), "inside": Vector2(160, 68)},
	"refuge": {"resident": Vector2(222, 98), "inside": Vector2(160, 68)},
	"wetland": {"resident": Vector2(105, 98), "inside": Vector2(160, 68)},
	"causeway": {"resident": Vector2(217, 92), "inside": Vector2(160, 68)},
	"kilnwood": {"resident": Vector2(97, 94), "inside": Vector2(160, 68)},
	"snowridge": {"resident": Vector2(215, 98), "inside": Vector2(160, 68)},
	"ruins_inner": {"low": Vector2(50, 76), "high": Vector2(270, 76), "outside": Vector2(160, 132)},
	"refuge_inner": {"grind": Vector2(113, 70), "wrap": Vector2(247, 73), "outside": Vector2(160, 132)},
	"wetland_inner": {"twist": Vector2(42, 72), "soak": Vector2(250, 72), "light": Vector2(153, 72), "outside": Vector2(160, 132)},
	"causeway_inner": {"winch": Vector2(100, 73), "brake": Vector2(220, 73), "outside": Vector2(160, 132)},
	"kilnwood_inner": {"draft": Vector2(220, 70), "sand": Vector2(65, 70), "outside": Vector2(160, 132)},
	"snowridge_inner": {"north": Vector2(156, 70), "starwheel": Vector2(215, 70), "outside": Vector2(160, 132)},
	"grove": {"resident": Vector2(116, 99), "greens": Vector2(57, 67), "berry": Vector2(263, 67), "stove": Vector2(160, 67),
		"green_guest": Vector2(74, 116), "red_guest": Vector2(246, 116)},
	"post": {"resident": Vector2(196, 104), "desk": Vector2(70, 116), "west": Vector2(67, 67), "east": Vector2(252, 67), "door": Vector2(160, 67)},
	"chamber": {"letters": Vector2(160, 95), "back": Vector2(160, 133)},
	"quarry": {"resident": Vector2(206, 112), "steam": Vector2(60, 85), "lift": Vector2(260, 79), "forge": Vector2(146, 67)},
	"hoist": {"left": Vector2(75, 96), "right": Vector2(184, 96), "lift": Vector2(260, 79)},
	"archive": {"resident": Vector2(34, 73), "moon": Vector2(48, 102), "sun": Vector2(109, 124), "star": Vector2(121, 77)},
}
const ACTION := {
	"outside": "返回主厅", "low": "敲低磬", "high": "敲高磬", "grind": "捣药", "wrap": "包扎药粉",
	"twist": "搓灯芯", "soak": "浸桐油", "light": "点引路灯", "brake": "操作右闸", "winch": "转动绞盘",
	"draft": "关风门", "sand": "覆沙封火", "north": "观测北辰", "starwheel": "校正星盘",
	"greens": "取青菜", "berry": "取甘露莓", "stove": "开火烹煮", "green_guest": "上菜给青衣客", "red_guest": "上菜给红衣客",
	"desk": "读分拣簿", "east": "盖东印", "west": "盖西印", "door": "进入密室", "letters": "查看信封", "back": "返回邮驿",
	"steam": "扭转汽阀", "lift": "乘升降梯", "forge": "从炉中取铁", "left": "转动左轮", "right": "转动右轮",
	"moon": "合月印", "sun": "合日印", "star": "合星印",
}
const MACHINE_NAMES := {"steam": "汽阀", "lift": "升降梯", "forge": "熔炉", "left": "左轮", "right": "右轮"}
const SOLIDS := {
	"ruins": [], "refuge": [], "wetland": [], "causeway": [], "kilnwood": [], "snowridge": [],
	"ruins_inner": [], "refuge_inner": [], "wetland_inner": [], "causeway_inner": [], "kilnwood_inner": [], "snowridge_inner": [],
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
	hero.step_distance = 7.7 * SCALE
	reflection.step_distance = hero.step_distance
	canvas.add_child(reflection)
	fog.hide() # Retain old chamber and hoist exploration records for saved expeditions.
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
	foot = spawn
	hero.reset_strike()
	reflection.reset_strike()
	lighting.set_shader_parameter("count", LIGHTS[room].size())
	lighting.set_shader_parameter("lights", PackedVector4Array(LIGHTS[room]))
	reflection.visible = room == "archive"
	heading.text = Buildings.REGIONS[game.region].name
	match room:
		"quarry": heading.text += " · 底层"
		"hoist": heading.text += " · 锻压层"
		"chamber": heading.text += " · 密室"
	if room.ends_with("_inner"): heading.text += " · " + INNER[game.region]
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
	if room in RESIDENTS and at.distance_squared_to(POINTS[room].resident - Vector2(0, 13)) < 64: return false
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
	lighting.set_shader_parameter("clock", elapsed)
	lighting.set_shader_parameter("hero", hero.position - ORIGIN)
	hero.update_movement((foot - previous) * SCALE, delta)
	if reflection.visible:
		reflection.position = Vector2(1280 - hero.position.x, hero.position.y)
		reflection.update_movement((foot - previous) * SCALE, delta)
	if foot != previous and message_left > 1.4: message_left = 0.0
	if message_left <= 0:
		var spot := _nearby()
		prompt.text = "靠近标记后按 E" if spot.is_empty() else "E    " + _action_label(spot)
		if room == "chamber" and state.post == 4 and spot == "letters":
			prompt.text = "信封背面写着「娘，等我回来，咱们一起吃团圆饭。」"
		elif _done() and spot.is_empty():
			prompt.text = "本轮委托已完成，按 Esc 离开"
	canvas.queue_redraw()
	if machines.visible: machines.queue_redraw()

func _done() -> bool:
	return state[game.region] == STEPS[game.region].size()

func _action_label(spot: String) -> String:
	if spot == "resident": return "交谈 · " + RESIDENTS[room][1]
	if spot == "inside": return "进入" + INNER[room]
	if spot == "brake": return "扣紧右闸" if state.causeway == 3 else "松开右闸"
	return ACTION[spot]

func _available(spot: String) -> bool:
	if spot in ["resident", "inside", "outside"]: return true
	if spot == "door": return state.post >= 3
	return not _done() or spot in ["lift", "letters", "back"]

func _marked(spot: String) -> bool:
	if spot == "resident": return true
	if room == "archive": return STEPS.archive.find(spot) < state.archive
	return _available(spot)

func play_visible() -> Dictionary:
	var objects := []
	for spot: String in POINTS[room]:
		if not _marked(spot): continue
		var at: Vector2 = ORIGIN + POINTS[room][spot] * SCALE
		var title := "已点亮的印记" if room == "archive" else "交互标记"
		if spot == "resident": title = RESIDENTS[room][1]
		elif machines.visible: title = MACHINE_NAMES[spot]
		elif game.region in INNER: title = _action_label(spot)
		objects.append({"kind": "resident" if spot == "resident" else "interior", "title": title, "x": at.x, "y": at.y})
	var terrain := []
	for block: Rect2 in SOLIDS[room]:
		var pos := ORIGIN + block.position * SCALE
		terrain.append({"visible_bounds": {"x": pos.x, "y": pos.y, "width": block.size.x * SCALE, "height": block.size.y * SCALE}})
	return {"location": heading.text, "controls": controls.text, "objects": objects, "visible_terrain": terrain,
		"player_room": {"x": foot.x, "y": foot.y},
		"player_screen": {"x": hero.position.x, "y": hero.position.y},
		"world_view": {"x": ORIGIN.x, "y": ORIGIN.y, "width": VIEW.size.x, "height": VIEW.size.y}}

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
		goal.text += "   ·   已获%s × %d" % [Items.ITEMS[reward[0]].name, reward[1]]

func _act(spot: String) -> void:
	if spot.is_empty(): return
	var id: String = game.region
	if spot == "inside":
		_open(id + "_inner", Vector2(160, 126))
		return
	if spot == "outside":
		_open(id, Vector2(160, 74))
		return
	if spot == "resident":
		var person: Array = RESIDENTS[id]
		var revisit: bool = _done() and game.main_quest.step == game.main_quest.COMPLETE
		if id in INNER and not _done() and STEPS[id][state[id]] == "resident":
			_advance(id)
		prompt.text = person[1] + "   “" + person[4 if revisit else 3 if _done() else 2] + "”"
		message_left = 6.0
		game.sound_requested.emit("discovery")
		return
	if spot == "lift" and state.quarry > 0:
		_open("quarry" if room == "hoist" else "hoist", Vector2(260, 83), "mechanism")
		return
	if spot == "door":
		_open("chamber", Vector2(160, 128))
		return
	if spot == "back":
		_open("post", Vector2(160, 71))
		return
	if _done(): return
	message_left = 1.4
	if STEPS[id][state[id]] != spot:
		if room == "hoist" and state.quarry < 4 and spot in ["left", "right"]:
			state.quarry = 1
			prompt.text = "失压了，从右轮重新开始"
		elif room in ["ruins_inner", "causeway_inner"] and state[id] > 1 and STEPS[id][state[id]] != "resident":
			state[id] = 1
			prompt.text = "泉声乱了，重新敲低磬" if id == "ruins" else "桥索打滑，重新松开右闸"
		elif room == "archive":
			state.archive = 0
			prompt.text = "镜阵错位，重新从月印开始"
		else:
			prompt.text = "还没到这一步，先看上方提示"
			return
		_refresh()
		game.persistence.request_save()
		return
	prompt.text = _action_label(spot) + "   ·   完成"
	if spot == "letters": message_left = 0.0
	_advance(id)
	if id in ["quarry", "archive", "causeway", "kilnwood"]:
		game.sound_requested.emit("mechanism")
	else:
		game.sound_requested.emit("pickup" if _done() else "discovery")

func _advance(id: String) -> void:
	state[id] += 1
	if _done():
		var reward: Array = REWARDS[id]
		game.inventory[reward[0]] += reward[1]
		game.rewards.announce("委托完成", "%s ×%d" % [Items.ITEMS[reward[0]].name, reward[1]])
	_refresh()
	game.persistence.request_save()

func _nameplate(pos: Vector2, text: String, near: bool) -> void:
	var font := goal.get_theme_font("font")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24
	var plate := Rect2(pos - Vector2(width * 0.5, 14), Vector2(width, 28))
	var color := Color("#94ffdc") if near else Color("#ffe3a6")
	canvas.draw_rect(plate, Color("#10222bea"))
	canvas.draw_rect(plate, color, false, 1)
	canvas.draw_string(font, plate.position + Vector2(0, 20), text, HORIZONTAL_ALIGNMENT_CENTER, width, 17, color)

func _paint() -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("#10252c"))
	canvas.draw_texture_rect(ART[room], VIEW, false)
	var nearby := _nearby()
	if room in RESIDENTS:
		var person: Array = RESIDENTS[room]
		var at: Vector2 = ORIGIN + (POINTS[room].resident - Vector2(0, 13)) * SCALE
		var blink := int(fmod(elapsed + 0.27 * person[0], 3.2) < 0.13)
		canvas.draw_ellipse(at, 30, 8, Color("#0b0c2290"))
		canvas.draw_texture_rect_region(PEOPLE, Rect2(at - Vector2(48, 114), Vector2(96, 120)),
			Rect2(person[0] * 32, blink * 40, 32, 40))
		_nameplate(at - Vector2(0, 132), person[1], nearby == "resident")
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
	for spot: String in POINTS[room]:
		if spot == "resident" or not _marked(spot): continue
		var pos: Vector2 = ORIGIN + POINTS[room][spot] * SCALE
		if room == "archive":
			for x: float in [pos.x, 1280.0 - pos.x]:
				canvas.draw_set_transform(Vector2(x, pos.y), 0, Vector2(1, 0.8))
				canvas.draw_arc(Vector2.ZERO, 59, 0, TAU, 40, Color("#fffabc"), 5)
				canvas.draw_set_transform(Vector2.ZERO)
		else:
			if game.region in INNER:
				_nameplate(pos - Vector2(0, 54), _action_label(spot), nearby == spot)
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
		if spot == "resident" or not _marked(spot): continue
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
