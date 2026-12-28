extends Control
## Each defeated world boss grants its own reusable spell. Arena replicas never grant cards.
const Ultimate = preload("res://scripts/scenes/fudi_boss_ultimate.gd")
const ART := preload("res://assets/fudi/boss-cards.png")
const COOLDOWN := 18.0
const DAMAGE := 140
const WINDUP := 0.8
const FLIGHT := 0.9

var game
var owned: Array[String] = []
var selected := ""
var cooldown := 0.0
var casting := ""
var origin: Vector2
var target: Vector2
var age := 0.0
var drop := ""
var drop_point: Vector2
var flight_left := 0.0

func _ready() -> void:
	game = get_parent()
	position = game.skills.position + Vector2(game.skills.size.x + 8, 0)
	size = Vector2(172, 75)
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = game.skills.z_index
	mouse_filter = MOUSE_FILTER_IGNORE
	game.world_canvas.draw.connect(_draw_spell)
	game.status_canvas.draw.connect(_draw_drop)
	hide()

func grant(id: String, point: Vector2) -> void:
	if id in owned: return
	owned.append(id)
	owned.sort()
	selected = id
	drop = id
	drop_point = point - Vector2(0, 70)
	flight_left = FLIGHT
	show()
	queue_redraw()
	game.world_canvas.queue_redraw()

func restore(bosses: Dictionary, state: Dictionary) -> void:
	owned.clear()
	for id: String in Ultimate.NAMES:
		if bosses[id].hp == 0: owned.append(id)
	selected = state.get("selected", "")
	if selected.is_empty() and not owned.is_empty(): selected = owned[0]
	cooldown = state.get("cooldown", 0.0)
	visible = not selected.is_empty()
	queue_redraw()

func clear_world() -> void:
	casting = ""
	flight_left = 0.0
	queue_redraw()

func cycle() -> void:
	if owned.size() < 2: return
	selected = owned[(owned.find(selected) + 1) % owned.size()]
	game.sound_requested.emit("ui_scroll")
	game.persistence.request_save()
	queue_redraw()

func cast() -> void:
	if selected.is_empty() or cooldown > 0.0 or game.in_safe_zone() or game.finished or game._paused(): return
	if game._casting() or game.dodge_age < game.Hero.DODGE_DURATION: return
	var aim: Vector2 = game.facing
	if game.mouse_combat:
		var pointer: Vector2 = game.get_local_mouse_position() - game.world_to_screen(game.player_foot)
		if not pointer.is_zero_approx(): aim = pointer.normalized()
	origin = game.player_foot
	target = game.combat.spell_target(aim, Ultimate.REACH, 400)
	casting = selected
	age = -WINDUP
	cooldown = COOLDOWN
	if origin != target: game.facing = origin.direction_to(target)
	game.model.strike("o", game.facing, 0)
	game.sound_requested.emit("cast")
	game.persistence.request_save()
	queue_redraw()
	game.world_canvas.queue_redraw()

func tick(delta: float) -> void:
	if selected.is_empty(): return
	cooldown = maxf(0, cooldown - delta)
	flight_left = maxf(0, flight_left - delta)
	queue_redraw()
	if casting.is_empty(): return
	var before := age
	age += delta
	if before < 0.0 and age >= 0.0:
		_impact()
	if age >= 0.48: casting = ""

func _impact() -> void:
	var bosses: Node = game.get_node("Bosses")
	var hit := false
	for enemy: Dictionary in game.combat_targets():
		if enemy.hp <= 0 or target.distance_to(enemy.position) > Ultimate.RADIUS: continue
		if not bosses.visible_path(target, enemy.position): continue
		game._damage(enemy, DAMAGE, "", target.direction_to(enemy.position), "impact-quake")
		hit = true
	game.sound_requested.emit("slam")
	if hit:
		game.enemy_feedback.strike(target, Vector2.DOWN, 7.5, true, true)
		game._remove_dead()

func _draw_spell() -> void:
	if casting.is_empty(): return
	var t := age * Ultimate.WINDUP / WINDUP if age < 0 else age
	Ultimate.draw(game.world_canvas, casting, origin, target, t, true)

func _frame(id: String) -> Rect2:
	return Rect2((int(id.right(1)) - 1) * 48, 0, 48, 64)

func _draw_drop() -> void:
	if flight_left <= 0.0: return
	var canvas: Node2D = game.status_canvas
	var t := 1.0 - flight_left / FLIGHT
	var pull := smoothstep(0.32, 1.0, t)
	var point := drop_point.lerp(game.player_foot - Vector2(0, 64), pull)
	point.y -= 112.0 * sin(PI * t)
	var extent := (Vector2(48, 64) * (1.9 - 1.65 * pull)).round()
	var glow: Color = Ultimate.COLORS[int(drop.right(1)) - 1]
	canvas.draw_circle(point, extent.y * 0.65, Color(glow, 0.15))
	for i in 10:
		var spark := point + Vector2.from_angle(i * TAU / 10 + t * 4) * extent.y * (0.5 + 0.2 * (i % 2))
		canvas.draw_rect(Rect2(spark.round(), Vector2(5, 5)), glow)
	canvas.draw_texture_rect_region(ART, Rect2((point - extent * 0.5).round(), extent), _frame(drop))

func _draw() -> void:
	if selected.is_empty(): return
	var tint: Color = Ultimate.COLORS[int(selected.right(1)) - 1]
	var frame := Rect2(0, 2, size.x, 73)
	draw_rect(frame, Color("#0d2129f7"))
	draw_rect(frame, Color("#c7a266"), false, 2)
	draw_texture_rect_region(ART, Rect2(5, 6, 48, 64), _frame(selected))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(60, 24), Ultimate.NAMES[selected], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint)
	var label := "安全区" if game.in_safe_zone() else "G 施放"
	if cooldown > 0:
		label = "G   %.1f 秒" % cooldown
		draw_rect(Rect2(60, 69, (size.x - 68) * (1.0 - cooldown / COOLDOWN), 2), tint)
	draw_string(font, Vector2(60, 44), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffe5a8"))
	var switch := "X 切换  %d/%d" % [owned.find(selected) + 1, owned.size()] if owned.size() > 1 else "首领技能卡"
	draw_string(font, Vector2(60, 63), switch, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#c1ddd2"))
