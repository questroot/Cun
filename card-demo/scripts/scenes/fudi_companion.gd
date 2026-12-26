extends Node

const UI = preload("res://scripts/scenes/exploration_style.gd")
const Cat = preload("res://scripts/scenes/fudi_guide_cat.gd")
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
var flower := Vector2.INF
var heal_left := 25.0
var hammer_left := 0.0
var hammer_end := Vector2.ZERO

func _ready() -> void:
	game = get_parent()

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
	flower = Vector2.INF
	hammer_left = 0

func _treasure() -> Vector2:
	var best := Vector2.INF
	var distance := 310.0
	for item: Dictionary in game.pots.targets + game.get_node("Chests").regions[game.region]:
		if item.get("state", "") == "opened": continue
		var d: float = game.player_foot.distance_to(item.position)
		if d < distance and game.fog.in_sight(item.position) and game.visible_world().has_point(item.position):
			distance = d
			best = item.position
	return best

func _follow(delta: float) -> void:
	var goal: Vector2 = game.player_foot
	if active == "cat":
		var find := _treasure()
		if find != Vector2.INF:
			goal = find
			if find != last_find: game.sound_requested.emit("cat_call")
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
	_follow(delta)
	hammer_left = maxf(0, hammer_left - delta)
	if active != "ye-ting": return
	if flower != Vector2.INF and flower.distance_to(game.player_foot) <= 32:
		game.health = mini(100, game.health + 18)
		game.mailbox.burn_left = 0
		game.mailbox.exposure = 0
		game.player_ailments.erase("status-burn")
		flower = Vector2.INF
		game.sound_requested.emit("pickup")
	for enemy: Dictionary in game.combat_targets():
		if enemy.hp > 0 and game.player_foot.distance_to(enemy.position) <= 420 and game.fog.in_sight(enemy.position):
			heal_left -= delta
			if heal_left <= 0:
				heal_left = 25
				flower = game.move_world(game.player_foot, game.facing * 58)
				game.equipment.effects.pulse(flower, "清露药花", Color("#8df9c6"))
			break

func hammer(enemy: Dictionary) -> void:
	if active != "luo-zhu" or enemy.hp <= 0: return
	hammer_end = enemy.position - Vector2(0, 42)
	hammer_left = 0.25
	game.equipment.effects.secondary_damage(enemy, 24, "洛铸飞锤", Color("#ffcd88"), "", "impact-quake")
	if enemy.hp > 0: game.get_node("Bosses").damage_poise(enemy, 20, false)

func describe(objects: Array) -> void:
	if active.is_empty(): return
	game._visible_target(objects, cat.foot, OPTIONS[active][0] + " · 同行", "companion", 32)
	if flower != Vector2.INF: game._visible_target(objects, flower, "清露药花", "flower", 16)

func draw() -> void:
	if active.is_empty(): return
	var canvas: Control = game.world_canvas
	if game.fog.in_sight(cat.foot):
		if active == "cat":
			cat.draw(game)
		else:
			var pos := cat.foot - Vector2(36, 92 + absf(sin(cat.elapsed * 10)) * 4 * int(not cat.direction.is_zero_approx()))
			canvas.draw_ellipse(cat.foot, 22, 6, Color("#15132799"))
			canvas.draw_texture_rect(game.npcs.actors[active].get_node("Body").texture, Rect2(pos, Vector2(72, 96)), false)
		game.draw_field_label(cat.foot + Vector2(0, 20), OPTIONS[active][0] + " · 同行", 15, Color("#96eaca"))
	if flower != Vector2.INF and game.fog.in_sight(flower):
		canvas.draw_circle(flower, 21, Color("#58f3b141"))
		for i in 5: canvas.draw_circle(flower + Vector2.UP.rotated(TAU * i / 5) * 9, 6, Color("#a8ffdb"))
		canvas.draw_circle(flower, 5, Color("#ffdd6c"))
	if hammer_left > 0:
		var pos := hammer_end.lerp(cat.foot - Vector2(0, 72), hammer_left / 0.25)
		canvas.draw_line(pos, pos + Vector2(-14, 23), Color("#c48655"), 5)
		canvas.draw_rect(Rect2(pos - Vector2(13, 7), Vector2(26, 14)), Color("#f8ce82"))
