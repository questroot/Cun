extends Node

const UI = preload("res://scripts/scenes/exploration_style.gd")
const Cat = preload("res://scripts/scenes/fudi_guide_cat.gd")
const SKILLS := preload("res://assets/fudi/companion-skills.png")
const OPTIONS := {
	"cat": ["橘猫", "点亮归航灯", "拾取半径 96，寻宝时轻叫"],
	"ye-ting": ["叶汀", "回报叶汀委托", "战斗每 25 秒抛出清露药花，回复 18 生命并解灼烧"],
	"luo-zhu": ["洛铸", "回报洛铸委托", "看破反击或破防时追击 24 伤害、20 削韧"],
	"cen-chi": ["岑尺", "回报岑尺委托", "视野扩大 25%，标记本区宝箱和精英"],
}
var game
var active := ""
var buttons := {}
var description: Label
var cat := Cat.new()
var route := PackedVector2Array()
var route_left := 0.0
var last_find := Vector2.INF
var bubble_text := ""
var bubble_left := 0.0
var bubble_cd := 0.0
var survey_pulse := 0.0
var flower_origin := Vector2.ZERO
var flower_flight := 0.0
var flower := Vector2.INF
var heal_left := 25.0
var hammer_left := 0.0
var hammer_end := Vector2.ZERO

func _ready() -> void:
	game = get_parent()
	game.status_canvas.draw.connect(_draw_flower)
	game.status_canvas.draw.connect(_draw_bubble)

func say(line: String, force := false) -> void:
	if bubble_cd > 0 and not force: return
	bubble_text = line
	bubble_left = 2.2
	bubble_cd = 6.0

func warn_ultimate() -> void:
	if active != "cen-chi": return
	survey_pulse = 0.9
	say("快离开红圈！", true)

static func unlocked(id: String, tasks: Dictionary, events: Dictionary) -> bool:
	if not OPTIONS.has(id): return false
	if id == "cat": return events.get("beacon", 8) == 16
	return tasks[id] == "complete"

func build(row: HBoxContainer, message: Label) -> void:
	description = UI.label("", 18, Color("#a5e9d5"))
	description.position = Vector2(0, 108)
	message.add_child(description)
	description.hide()
	for id: String in OPTIONS:
		var button := UI.button("", select.bind(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		row.add_child(button)
		buttons[id] = button

func refresh() -> void:
	description.show()
	description.text = "同行伙伴   ·   每次可选一位，点击同行中的伙伴可让其离队" if active.is_empty() else "同行伙伴   ·   %s    %s" % [OPTIONS[active][0], OPTIONS[active][2]]
	for id: String in OPTIONS:
		var b: Button = buttons[id]
		b.disabled = not unlocked(id, game.npcs.tasks, game.field_events.state)
		b.text = ("同行中 " if active == id else "未解锁 " if b.disabled else "携带 ") + OPTIONS[id][0]
		b.tooltip_text = OPTIONS[id][1] + " · " + OPTIONS[id][2] + ("（点击离队）" if active == id else "")

func select(id: String) -> void:
	active = "" if active == id else id
	heal_left = 25.0
	enter_region()
	refresh()
	game.hud.refresh_companion()
	game.fog.explore(game.player_foot, active == "cen-chi")
	game.minimap.queue_redraw()
	game.world_canvas.queue_redraw()
	game.persistence.request_save()

func enter_region() -> void:
	cat.foot = game.player_foot
	cat.direction = Vector2.ZERO
	route.clear()
	route_left = 0
	last_find = Vector2.INF
	bubble_text = ""
	bubble_left = 0.0
	bubble_cd = 0.0
	survey_pulse = 0.9 if active == "cen-chi" else 0.0
	flower_flight = 0.0
	flower = Vector2.INF
	hammer_left = 0

func _treasure() -> Vector2:
	var best := Vector2.INF
	var distance := 310.0
	var targets: Array = game.get_node("Chests").regions[game.region]
	if active == "cat": targets = game.pots.targets + targets
	for item: Dictionary in targets:
		if item.get("state", "") == "opened": continue
		var d: float = game.player_foot.distance_to(item.position)
		if d < distance and game.fog.in_sight(item.position) and game.visible_world().has_point(item.position):
			distance = d
			best = item.position
	return best

func _follow(delta: float) -> void:
	var goal: Vector2 = game.player_foot
	if not game.boss_room.active and active in ["cat", "cen-chi"]:
		var find := _treasure()
		if find != Vector2.INF:
			if active == "cat":
				goal = find
				if find != last_find:
					game.sound_requested.emit("cat_call")
					say("喵！这里有宝！")
			elif find != last_find:
				survey_pulse = 0.9
				say("宝箱，已标在图上。")
		last_find = find
	cat.elapsed += delta
	var before := cat.foot
	route_left -= delta
	if cat.foot.distance_to(goal) > 64:
		var next := goal
		if not game.get_node("Bosses").visible_path(cat.foot, goal):
			if route_left <= 0:
				var npc = game.npcs
				var id: String = game.region
				route = npc._grid(id).get_point_path(npc._cell(id, cat.foot), npc._cell(id, goal))
				route_left = 0.35
			while not route.is_empty() and cat.foot.distance_to(route[0]) < 12: route.remove_at(0)
			if not route.is_empty(): next = route[0]
		var move := cat.foot.move_toward(next, 410.0 * delta) - cat.foot
		cat.foot = game.move_world(cat.foot, move, true)
	cat.direction = cat.foot - before

func tick(delta: float) -> void:
	if active.is_empty() or game.finished or game._paused(): return
	bubble_left = maxf(0.0, bubble_left - delta)
	bubble_cd = maxf(0.0, bubble_cd - delta)
	survey_pulse = maxf(0.0, survey_pulse - delta)
	flower_flight = maxf(0.0, flower_flight - delta)
	_follow(delta)
	hammer_left = maxf(0, hammer_left - delta)
	if active != "ye-ting": return
	if flower != Vector2.INF and flower.distance_to(game.player_foot) <= 32:
		if game.player_ailments.has("status-burn"):
			say("火退了，慢些走。", true)
		flower_flight = 0.0
		game.health = mini(100, game.health + 18)
		game.player_ailments.erase("status-burn")
		flower = Vector2.INF
		game.sound_requested.emit("pickup")
	for enemy: Dictionary in game.combat_targets():
		if enemy.hp > 0 and game.player_foot.distance_to(enemy.position) <= 420 and game.fog.in_sight(enemy.position):
			heal_left -= delta
			if heal_left <= 0:
				heal_left = 25
				say("接好这朵清露花！")
				flower_origin = cat.foot - Vector2(0, 66)
				flower_flight = 0.38
				flower = game.move_world(game.player_foot, game.facing * 58)
				game.equipment.effects.pulse(flower, "清露药花", Color("#8df9c6"))
			break

func hammer(enemy: Dictionary) -> void:
	if active != "luo-zhu" or enemy.hp <= 0: return
	hammer_end = enemy.position - Vector2(0, 42)
	hammer_left = 0.25
	say("趁现在，补一锤！")
	game.equipment.effects.secondary_damage(enemy, 24, "洛铸飞锤", Color("#ffcd88"), "", "impact-quake")
	if enemy.hp > 0: game.get_node("Bosses").damage_poise(enemy, 20, false)

func describe(objects: Array) -> void:
	if active.is_empty(): return
	game._visible_target(objects, cat.foot, OPTIONS[active][0] + " · 同行", "companion", 32)
	if flower != Vector2.INF: game._visible_target(objects, flower, "清露药花", "flower", 16)

func _draw_bubble() -> void:
	if bubble_left <= 0 or not game.fog.in_sight(cat.foot): return
	var canvas: Node2D = game.status_canvas
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(bubble_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28
	var alpha := minf(1, bubble_left / 0.35)
	var center := cat.foot - Vector2(0, 120 if active == "cat" else 198 if active == "ye-ting" else 146)
	var view: Rect2 = game.visible_world()
	center.y = maxf(center.y, view.position.y + 24)
	center.x = clampf(center.x, view.position.x + width * 0.5 + 6, view.end.x - width * 0.5 - 6)
	var box := Rect2((center - Vector2(width * 0.5, 18)).round(), Vector2(width, 36))
	var gold := Color("#ecc77e", alpha)
	canvas.draw_rect(box, Color("#10282e", alpha * 0.94))
	canvas.draw_rect(box, gold, false, 1.5)
	var tail := center + Vector2(0, 18)
	canvas.draw_colored_polygon(PackedVector2Array([tail - Vector2(6, 0), tail + Vector2(6, 0), tail + Vector2(0, 6)]), gold)
	canvas.draw_string(font, box.position + Vector2(0, 25), bubble_text, HORIZONTAL_ALIGNMENT_CENTER, width, 18, Color("#fff0cc", alpha))

func cat_lift() -> float:
	if last_find == Vector2.INF or cat.direction.is_zero_approx(): return 0.0
	return roundf(11.0 * absf(sin(cat.elapsed * 13.0)))

func hammer_angle() -> float:
	var t := 1.0 - hammer_left / 0.25
	return signf(hammer_end.x - cat.foot.x) * (0.24 * sin(t * TAU) + 0.08 * sin(t * PI))

func flower_point(t: float) -> Vector2:
	return flower_origin.lerp(flower - Vector2(0, 12), t) - Vector2(0, 416 * t * (1 - t))

func _draw_flower() -> void:
	if flower == Vector2.INF or not game.fog.in_sight(flower): return
	var canvas: Node2D = game.status_canvas
	var frame := floori(cat.elapsed * 8.0) % 8
	var pos := flower - Vector2(0, 12 + roundf(sin(cat.elapsed * 5) * 3))
	if flower_flight > 0:
		var t := 1.0 - flower_flight / 0.38
		pos = flower_point(t)
		for i in range(1, 6):
			var lag := t - i * 0.05
			if lag < 0: break
			canvas.draw_rect(Rect2(flower_point(lag).round(), Vector2.ONE * (7 - i)), Color("#8effbf", 1 - i * 0.15))
	canvas.draw_texture_rect_region(SKILLS, Rect2(pos - Vector2(32, 32), Vector2(64, 64)), Rect2(frame * 32, 0, 32, 32))

func draw() -> void:
	if active.is_empty(): return
	var canvas: Control = game.world_canvas
	if game.fog.in_sight(cat.foot):
		if active == "cat":
			cat.draw(game, cat_lift())
		else:
			var pos := cat.foot - Vector2(36, 92 + absf(sin(cat.elapsed * 10)) * 4 * int(not cat.direction.is_zero_approx()))
			canvas.draw_ellipse(cat.foot, 22, 6, Color("#15132799"))
			if survey_pulse > 0:
				var t := 1.0 - survey_pulse / 0.9
				canvas.draw_set_transform(cat.foot, 0, Vector2(1, 0.52))
				canvas.draw_arc(Vector2.ZERO, 22 + 164 * t, 0, TAU, 48, Color("#66f5ea", 1 - t), 3)
				for i in 6:
					var angle := i * TAU / 6 + t
					canvas.draw_arc(Vector2.ZERO, 28 + 164 * t, angle, angle + 0.32, 6, Color("#ffdc93", 1 - t), 3)
				canvas.draw_set_transform(Vector2.ZERO)
			if hammer_left > 0:
				canvas.draw_set_transform(cat.foot, hammer_angle())
				pos -= cat.foot
			canvas.draw_texture_rect(game.npcs.actors[active].get_node("Body").texture, Rect2(pos, Vector2(72, 96)), false)
			if hammer_left > 0: canvas.draw_set_transform(Vector2.ZERO)
	if hammer_left > 0:
		var progress := 1.0 - hammer_left / 0.25
		for i in range(3, -1, -1):
			var t := progress - 0.065 * i
			if t < 0: continue
			var pos := (cat.foot - Vector2(0, 72)).lerp(hammer_end, t)
			pos.y -= 168 * t * (1 - t)
			var frame := floori(t * 8) % 8
			var tint := Color.WHITE if i == 0 else Color("#ffb751", 0.34 / i)
			canvas.draw_texture_rect_region(SKILLS, Rect2(pos.round() - Vector2(32, 32), Vector2(64, 64)), Rect2(frame * 32, 32, 32, 32), tint)
