extends Node
## Boss state is separate from weather-adapted guards and lasts only for this round.
const Catalog = preload("res://scripts/scenes/boss_catalog.gd")
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Skills = preload("res://scripts/scenes/boss_skills.gd")
const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const HealthBar = preload("res://scripts/scenes/fudi_boss_health_bar.gd")
const EnemyFeedback = preload("res://scripts/scenes/fudi_enemy_feedback.gd")
const Ultimate = Skills.Ultimate
const ULTIMATE_DAMAGE := 30
const PHASE_DURATION := 0.8
const MARK_TIME := 0.76
const POISE_DAMAGE := {"j": 8, "k": 6, "u": 14, "i": 16, "l": 36, "o": 42, "p": 48}
const STAGGER_TIME := 3.0
const POISE_PROTECTION := 4.0
const INTRO_TIME := 1.1
var seen_bosses: Array[String] = []
var intro: Control
var intro_left := 0.0
var intro_id := ""
var shockwaves: Array[Dictionary] = []
var game: Control
var bosses: Dictionary = {}
var banner: Label
var meter := Control.new()
var second_meter: Control
var second_banner: Label
var second_boss: Dictionary
var focus: Dictionary = {}
var impacts: Array[Dictionary] = []
var casts: Array[Dictionary] = []
var orbs: Array[Vector2] = []
var area := Skills.create_area()

func reset_region_alive(region_id: String) -> void:
	orbs.clear()
	for boss: Dictionary in targets(region_id):
		reset_poise(boss, game.hard_mode)
		if boss.hp < boss.max_hp:
			boss.hp = boss.max_hp
			boss.enraged = false
			boss.position = boss.home
			boss.skill_index = 0
			boss.erase("last_skill")
			boss.ritual_ready = false
			boss.ritual_next = 0
			boss.cooldown = 1.8

func enter_region() -> void:
	# Cancel warnings during travel; returning always leaves time to react.
	intro_left = 0.0
	if not game.arena.active: intro.hide()
	shockwaves.clear()
	casts.clear()
	orbs.clear()
	for boss: Dictionary in impacts:
		HealthBar.clear(boss)
	impacts.clear()
	for boss: Dictionary in bosses.values():
		boss.windup = 0.0
		boss.erase("hunt_left")
		boss.erase("shadow_bite")
		boss.erase("ritual")
		boss.erase("ultimate")
		boss.erase("follow_up")
		boss.ritual_next = 0
		boss.ritual_ready = false
		boss.ultimate_in = 1
		boss.flash = 0.0
		boss.phase_left = 0.0
		EnemyFeedback.reset_boss(boss)
		boss.cooldown = maxf(1.8, float(boss.cooldown))
	refresh()

func play_visible() -> Dictionary:
	if game == null or game._paused() or game.finished: return {}
	var visible: Array = []
	var warnings: Array = []
	var visible_orbs: Array = []
	for point: Vector2 in orbs:
		game._visible_target(visible_orbs, point, "金色光球", "orb", 15)
	for boss: Dictionary in targets(game.region):
		if not game.fog.in_sight(boss.position): continue
		var config: Dictionary = Catalog.DEFINITIONS[boss.id]
		var point: Vector2 = game.world_to_screen(boss.position)
		if game.ARENA.has_point(point): visible.append({"title":str(config.name),"x":point.x,"y":point.y,"kind":"boss"})
		if float(boss.windup) > 0 and game.fog.in_sight(boss.target):
			var bounds := Skills.bounds(boss)
			var clipped: Rect2 = game.ARENA.intersection(Rect2(game.world_to_screen(bounds.position),bounds.size*game.WORLD_ZOOM))
			if clipped.has_area(): warnings.append({"appearance":"红色%s攻击预警" % Skills.SHAPE_NAMES[Skills.current(boss).shape],"visible_bounds":{"x":clipped.position.x,"y":clipped.position.y,"width":clipped.size.x,"height":clipped.size.y}})
	return {"visible_bosses":visible,"visible_warnings":warnings,"visible_orbs":visible_orbs}

static func spawn(id: String, hard_mode: bool) -> Dictionary:
	var config: Dictionary = Catalog.DEFINITIONS[id]
	var home: Vector2 = config.point * Maps.MAPS[config.region].size
	var hp := Catalog.max_health(id, hard_mode)
	var boss := {"id": id, "position": home, "home": home, "hp": hp, "max_hp": hp, "enraged": false, "phase_left": 0.0,
		"hit_radius": 42.0, "hit_height": 45.0, "flash": 0.0, "cooldown": 1.8, "windup": 0.0, "target": home, "paid": false, "skill_index": 0, "ultimate_in": 1, "ritual_next": 0, "ritual_ready": false}
	reset_poise(boss, hard_mode)
	return boss

static func reset_poise(boss: Dictionary, hard_mode: bool) -> void:
	var region: String = Catalog.DEFINITIONS[boss.id].region
	var base := 180 if boss.id in ["H07", "H08"] else (120 if region in Maps.INNER_RING else 150)
	boss.max_poise = ceili(base * 1.2) if hard_mode else base
	boss.poise = boss.max_poise
	boss.stagger_left = 0.0
	boss.poise_immune = 0.0

func new_boss(id: String, home: Vector2) -> Dictionary:
	var boss := spawn(id, game.hard_mode)
	boss.home = home
	boss.position = home
	boss.target = home
	EnemyFeedback.reset_boss(boss)
	return boss

func damage_poise(boss: Dictionary, amount: int, allow_hammer := true) -> bool:
	if not boss.has("poise") or boss.hp <= 0 or boss.stagger_left > 0 or boss.poise_immune > 0: return false
	boss.poise = maxi(0, boss.poise - amount)
	if boss.poise > 0: return false
	boss.stagger_left = STAGGER_TIME
	game.equipment.effects.break_poise()
	boss.windup = 0.0
	boss.attack_pose = 0.0
	boss.walking = false
	boss.erase("hunt_left")
	boss.erase("shadow_bite")
	boss.erase("ultimate")
	boss.erase("ritual")
	boss.erase("follow_up")
	for side: int in [-1, 1]:
		orbs.append(game.move_world(boss.position, Vector2(side * 52, 24)))
	game.enemy_feedback.strike(boss.position, Vector2.DOWN, 9.0, false, true)
	game.sound_requested.emit("poise_break")
	_shockwave(boss.position, false)
	if allow_hammer: game.companion.hammer(boss)
	return true

func _collect_orbs() -> void:
	for i in range(orbs.size() - 1, -1, -1):
		if game.player_foot.distance_to(orbs[i]) > 32: continue
		game.health = mini(100, game.health + 15)
		game.mana = minf(game.MAX_MANA, game.mana + 20)
		game.equipment.effects.pulse(orbs[i], "气血回流", Color("#ffeab1"), "status-heal")
		game.sound_requested.emit("pickup")
		orbs.remove_at(i)

func _ready() -> void:
	game = get_parent()
	for id: String in Catalog.DEFINITIONS:
		bosses[id] = spawn(id, game.hard_mode)
		EnemyFeedback.reset_boss(bosses[id])
	game.world_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.world_canvas.add_child(area)
	game.world_canvas.draw.connect(draw_world)
	game.minimap.draw.connect(draw_minimap)
	meter.position = Vector2(380, 26)
	meter.size = Vector2(520, 58)
	meter.z_index = 4
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.draw.connect(_draw_meter)
	game.world_view.add_child(meter)
	banner = UI.label("", 14, Color("#ffe2ad"))
	banner.add_theme_constant_override("outline_size", 4)
	banner.position = Vector2(14, 2)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(banner)
	if game.arena.active:
		second_meter = Control.new()
		second_meter.position = meter.position + Vector2(0, 74)
		second_meter.size = meter.size
		second_meter.z_index = meter.z_index
		second_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		second_meter.draw.connect(func() -> void: HealthBar.draw_meter(second_meter, second_boss))
		game.world_view.add_child(second_meter)
		second_banner = banner.duplicate()
		second_meter.add_child(second_banner)
	else:
		intro = Control.new()
		intro.position = Vector2(420, 94)
		intro.size = Vector2(440, 72)
		intro.z_index = 6
		intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		intro.draw.connect(_draw_intro)
		intro.hide()
		game.world_view.add_child(intro)
		game.tools.atlas.set_meta("boss_provider", summary)
	refresh()

func targets(region: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: String in bosses:
		if (game.arena.active or (game.boss_room.id == id and game.region == region)) and int(bosses[id].hp) > 0:
			result.append(bosses[id])
	return result

func remaining() -> int:
	var count := 0
	for boss: Dictionary in bosses.values():
		if int(boss.hp) > 0:
			count += 1
	return count

func collect_defeated() -> void:
	for id: String in bosses:
		var boss: Dictionary = bosses[id]
		if int(boss.hp) > 0 or boss.paid:
			continue
		boss.paid = true
		boss.windup = 0.0
		boss.erase("hunt_left")
		boss.erase("shadow_bite")
		boss.erase("ritual")
		boss.erase("ultimate")
		boss.erase("follow_up")
		for i in range(casts.size()-1,-1,-1):
			if casts[i].boss_id == id: casts.remove_at(i)
		if game.arena.active: continue
		game.boss_cards.grant(id, boss.position)
		var config: Dictionary = Catalog.DEFINITIONS[id]
		if config.region == game.region:
			skip_intro()
			_shockwave(boss.position, true)
			game.rewards.announce("击败首领 · 获得%s卡" % Ultimate.NAMES[id], config.name)
		var drops: Array = game.boss_room.pickups if game.boss_room.id == id else game.states[config.region].pickups
		game.persistence.request_save()
		for i in range(int(config.count)):
			drops.append({"item": config.drop, "position": boss.position, "boss_drop": true})
		if game.hard_mode:
			drops.append({"item": "crystal", "position": boss.position, "boss_drop": true})
	refresh()

func summary(region: String) -> String:
	var lines: Array[String] = []
	for id: String in bosses:
		var config: Dictionary = Catalog.DEFINITIONS[id]
		if config.region != region:
			continue
		var boss: Dictionary = bosses[id]
		var gate: Vector2 = config.point * Maps.MAPS[region].size
		lines.append("%s · %s · 入口%d,%d 按 E · 掉落%s×%d" % [config.name, "已击败" if int(boss.hp) <= 0 else "生命%d/%d" % [boss.hp, boss.max_hp], int(gate.x), int(gate.y), Items.ITEMS[config.drop].name, config.count])
		if game.hard_mode: lines[-1] += " + 1 灵晶"
		if boss.hp > 0:
			lines.append("%s · %s，移速 +12%%，冷却 -15%%" % [Catalog.PHASE_TITLES[id], "已激活" if boss.enraged else "半血激活"])
		for skill: Dictionary in Skills.MOVES[id] + Skills.Rituals.MOVES:
			lines.append("  %s · %.2f秒预警 · 伤害%d · %s" % [skill.name,skill.windup,skill.damage,skill.hint])
		for i: int in Skills.CHAINS[id]:
			var second: int = Skills.CHAINS[id][i]
			var next_move: Dictionary = Skills.INVERTED_TIDE if id == "H07" and second == 0 else Skills.MOVES[id][second]
			lines.append("  半血连携 · %s → %s · 间隔缩短45%%" % [Skills.MOVES[id][i].name, next_move.name])
		lines.append("  半血绝技 · %s · %.1f秒预警 · 伤害%d · 离开锁定圈" % [Ultimate.NAMES[id], Ultimate.WINDUP, ULTIMATE_DAMAGE])
		if id == "H07":
			var tide := Skills.INVERTED_TIDE
			lines.append("  真身 · %s取代逆潮环 · %.2f秒预警 · 伤害%d · %s" % [tide.name, tide.windup, tide.damage, tide.hint])
			lines.append("  海眼改为纵列，镜潮十字转过45°。")
		if id == "H08":
			lines.append("  夜间或半血后，受伤会留下猎印。闪避或完全吸收可免。")
			lines.append("  猎印追咬 · 1.10秒预警 · 伤害12 · 狼影现身后移开")
	return "本区暂无首领" if lines.is_empty() else "\n".join(lines)

func _first_sight(boss: Dictionary) -> void:
	if game.arena.active or boss.id in seen_bosses: return
	if game.player_foot.distance_to(boss.position) > Catalog.SIGHT_RANGE: return
	if not game.visible_world().has_point(boss.position) or not game.fog.in_sight(boss.position): return
	seen_bosses.append(boss.id)
	intro_id = boss.id
	intro_left = INTRO_TIME
	intro.show()
	intro.queue_redraw()
	game.sound_requested.emit("chime")
	game.persistence.request_save()

func skip_intro() -> void:
	if intro_left <= 0.16: return
	intro_left = 0.16
	game.intro_pan = Vector2.ZERO
	game._apply_kick()

func intro_offset() -> Vector2:
	if intro_left <= 0.16: return Vector2.ZERO
	var amount := smoothstep(0.0, 0.30, INTRO_TIME - intro_left) * smoothstep(0.16, 0.54, intro_left)
	return game.player_foot.direction_to(bosses[intro_id].position) * (44.0 * amount)

func tick_effects(delta: float) -> void:
	if intro_left > 0.0:
		intro_left = maxf(0.0, intro_left - delta)
		intro.visible = intro_left > 0.0 and not game.finished
		intro.queue_redraw()
	for i in range(shockwaves.size() - 1, -1, -1):
		shockwaves[i].age += delta
		if shockwaves[i].age >= shockwaves[i].duration:
			shockwaves.remove_at(i)

func _draw_intro() -> void:
	var reveal := minf(smoothstep(0.0, 0.14, INTRO_TIME - intro_left), smoothstep(0.0, 0.16, intro_left))
	var half := roundf(202 * reveal)
	var ink := Color("#101e25ed")
	var gold := Color("#efc880")
	# Tapered brush edges, with narrow rollers moving outwards from the centre.
	for i in 15:
		var edge := half * (0.83 + 0.012 * ((i * 7) % 11))
		intro.draw_rect(Rect2(220 - edge, 6 + i * 4, edge * 2, 4), ink)
	for side in [-1, 1]:
		var x: float = 220 + side * half
		intro.draw_rect(Rect2(x - 3, 1, 6, 70), Color("#673a28"))
		intro.draw_rect(Rect2(x - 1, 3, 2, 66), gold)
		for y in [3, 65]:
			intro.draw_rect(Rect2(x - 6, y, 12, 4), gold)
			intro.draw_line(Vector2(220, y + 2), Vector2(x, y + 2), Color("#bd9558"), 2.0)
	if reveal < 0.8: return
	var font := ThemeDB.fallback_font
	Skills.draw_sigil(intro, intro_id, Rect2(61, 12, 48, 48))
	intro.draw_string(font, Vector2(118, 43), Catalog.EPITHETS[intro_id], HORIZONTAL_ALIGNMENT_CENTER, 88, 17, gold)
	intro.draw_rect(Rect2(216, 22, 2, 28), Color("#af8654"))
	intro.draw_string(font, Vector2(228, 45), Catalog.DEFINITIONS[intro_id].name, HORIZONTAL_ALIGNMENT_CENTER, 156, 25, Color("#fff1cd"))

func _shockwave(point: Vector2, finisher: bool) -> void:
	game.combat.trigger_slow(0.35 if finisher else 0.12, 0.20 if finisher else 0.25)
	shockwaves.append({"point": point, "age": 0.0, "duration": 0.56 if finisher else 0.36,
		"radius": 270.0 if finisher else 185.0, "finisher": finisher})
	game.world_canvas.queue_redraw()

func _draw_wave(canvas: Control, wave: Dictionary) -> void:
	var t: float = wave.age / wave.duration
	var radius: float = wave.radius * (1.0 - pow(1.0 - t, 3.0))
	var gold := Color("#ffdc83", 1.0 - t * t)
	var edge := Color("#161a29" if wave.finisher else "#c87330", 0.72 * (1.0 - t))
	var point: Vector2 = wave.point
	canvas.draw_circle(point, radius, edge, false, 20.0 * (1.0 - t))
	canvas.draw_circle(point, radius, gold, false, 5.0 - t * 4.0)
	for i in 16:
		var angle := TAU * i / 16 + t * 0.32
		var ray := Vector2.from_angle(angle)
		var length := float(12 + i * 17 % 36) * (1.0 - t)
		var tip := point + ray * (radius + length)
		canvas.draw_line(point + ray * (radius - length), tip, edge, 7.0)
		canvas.draw_line(point + ray * radius, tip, gold, 3.0)
		canvas.draw_arc(point, radius * 0.83, angle, angle + 0.23, 6, gold, 2.0)

func _process(_delta: float) -> void:
	if game.is_processing() and not game._paused():
		tick(game.combat.enemy_step)
	refresh()

func record_hit(boss: Dictionary, before: int) -> void:
	HealthBar.hit(boss, before)
	impacts.erase(boss)
	impacts.append(boss)
	if boss.has("art") or boss.hp <= 0 or boss.enraged or boss.hp * 2 > boss.max_hp: return
	boss.enraged = true
	game.sound_requested.emit("boss_phase")
	boss.phase_left = PHASE_DURATION
	boss.cooldown = minf(boss.cooldown, 0.8)
	if boss.id == "H07":
		# Never change a live warning into a different hitbox.
		boss.windup = 0.0
		boss.attack_pose = 0.0
		boss.erase("ritual")
		boss.ritual_ready = false
		boss.skill_index = 0
		boss.erase("last_skill")
		boss.cooldown = PHASE_DURATION
	game.enemy_feedback.strike(boss.position, Vector2.DOWN, 7.0)
	game.rewards.announce(Catalog.DEFINITIONS[boss.id].name, Catalog.PHASE_TITLES[boss.id])

func _night_hunt(boss: Dictionary) -> bool:
	var hour: float = game.get_node("Weather").hour()
	return boss.enraged or hour >= 19 or hour < 6

func begin_move(boss: Dictionary, index: int) -> void:
	boss.skill_index = index
	Skills.lock(boss, game.player_foot)
	boss.windup = Skills.current(boss).windup

func _release(boss: Dictionary, skill: Dictionary) -> void:
	# Each locked cast resolves once, even across overlapping zones.
	var ultimate := boss.has("ultimate")
	casts.append({"boss_id":boss.id,"skill":skill,"target":boss.target,"origin":boss.cast_origin,"direction":boss.direction,"zones":boss.zones.duplicate(),"life":VFX.LIFETIME})
	var damage := 0
	if Skills.hits(boss, game.player_foot):
		damage = game.take_enemy_hit(int(skill.damage), Skills.HIT_AILMENTS.get(boss.id, ""), boss.cast_origin.direction_to(game.player_foot))
	if boss.get("shadow_bite", false):
		boss.erase("shadow_bite")
		return
	boss.attack_pose = EnemyFeedback.BOSS_RELEASE
	boss.cooldown = skill.cooldown * (0.85 if boss.enraged else 1.0)
	if ultimate:
		boss.erase("ultimate")
		boss.ultimate_in = 5
		game.sound_requested.emit("slam")
		return
	if boss.enraged: boss.ultimate_in -= 1
	boss.last_skill = boss.skill_index
	if boss.has("ritual"):
		boss.erase("ritual")
		boss.ritual_ready = false
		boss.ritual_next = (boss.ritual_next + 1) % Skills.Rituals.MOVES.size()
		game.sound_requested.emit("slam")
		return
	boss.ritual_ready = true
	if boss.has("follow_up"):
		boss.erase("follow_up")
	elif boss.enraged and boss.ultimate_in > 0 and Skills.CHAINS[boss.id].has(boss.skill_index):
		boss.follow_up = Skills.CHAINS[boss.id][boss.skill_index]
		boss.cooldown *= 0.55
	if boss.id != "H08": return
	if skill.shape == "line":
		boss.position = game.move_world(boss.position, boss.direction * (240.0 * Skills.RANGE_SCALE))
	if damage > 0 and game.health > 0 and _night_hunt(boss):
		boss["hunt_left"] = MARK_TIME

func tick(delta: float) -> void:
	if game._paused() or delta <= 0: return
	# Keep the last hit visible after a defeated boss leaves the combat targets.
	for i in range(impacts.size() - 1, -1, -1):
		if HealthBar.tick(impacts[i], delta):
			impacts.remove_at(i)
	if game.finished: return
	if game.health > 0: _collect_orbs()
	for i in range(casts.size()-1,-1,-1):
		casts[i].life -= delta
		if float(casts[i].life) <= 0: casts.remove_at(i)
	for boss: Dictionary in targets(game.region):
		var config: Dictionary = Catalog.DEFINITIONS[boss.id]
		_first_sight(boss)
		var skill := Skills.current(boss)
		var slow: float = game.equipment.effects.enemy_speed_scale(boss) if game.equipment != null else 1.0
		var speed := float(config.speed) * slow * (1.12 if boss.enraged else 1.0)
		boss.phase_left = maxf(0.0, boss.phase_left - delta)
		boss.flash = maxf(0, float(boss.flash) - delta)
		boss.attack_pose = maxf(0, float(boss.attack_pose) - delta)
		boss.walking = false
		if boss.stagger_left > 0:
			boss.stagger_left -= delta
			if boss.stagger_left <= 0:
				boss.poise = boss.max_poise
				boss.poise_immune = maxf(0, POISE_PROTECTION + boss.stagger_left)
				boss.stagger_left = 0.0
			continue
		boss.poise_immune = maxf(0, boss.poise_immune - delta)
		var offset: Vector2 = game.player_foot - boss.position
		if float(boss.windup) > 0:
			boss.windup = maxf(0, float(boss.windup) - delta)
			if float(boss.windup) == 0:
				_release(boss, skill)
			continue
		boss.cooldown = maxf(0, float(boss.cooldown) - delta)
		if boss.has("hunt_left"):
			boss.hunt_left -= delta
			if boss.hunt_left > 0: continue
			boss.erase("hunt_left")
			if offset.length() <= Skills.SHADOW_BITE.reach and visible_path(boss.position, game.player_foot):
				boss["shadow_bite"] = true
				Skills.lock(boss, game.player_foot)
				boss.windup = Skills.SHADOW_BITE.windup
				continue
		if boss.cooldown <= 0 and offset.length() <= Ultimate.REACH and visible_path(boss.position, game.player_foot):
			if boss.enraged and boss.ultimate_in == 0:
				boss.ultimate = {"name": Ultimate.NAMES[boss.id], "fx": "ultimate", "shape": "circle", "reach": Ultimate.REACH,
					"radius": Ultimate.RADIUS, "damage": ULTIMATE_DAMAGE, "windup": Ultimate.WINDUP, "cooldown": 4.8, "hint": "离开锁定圈"}
				Skills.lock(boss, game.player_foot)
				boss.windup = Ultimate.WINDUP
				game.companion.warn_ultimate()
				continue
			# Keep the opener, half-health ultimate and chained follow-up ahead of the room rotation.
			if not game.arena.active and game.boss_room.active and boss.ritual_ready and not boss.has("follow_up"):
				var ritual: Dictionary = Skills.Rituals.MOVES[boss.ritual_next]
				if offset.length() <= ritual.reach:
					boss.ritual = ritual
					var pose: int = ritual.pose
					if boss.last_skill == pose: pose = (pose + 1) % 5
					begin_move(boss, pose)
					game.sound_requested.emit("cast")
					continue
			var index := Skills.choose(boss, offset.length())
			if index >= 0:
				begin_move(boss, index)
				continue
		if offset.length() > 65:
			EnemyFeedback.step_boss(boss, game.move_world(boss.position, offset.normalized() * minf(speed * delta, offset.length() - 65)))
	if game.health <= 0:
		game._end_round(false)
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func visible_path(start: Vector2, end: Vector2) -> bool:
	if game.arena.active or game.boss_room.active: return true
	var steps := maxi(1, ceili(start.distance_to(end) / 16.0))
	for i in range(steps + 1):
		if not Maps.walkable(game.region, start.lerp(end, float(i) / steps), 0):
			return false
	return true

func refresh() -> void:
	focus = {}
	if game.arena.active:
		var fighters := targets(game.region)
		if not fighters.is_empty(): focus = fighters[0]
		second_meter.visible = fighters.size() == 2
		if second_meter.visible:
			second_boss = fighters[1]
			second_banner.text = _caption(second_boss)
			second_meter.queue_redraw()
	elif not impacts.is_empty() and not game.in_safe_zone():
		focus = impacts.back()
	elif game.boss_room.active:
		var boss: Dictionary = bosses[game.boss_room.id]
		if boss.hp > 0: focus = boss
	elif not game.in_safe_zone():
		var active := targets(game.region)
		var chests := game.get_node_or_null("Chests")
		if chests != null:
			for chest: Dictionary in chests.regions[game.region]:
				if chest.state == "guarding" and chest.boss.hp > 0:
					active.append(chest.boss)
		var nearest := Catalog.SIGHT_RANGE
		for boss: Dictionary in active:
			var distance: float = game.player_foot.distance_to(boss.position)
			if distance <= nearest and game.visible_world().has_point(boss.position) and game.fog.in_sight(boss.position):
				focus = boss
				nearest = distance
	meter.visible = not focus.is_empty()
	if not meter.visible: return
	banner.text = _caption(focus)
	meter.queue_redraw()

func _caption(boss: Dictionary) -> String:
	var text := ("守箱 · " if boss.has("art") else "") + str(Catalog.DEFINITIONS[boss.id].name)
	if boss.id == "H08" and not boss.has("art"):
		if boss.has("hunt_left"): text += " · 猎印缠身，准备移开"
		elif _night_hunt(boss): text += " · 蚀月" if boss.enraged else " · 夜猎"
	elif boss.get("enraged", false):
		text += " · 真身" if boss.id == "H07" else " · 怒"
	if boss.get("stagger_left", 0.0) > 0 and boss.hp > 0:
		text += " · 破防 · 伤×1.5  %.1f 秒" % boss.stagger_left
	elif boss.windup > 0 and boss.hp > 0:
		var skill := Skills.current(boss)
		text += "   %.1f 秒后 %s · %s" % [boss.windup, skill.name, skill.hint]
	elif boss.has("follow_up") and boss.hp > 0:
		text += " · 连携将至 · " + str(Skills.regular(boss, boss.follow_up).name)
	return text

func _draw_meter() -> void:
	HealthBar.draw_meter(meter, focus)

func head_bar(boss: Dictionary) -> Rect2:
	var top: Vector2 = boss.position - Vector2(68, EnemyFeedback.BOSS_HEIGHT[boss.id] * EnemyFeedback.BOSS_SCALE + 16)
	if game.arena.active: top.y = maxf(top.y, 236 if second_meter.visible else 125)
	return Rect2(top, Vector2(136, 8))

func draw_world() -> void:
	var canvas: Control = game.world_canvas
	for point: Vector2 in orbs:
		var center := point - Vector2(0, 12 + 3 * sin(game.loot_glint_time * 4))
		canvas.draw_circle(center, 15, Color("#ffe58c55"))
		canvas.draw_circle(center, 9, Color("#e8b758"))
		canvas.draw_circle(center, 6, Color("#fffcdf"))
		VFX.draw(canvas, "loot-glint", center, game.loot_glint_time, Vector2.ONE, 0, Color.WHITE, true)
	var active := not casts.is_empty()
	for boss: Dictionary in targets(game.region):
		EnemyFeedback.draw_boss_shadow(canvas, boss, game.player_foot, game.loot_glint_time, game.field_sun())
		var config: Dictionary = Catalog.DEFINITIONS[boss.id]
		var color := Color(config.color)
		var point: Vector2 = boss.position
		if boss.has("hunt_left"):
			var foot: Vector2 = game.player_foot
			var radius: float = 42.0 + 24.0 * boss.hunt_left / MARK_TIME
			canvas.draw_arc(foot, radius, -PI/2, -PI/2 + TAU * (1.0 - boss.hunt_left / MARK_TIME), 40, color, 4.0)
			Skills.draw_sigil(canvas, boss.id, Rect2(foot + Vector2(-22, 8), Vector2(44, 44)))
		if float(boss.windup) > 0:
			active = true
			Skills.draw_warning(canvas, boss, area)
		EnemyFeedback.draw_boss(canvas, boss, game.player_foot, game.loot_glint_time)
		if boss.phase_left > 0.0:
			var age := 1.0 - float(boss.phase_left) / PHASE_DURATION
			var center := point - Vector2(0, 72)
			var pulse := sin(PI * age)
			var size := Vector2.ONE * (48 + pulse * 28)
			if boss.id == "H07":
				for side: int in [-1, 1]:
					var wave := point + Vector2(side * (46 + 130 * age), -36 - 52 * pulse)
					VFX.draw(canvas, "H07-tide", wave, age * VFX.LIFETIME, Vector2(2, 2), side * PI * 0.5)
			canvas.draw_circle(center, 38 + age * 65, Color(color, 1.0 - age), false, 5)
			canvas.draw_circle(center, size.x * 0.5, Color("#201a29", pulse * 0.85))
			Skills.draw_sigil(canvas, boss.id, Rect2(center - size * 0.5, size), Color(Color.WHITE, pulse))
		var bar := head_bar(boss)
		HealthBar.draw(canvas, bar, boss, color)
		if not game.arena.active or not second_meter.visible:
			game.draw_field_label(bar.position + Vector2(68, -9), config.name, 18, color)
	for wave: Dictionary in shockwaves: _draw_wave(canvas, wave)
	for cast: Dictionary in casts:
		Skills.draw_cast(canvas, cast, area)
	area.visible = active

func draw_minimap() -> void:
	for boss: Dictionary in targets(game.region):
		game.minimap.mark(boss.position, game.minimap.Icon.BOSS)
