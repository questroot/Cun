extends "res://scripts/scenes/fudi.gd"
## Only this instance owns the arena's combat state. There is no save node here.

class ArenaClimate extends "res://scripts/scenes/fudi_weather.gd":
	func _ready() -> void:
		game = get_parent()
		climates[game.region] = "clear"
		add_child(clouds)

const FLOOR := Rect2(320, 315, 960, 365)
const LANTERN := preload("res://assets/fudi/lantern.png")
var host
var challenge: String
var elapsed := 0.0
var wave := 0
var bosses: Bosses
var pause_panel: PanelContainer
var resume_button: Button
var retire_button: Button
var clock: Label

func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = MOUSE_FILTER_IGNORE
	var source = host.game
	mouse_combat = source.mouse_combat
	smooth_graphics = source.smooth_graphics
	hard_mode = source.hard_mode
	hints_seen = Hint.STOVE | Hint.EQUIPMENT | Hint.ARTS | Hint.EVADE
	for key: String in source.cooldowns: cooldowns[key] = 0.0
	charms.equipped.assign(source.charms.equipped)
	sound_requested.connect(source.sound_requested.emit)
	arena.active = true
	add_child(arena)
	_build_world_view()
	ground.hide()
	fog.hide()
	_build_hud()
	skills.order = source.skills.order
	minimap.hide()
	hud_actions.hide()
	for button: Button in potion_buttons.values(): button.hide()
	_build_clock()
	# Do not initialize routes, maps or ecology for this scene.
	routes.free()
	field_events.free()
	var weather := ArenaClimate.new()
	weather.name = "Weather"
	add_child(weather)
	add_child(world_events)
	add_child(companion)
	add_child(camp_games)
	interiors.game = self
	add_child(interiors)
	interiors.remove_from_group("cun_play_visible")
	supplies = Supplies.new()
	add_child(supplies)
	equipment = Equipment.new()
	equipment.equipped = source.equipment.equipped.duplicate()
	equipment.gems.sockets = source.equipment.gems.sockets.duplicate()
	equipment.outfit_dye = source.equipment.outfit_dye
	add_child(equipment)
	equipment.set_process_input(false)
	equipment.hide()
	model.arena_dye = source.model.arena_dye
	equipment.sync_appearance()
	bosses = Bosses.new()
	bosses.name = "Bosses"
	add_child(bosses)
	world_canvas.draw.connect(equipment.effects.draw_ailments)
	world_canvas.draw.connect(enemy_feedback.draw.bind(world_canvas))
	_next_wave()

func _build_clock() -> void:
	clock = UI.label("", 23, Color("#ffdf96"))
	clock.position = Vector2(1040, 78)
	clock.z_index = 5
	add_child(clock)
	var button := UI.button("暂停 / 退赛    Esc", _toggle_pause)
	button.position = Vector2(1030, 22)
	button.custom_minimum_size.x = 200
	button.focus_mode = FOCUS_NONE
	add_child(button)
	pause_panel = PanelContainer.new()
	pause_panel.position = Vector2(460, 257)
	pause_panel.custom_minimum_size = Vector2(360, 202)
	pause_panel.add_theme_stylebox_override("panel", UI.panel())
	pause_panel.z_index = 10
	pause_panel.hide()
	add_child(pause_panel)
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	pause_panel.add_child(row)
	row.add_child(UI.label("演武暂停   ·   计时已停止", 21, Color("#ffdf96")))
	resume_button = UI.button("继续挑战    Esc", _toggle_pause)
	retire_button = UI.button("放弃挑战，返回碑前", _end_round.bind(false))
	row.add_child(resume_button)
	row.add_child(retire_button)

func _toggle_pause() -> void:
	pause_panel.visible = not pause_panel.visible
	if pause_panel.visible: resume_button.grab_focus()

func control(key: int) -> void:
	if finished: return
	if key == KEY_ESCAPE:
		_toggle_pause()
	elif not _paused():
		if key == KEY_SPACE: _dodge()
		if ATTACK_KEYS.has(key) or (mouse_combat and combat.MOUSE_KEYS.has(key)): combat.skill_key(key)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton: super._unhandled_input(event)

func _paused() -> bool:
	return pause_panel.visible

func _next_wave() -> void:
	rewards.clear(model)
	if wave > 0:
		health = mini(100, health + 50)
		mana = MAX_MANA
		projectiles.clear()
		effects.clear()
		equipment.effects.clear_transients()
		enemy_feedback.clear()
		player_ailments.clear()
		model.reset_strike()
		_clear_combo()
		rewards.announce("连战补给", "回复 50 生命和全部法力")
	player_foot = Vector2(590, 500)
	model.position = player_foot
	facing = Vector2.RIGHT
	var ids: Array = host.members(challenge)
	if challenge == host.RUSH: ids = [ids[wave]]
	wave += 1
	bosses.bosses.clear()
	for i in ids.size():
		var home := Vector2(975, 500) if ids.size() == 1 else Vector2(855 + i * 316, 462 + i * 126)
		bosses.bosses[ids[i]] = bosses.new_boss(ids[i], home)
	bosses.enter_region()
	_refresh_ui()

func combat_targets() -> Array[Dictionary]:
	return bosses.targets(region)

func _remove_dead() -> void:
	bosses.collect_defeated()

func _process(delta: float) -> void:
	if finished or _paused(): return
	elapsed += delta
	super._process(delta)
	if finished or bosses.remaining() > 0: return
	if challenge == host.RUSH and wave < Bosses.Catalog.DEFINITIONS.size():
		_next_wave()
	else:
		_end_round(true)

func _end_round(won: bool, _restoring := false) -> void:
	finished = true
	sound_requested.emit("victory" if won else "defeat")
	host.finish.call_deferred(won)

func move_world(origin: Vector2, displacement: Vector2, _slide := false) -> Vector2:
	return (origin + displacement).clamp(FLOOR.position, FLOOR.end)

func _update_camera(_delta := 0.0) -> void:
	_apply_kick()

func _refresh_ui() -> void:
	super._refresh_ui()
	status.text = "演武  ·  " + host.title(challenge)
	bag.text = "第 %d / 8 战   ·   %s" % [wave, host.title(bosses.bosses.keys()[0])] if challenge == host.RUSH else "幻影试炼  /  禁用补给"
	clock.text = "%.2f 秒    %s" % [elapsed, host.rank(challenge, maxf(elapsed, 0.01))]
	hint.text = "WASD 移动  ·  Esc 暂停"

func play_visible() -> Dictionary:
	if _paused() or finished: return {"location":status.text, "world_occluded":true}
	var point := world_to_screen(player_foot)
	var targets := []
	if charms.mirror_left > 0: _visible_target(targets, charms.mirror_foot, "镜影", "mirror", 32)
	return {"location": status.text, "controls": hint.text + " · " + skills.text,
		"world_view":{"x":ARENA.position.x,"y":ARENA.position.y,"width":ARENA.size.x,"height":ARENA.size.y},
		"player_screen":{"x":point.x,"y":point.y}, "objects":targets, "boss_view":bosses.play_visible()}

func _draw_world() -> void:
	var canvas := world_canvas
	var center := FLOOR.get_center()
	canvas.draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE).grow(30), Color("#142330"))
	for i in 15:
		var x := i * 120
		canvas.draw_rect(Rect2(x, 47, 14, 125), Color("#293647"))
		canvas.draw_rect(Rect2(x - 4, 42, 22, 9), Color("#9f7759"))
	canvas.draw_rect(Rect2(0, 66, VIEW_SIZE.x, 6), Color("#5a4141"))
	canvas.draw_rect(Rect2(0, 106, VIEW_SIZE.x, 6), Color("#5a4141"))
	for x in [178, 1422]:
		for y in [241, 587]:
			var lamp := Vector2(x, y)
			for r in [100, 67, 44]: canvas.draw_circle(lamp, r, Color("#ffc67b10"))
			canvas.draw_texture_rect(LANTERN, Rect2(lamp - Vector2(64, 72), Vector2(128, 192)), false)
	canvas.draw_rect(FLOOR.grow(49), Color("#17232e"))
	canvas.draw_rect(FLOOR.grow(40), Color("#364756"))
	for row in 6:
		for col in 13:
			canvas.draw_rect(Rect2(280 + col * 80, 275 + row * 74, 78, 72), Color("#3b4e5d") if (row + col) % 2 else Color("#3a4a59"))
	var gold := Color("#e6c487a0")
	for inset in [-26, -18, 0]:
		canvas.draw_rect(FLOOR.grow(-inset), gold, false, 2)
	canvas.draw_set_transform(center, 0, Vector2(1, 0.52))
	for radius in [125, 140, 305, 325]:
		canvas.draw_arc(Vector2.ZERO, radius, 0, TAU, 128, Color("#e6c48768"), 3)
	for i in 32:
		var angle := i * TAU / 32
		var radial := Vector2.from_angle(angle)
		canvas.draw_line(radial * (265 if i % 4 == 0 else 290), radial * 315, gold, 5)
	canvas.draw_set_transform(Vector2.ZERO)
	draw_field_label(center + Vector2(0, 28), "武", 74, Color("#d9b17263"))
	enemy_feedback.draw_stains(canvas)
	canvas.draw_set_transform(player_foot, 0, Vector2(1.0, 0.36))
	canvas.draw_circle(Vector2.ZERO, 31, Color("#101f2880"))
	canvas.draw_set_transform(Vector2.ZERO)
	charms.draw_mirror(self)
	_draw_combat()
