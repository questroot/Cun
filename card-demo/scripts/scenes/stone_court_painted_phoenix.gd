extends Node2D

const PAINTING := preload("res://assets/stone-court/stone-court-phoenix-painting.png")
const TAKEOFF := 0.72
const CONTACT := 2.54
const FLIGHT_SPAN := 745.0
# These joints are measured in the 1024px Guofeng side-flying source painting.
const BODY_CENTER := Vector2(675, 515)
const POSES := [
	{"t": 0.00, "bank": -28.0, "spread": 0.56, "sweep": -18.0, "tail": 14.0, "head": 6.0, "size": 0.42},
	{"t": 0.18, "bank": -22.0, "spread": 0.84, "sweep": 14.0, "tail": 7.0, "head": -4.0, "size": 0.52},
	{"t": 0.36, "bank": -16.0, "spread": 0.98, "sweep": -22.0, "tail": 10.0, "head": -5.0, "size": 0.57},
	{"t": 0.58, "bank": -8.0, "spread": 0.92, "sweep": 12.0, "tail": 0.0, "head": -3.0, "size": 0.59},
	{"t": 0.84, "bank": -2.0, "spread": 1.04, "sweep": 8.0, "tail": -4.0, "head": 0.0, "size": 0.61},
	{"t": 1.08, "bank": 6.0, "spread": 1.00, "sweep": -16.0, "tail": -5.0, "head": 2.0, "size": 0.60},
	{"t": 1.30, "bank": 18.0, "spread": 0.82, "sweep": 10.0, "tail": -2.0, "head": 5.0, "size": 0.57},
	{"t": 1.54, "bank": 34.0, "spread": 0.64, "sweep": -26.0, "tail": 6.0, "head": 8.0, "size": 0.52},
	{"t": CONTACT - TAKEOFF, "bank": 50.0, "spread": 0.44, "sweep": -36.0, "tail": 12.0, "head": 10.0, "size": 0.45},
]

var tail: Sprite2D
var left_wing: Sprite2D
var right_wing: Sprite2D
var head: Sprite2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	left_wing = _add_layer(1, Vector2(666, 418))
	tail = _add_layer(0, Vector2(572, 565))
	head = _add_layer(4, Vector2(748, 415))
	_add_layer(3, BODY_CENTER)
	right_wing = _add_layer(2, Vector2(650, 468))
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
	transform = Transform2D(bank, Vector2(art_scale, art_scale), 0.0, center)

	var sweep := deg_to_rad(lerpf(start.sweep, end.sweep, weight))
	var spread := lerpf(start.spread, end.spread, weight)
	left_wing.rotation = sweep * 0.82
	right_wing.rotation = sweep
	left_wing.scale = Vector2(spread * 0.94, 0.72 + spread * 0.28)
	right_wing.scale = Vector2(spread, 0.72 + spread * 0.28)
	tail.rotation = deg_to_rad(lerpf(start.tail, end.tail, weight) + sin(age * 11.0) * 4.5)
	head.rotation = deg_to_rad(lerpf(start.head, end.head, weight))
	modulate.a = smoothstep(0.0, 0.13, age) * (1.0 - smoothstep(CONTACT - 0.07, CONTACT, time))
