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
const PHASE_DURATION := 0.8
const MARK_TIME := 0.76
var game: Control
var bosses: Dictionary = {}
var banner: Label
var meter := Control.new()
var focus: Dictionary = {}
var impacts: Array[Dictionary] = []
var casts: Array[Dictionary] = []
var area := Skills.create_area()

func reset_region_alive(region_id: String) -> void:
	for boss: Dictionary in targets(region_id):
		if boss.hp < boss.max_hp:
			boss.hp = boss.max_hp
			boss.enraged = false
			boss.position = boss.home
			boss.skill_index = 0
			boss.cooldown = 1.8

func enter_region() -> void:
	# Cancel warnings during travel; returning always leaves time to react.
	casts.clear()
	for boss: Dictionary in impacts:
		HealthBar.clear(boss)
	impacts.clear()
	for boss: Dictionary in bosses.values():
		boss.windup = 0.0
		boss.erase("hunt_left")
		boss.erase("shadow_bite")
		boss.flash = 0.0
		boss.phase_left = 0.0
		EnemyFeedback.reset_boss(boss)
		boss.cooldown = maxf(1.8, float(boss.cooldown))
	refresh()

func play_visible() -> Dictionary:
	if game == null or game._paused() or game.finished: return {}
	var visible: Array = []
	var warnings: Array = []
	for boss: Dictionary in targets(game.region):
		if not game.fog.in_sight(boss.position): continue
		var config: Dictionary = Catalog.DEFINITIONS[boss.id]
		var point: Vector2 = game.world_to_screen(boss.position)
		if game.ARENA.has_point(point): visible.append({"title":str(config.name),"x":point.x,"y":point.y,"kind":"boss"})
		if float(boss.windup) > 0 and game.fog.in_sight(boss.target):
			var bounds := Skills.bounds(boss)
			var clipped: Rect2 = game.ARENA.intersection(Rect2(game.world_to_screen(bounds.position),bounds.size*game.WORLD_ZOOM))
			if clipped.has_area(): warnings.append({"appearance":"红色%s攻击预警" % Skills.SHAPE_NAMES[Skills.current(boss).shape],"visible_bounds":{"x":clipped.position.x,"y":clipped.position.y,"width":clipped.size.x,"height":clipped.size.y}})
	return {"visible_bosses":visible,"visible_warnings":warnings}

static func spawn(id: String, hard_mode: bool) -> Dictionary:
	var config: Dictionary = Catalog.DEFINITIONS[id]
	var home: Vector2 = config.point * Maps.MAPS[config.region].size
	var hp := Catalog.max_health(id, hard_mode)
	return {"id": id, "position": home, "home": home, "hp": hp, "max_hp": hp, "enraged": false, "phase_left": 0.0,
		"hit_radius": 42.0, "hit_height": 45.0, "flash": 0.0, "cooldown": 1.8, "windup": 0.0, "target": home, "paid": false, "skill_index": 0}

func _ready() -> void:
	game = get_parent()
	for id: String in Catalog.DEFINITIONS:
		bosses[id] = spawn(id, game.hard_mode)
		EnemyFeedback.reset_boss(bosses[id])
	game.world_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.world_canvas.add_child(area)
	game.world_canvas.draw.connect(draw_world)
	game.minimap.draw.connect(draw_minimap)
	meter.position = Vector2(364, game.ARENA.size.y - 64)
	meter.size = Vector2(520, 52)
	meter.z_index = 4
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.draw.connect(_draw_meter)
	game.world_view.add_child(meter)
	banner = UI.label("", 16, Color("#ffe2ad"))
	banner.add_theme_constant_override("outline_size", 4)
	banner.position = Vector2(14, 2)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_child(banner)
	game.tools.atlas.set_meta("boss_provider", summary)
	refresh()

func targets(region: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: String in bosses:
		if Catalog.DEFINITIONS[id].region == region and int(bosses[id].hp) > 0:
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
		for i in range(casts.size()-1,-1,-1):
			if casts[i].boss_id == id: casts.remove_at(i)
		var config: Dictionary = Catalog.DEFINITIONS[id]
		if config.region == game.region:
			game.rewards.announce("击败首领", config.name)
		for i in range(int(config.count)):
			game.states[config.region].pickups.append({"item": config.drop, "position": boss.position, "boss_drop": true})
		if game.hard_mode:
			game.states[config.region].pickups.append({"item": "crystal", "position": boss.position, "boss_drop": true})
	refresh()

func summary(region: String) -> String:
	var lines: Array[String] = []
	for id: String in bosses:
		var config: Dictionary = Catalog.DEFINITIONS[id]
		if config.region != region:
			continue
		var boss: Dictionary = bosses[id]
		lines.append("%s · %s · 坐标%d,%d · 掉落%s×%d" % [config.name, "已击败" if int(boss.hp) <= 0 else "生命%d/%d" % [boss.hp, boss.max_hp], int(boss.home.x), int(boss.home.y), Items.ITEMS[config.drop].name, config.count])
		if game.hard_mode: lines[-1] += " + 1 灵晶"
		if boss.hp > 0:
			lines.append("%s · %s，移速 +12%%，冷却 -15%%" % [Catalog.PHASE_TITLES[id], "已激活" if boss.enraged else "半血激活"])
		for skill: Dictionary in Skills.MOVES[id]:
			lines.append("  %s · %.2f秒预警 · 伤害%d · %s" % [skill.name,skill.windup,skill.damage,skill.hint])
		if id == "H07":
			var tide := Skills.INVERTED_TIDE
			lines.append("  真身 · %s取代逆潮环 · %.2f秒预警 · 伤害%d · %s" % [tide.name, tide.windup, tide.damage, tide.hint])
			lines.append("  海眼改为纵列，镜潮十字转过45°。")
		if id == "H08":
			lines.append("  夜间或半血后，受伤会留下猎印。闪避或完全吸收可免。")
			lines.append("  猎印追咬 · 1.10秒预警 · 伤害12 · 狼影现身后移开")
	return "本区暂无首领" if lines.is_empty() else "\n".join(lines)

func _process(delta: float) -> void:
	if game.is_processing() and not game._paused():
		tick(minf(delta, 0.1))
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
		boss.skill_index = 0
		boss.cooldown = PHASE_DURATION
	game.enemy_feedback.strike(boss.position, Vector2.DOWN, 7.0)
	game.rewards.announce(Catalog.DEFINITIONS[boss.id].name, Catalog.PHASE_TITLES[boss.id])

func _night_hunt(boss: Dictionary) -> bool:
	var hour: float = game.get_node("Weather").hour()
	return boss.enraged or hour >= 19 or hour < 6

func _release(boss: Dictionary, skill: Dictionary) -> void:
	# Each locked cast resolves once, even across overlapping zones.
	casts.append({"boss_id":boss.id,"skill":skill,"target":boss.target,"origin":boss.cast_origin,"direction":boss.direction,"zones":boss.zones.duplicate(),"life":VFX.LIFETIME})
	var damage := 0
	if Skills.hits(boss, game.player_foot):
		damage = game.take_enemy_hit(int(skill.damage), Skills.HIT_AILMENTS.get(boss.id, ""), boss.cast_origin.direction_to(game.player_foot))
	if boss.get("shadow_bite", false):
		boss.erase("shadow_bite")
		return
	boss.attack_pose = EnemyFeedback.BOSS_RELEASE
	boss.cooldown = skill.cooldown * (0.85 if boss.enraged else 1.0)
	boss.skill_index = (int(boss.skill_index) + 1) % 5
	if boss.id != "H08": return
	if skill.shape == "line":
		# Follow the telegraph, stopping at the first wall even on a diagonal.
		for i in 40:
			var next: Vector2 = boss.position + boss.direction * 6
			if not Maps.walkable(game.region, next): break
			boss.position = next
	if damage > 0 and game.health > 0 and _night_hunt(boss):
		boss["hunt_left"] = MARK_TIME

func tick(delta: float) -> void:
	if game._paused() or delta <= 0: return
	# Keep the last hit visible after a defeated boss leaves the combat targets.
	for i in range(impacts.size() - 1, -1, -1):
		if HealthBar.tick(impacts[i], delta):
			impacts.remove_at(i)
	if game.finished: return
	for i in range(casts.size()-1,-1,-1):
		casts[i].life -= delta
		if float(casts[i].life) <= 0: casts.remove_at(i)
	for boss: Dictionary in targets(game.region):
		var config: Dictionary = Catalog.DEFINITIONS[boss.id]
		var skill := Skills.current(boss)
		var slow: float = game.equipment.effects.enemy_speed_scale(boss) if game.equipment != null else 1.0
		var speed := float(config.speed) * slow * (1.12 if boss.enraged else 1.0)
		boss.phase_left = maxf(0.0, boss.phase_left - delta)
		boss.flash = maxf(0, float(boss.flash) - delta)
		boss.attack_pose = maxf(0, float(boss.attack_pose) - delta)
		boss.walking = false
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
			if offset.length() <= Skills.SHADOW_BITE.reach and game.player_foot.distance_to(boss.home) <= Catalog.LEASH_RANGE and visible_path(boss.position, game.player_foot):
				boss["shadow_bite"] = true
				Skills.lock(boss, game.player_foot)
				boss.windup = Skills.SHADOW_BITE.windup
				continue
		if offset.length() > Catalog.SIGHT_RANGE or game.player_foot.distance_to(boss.home) > Catalog.LEASH_RANGE:
			EnemyFeedback.step_boss(boss, game.move_world(boss.position, boss.position.direction_to(boss.home) * minf(speed * delta, boss.position.distance_to(boss.home))))
			continue
		if offset.length() <= float(skill.reach) and float(boss.cooldown) <= 0 and visible_path(boss.position, game.player_foot):
			Skills.lock(boss,game.player_foot)
			boss.windup = skill.windup
		elif offset.length() > 65:
			EnemyFeedback.step_boss(boss, game.move_world(boss.position, offset.normalized() * minf(speed * delta, offset.length() - 65)))
	if game.health <= 0:
		game._end_round(false)
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func visible_path(start: Vector2, end: Vector2) -> bool:
	var steps := maxi(1, ceili(start.distance_to(end) / 16.0))
	for i in range(steps + 1):
		if not Maps.walkable(game.region, start.lerp(end, float(i) / steps), 0):
			return false
	return true

func refresh() -> void:
	focus = {}
	if not impacts.is_empty():
		focus = impacts.back()
	else:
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
	var text := ("守箱 · " if focus.has("art") else "") + str(Catalog.DEFINITIONS[focus.id].name)
	if focus.id == "H08" and not focus.has("art"):
		if focus.has("hunt_left"): text += " · 猎印缠身，准备移开"
		elif _night_hunt(focus): text += " · 蚀月" if focus.enraged else " · 夜猎"
	elif focus.get("enraged", false):
		text += " · 真身" if focus.id == "H07" else " · 怒"
	if focus.windup > 0 and focus.hp > 0:
		var skill := Skills.current(focus)
		text += "   %.1f 秒后 %s · %s" % [focus.windup, skill.name, skill.hint]
	banner.text = text
	meter.queue_redraw()

func _draw_meter() -> void:
	HealthBar.draw_meter(meter, focus)

func draw_world() -> void:
	var canvas: Control = game.world_canvas
	var active := not casts.is_empty()
	for boss: Dictionary in targets(game.region):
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
		var top := point - Vector2(68, EnemyFeedback.BOSS_HEIGHT[boss.id] * EnemyFeedback.BOSS_SCALE + 16)
		HealthBar.draw(canvas, Rect2(top, Vector2(136, 8)), boss, color)
		game.draw_field_label(top + Vector2(68, -9), config.name, 18, color)
	for cast: Dictionary in casts:
		Skills.draw_cast(canvas, cast, area)
	area.visible = active

func draw_minimap() -> void:
	for boss: Dictionary in targets(game.region):
		game.minimap.mark(boss.position, game.minimap.Icon.BOSS)
