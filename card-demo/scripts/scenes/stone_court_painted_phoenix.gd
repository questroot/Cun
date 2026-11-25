extends Node2D

const PAINTING := preload("res://assets/stone-court/stone-court-phoenix-painting.png")
const TAKEOFF := 0.72
const CONTACT := 2.54
const FLIGHT_SPAN := 745.0
# These joints are measured in the 1024px source painting.
const BODY_CENTER := Vector2(496, 523)
const POSES := [
	{"t": 0.00, "bank": -33.0, "spread": 0.48, "sweep": 27.0, "tail": -20.0, "head": 5.0, "size": 0.39},
	{"t": 0.16, "bank": -25.0, "spread": 0.70, "sweep": -11.0, "tail": -10.0, "head": -4.0, "size": 0.50},
	{"t": 0.31, "bank": -20.0, "spread": 0.88, "sweep": 33.0, "tail": -13.0, "head": -5.0, "size": 0.54},
	{"t": 0.50, "bank": -11.0, "spread": 0.82, "sweep": 14.0, "tail": 1.0, "head": -3.0, "size": 0.56},
	{"t": 0.74, "bank": -7.0, "spread": 1.00, "sweep": -7.0, "tail": 9.0, "head": -1.0, "size": 0.59},
	{"t": 1.02, "bank": 3.0, "spread": 1.04, "sweep": 1.0, "tail": 8.0, "head": 0.0, "size": 0.59},
	{"t": 1.23, "bank": 15.0, "spread": 0.93, "sweep": 28.0, "tail": 6.0, "head": 2.0, "size": 0.56},
	{"t": 1.44, "bank": 30.0, "spread": 0.70, "sweep": 34.0, "tail": -6.0, "head": 6.0, "size": 0.53},
	{"t": CONTACT - TAKEOFF, "bank": 58.0, "spread": 0.38, "sweep": 42.0, "tail": -13.0, "head": 7.0, "size": 0.45},
]

var tail: Sprite2D
var left_wing: Sprite2D
var right_wing: Sprite2D
var head: Sprite2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tail = _add_layer(0, Vector2(558, 614))
	left_wing = _add_layer(1, Vector2(413, 476))
	right_wing = _add_layer(2, Vector2(544, 471))
	_add_layer(3, BODY_CENTER)
	head = _add_layer(4, Vector2(491, 425))
	hide()

func _add_layer(index: int, joint: Vector2) -> Sprite2D:
	var layer := Sprite2D.new()
	layer.texture = PAINTING
	layer.hframes = 3
	layer.vframes = 2
	layer.frame = index
	layer.centered = false
	layer.offset = -joint * 0.5
	layer.position = (joint - BODY_CENTER) * 0.5
	add_child(layer)
	return layer

func pose_flight(time: float, origin: Vector2) -> void:
	visible = time >= TAKEOFF and time < CONTACT
	if not visible:
		return
	var age := time - TAKEOFF
	var angle := PI * age / (CONTACT - TAKEOFF)
	var center := origin + Vector2(1.0 - cos(angle), -sin(angle)) * (FLIGHT_SPAN * 0.5)
	var key := 1
	while age > POSES[key].t:
		key += 1
	var start: Dictionary = POSES[key - 1]
	var end: Dictionary = POSES[key]
	var weight := smoothstep(start.t, end.t, age)
	var bank := deg_to_rad(lerpf(start.bank, end.bank, weight))
	var art_scale := lerpf(start.size, end.size, weight)
	transform = Transform2D(bank, Vector2(-art_scale, art_scale), 0.0, center)

	var sweep := deg_to_rad(lerpf(start.sweep, end.sweep, weight))
	var spread := lerpf(start.spread, end.spread, weight)
	left_wing.rotation = -sweep
	right_wing.rotation = sweep * 0.93
	left_wing.scale = Vector2(spread, 0.66 + spread * 0.34)
	right_wing.scale = Vector2(spread * 0.96, 0.66 + spread * 0.34)
	tail.rotation = deg_to_rad(lerpf(start.tail, end.tail, weight) + sin(age * 13.0) * 4.0)
	head.rotation = deg_to_rad(lerpf(start.head, end.head, weight))
	modulate.a = smoothstep(0.0, 0.13, age) * (1.0 - smoothstep(CONTACT - 0.07, CONTACT, time))
