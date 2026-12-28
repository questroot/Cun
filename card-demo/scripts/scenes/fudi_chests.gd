extends Node
## Optional round-owned encounters, isolated from weather guards and map bosses.
const Rules = preload("res://scripts/scenes/chest_catalog.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Bosses = preload("res://scripts/scenes/boss_catalog.gd")
const Skills = preload("res://scripts/scenes/boss_skills.gd")
const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const HealthBar = preload("res://scripts/scenes/fudi_boss_health_bar.gd")
const EnemyFeedback = preload("res://scripts/scenes/fudi_enemy_feedback.gd")
const Guards = preload("res://scripts/scenes/fudi_guards.gd")
const SHAKE_DURATION := 0.65
const CHEST_SIZE := 80.0
const REACH := 105.0
const FILL_REGIONS := ["grove", "post", "quarry"]
const MUTANT_REACH := 39.0
var game
var rng := RandomNumberGenerator.new()
var regions: Dictionary = {}
var initialized := false
var opening_shakes: Dictionary = {}
var area := Skills.create_area()

func _can_fill(chest: Dictionary) -> bool:
	return not chest.mutated and game.region in FILL_REGIONS

func _label(chest: Dictionary) -> String:
	if _focused(chest) and _can_fill(chest):
		return "普通宝箱  ·  [T] 重复时补缺"
	var title := "异变宝箱" if chest.mutated else "普通宝箱"
	return title + {"sealed":"", "guarding":" · 守卫中", "cleared":" · 领奖", "opened":" · 已领取"}[chest.state]

func _focused(chest: Dictionary) -> bool:
	return game.focus.get("chest") == chest and chest.state in ["sealed", "cleared"]

func play_visible() -> Array:
	var result: Array = []
	if not initialized or game._paused() or game.finished: return result
	for chest: Dictionary in regions[game.region]:
		var point: Vector2 = game.world_to_screen(chest.position)
		if not game.ARENA.has_point(point) or not game.fog.in_sight(chest.position): continue
		var title := "异变宝箱" if chest.mutated else "普通宝箱"
		if game.player_foot.distance_to(chest.position) < 140 and (game.focus.is_empty() or game.focus.get("chest") == chest):
			title = ("[E] " if _focused(chest) else "") + _label(chest)
		result.append({"title":title,"x":point.x,"y":point.y,"kind":"chest"})
	return result

func play_visible_encounters() -> Dictionary:
	var actors: Array = []
	var warnings: Array = []
	if not initialized or game._paused() or game.finished: return {}
	for chest: Dictionary in regions[game.region]:
		if chest.state != "guarding": continue
		for mob: Dictionary in chest.mobs:
			if mob.hp <= 0 or not game.fog.in_sight(mob.position): continue
			_visible_actor(actors, mob.position, "异变守卫")
			if mob.quake and mob.guard_left > 0 and game.fog.in_sight(mob.guard_target):
				_visible_warning(warnings, mob.guard_target, Guards.QUAKE_RADIUS, "裂地震 · 橙红色地面预警")
		var boss: Dictionary = chest.boss
		if int(boss.hp)>0 and game.fog.in_sight(boss.position):
			_visible_actor(actors,boss.position,"守箱·"+str(Bosses.DEFINITIONS[boss.art].name))
			if float(boss.windup)>0 and game.fog.in_sight(boss.target):
				var bounds := Skills.bounds(boss)
				var clipped: Rect2 = game.ARENA.intersection(Rect2(game.world_to_screen(bounds.position),bounds.size*game.WORLD_ZOOM))
				if clipped.has_area(): warnings.append({"appearance":"红色守箱首领攻击预警","visible_bounds":{"x":clipped.position.x,"y":clipped.position.y,"width":clipped.size.x,"height":clipped.size.y}})
		if float(chest.warning)>0 and game.fog.in_sight(chest.position): _visible_warning(warnings,chest.position,135,"异变惊醒紫色圈")
	return {"actors":actors,"warnings":warnings}

func _visible_actor(result: Array, position: Vector2, title: String) -> void:
	var point: Vector2 = game.world_to_screen(position)
	if game.ARENA.has_point(point): result.append({"title":title,"x":point.x,"y":point.y})

func _visible_warning(result: Array, position: Vector2, radius: float, appearance: String) -> void:
	var center: Vector2 = game.world_to_screen(position)
	radius *= game.WORLD_ZOOM
	var bounds: Rect2 = game.ARENA.intersection(Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2))
	if bounds.has_area(): result.append({"appearance":appearance,"visible_bounds":{"x":bounds.position.x,"y":bounds.position.y,"width":bounds.size.x,"height":bounds.size.y}})

func _ready() -> void:
	game = get_parent()
	rng.randomize()
	var mutation_chance := Rules.TRIAL_MUTATION_CHANCE if game.hard_mode else Rules.MUTATION_CHANCE
	for id: String in Maps.IDS:
		regions[id] = []
		for i in range(Rules.NORMAL_PER_REGION):
			_add_chest(id, false)
		if id not in Maps.TOWNS and rng.randf() < mutation_chance:
			_add_chest(id, true)
	var has_mutation := false
	for chests: Array in regions.values():
		for chest: Dictionary in chests:
			has_mutation = has_mutation or chest.mutated
	if not has_mutation:
		var wild := Maps.IDS.filter(func(id: String) -> bool: return id not in Maps.TOWNS)
		_add_chest(wild[rng.randi_range(0, wild.size() - 1)], true)
	game.world_canvas.add_child(area)
	game.world_canvas.draw.connect(draw_world)
	game.minimap.draw.connect(draw_minimap)
	game.tools.atlas.set_meta("chest_provider", summary)
	initialized = true

func _add_chest(id: String, mutated: bool) -> void:
	var point := chest_point(id, mutated)
	regions[id].append({"position": point, "mutated": mutated, "state": "sealed", "mobs": [], "boss": {}, "warning": 0.0, "rewarded": false})

func chest_point(id: String, mutated: bool) -> Vector2:
	var occupied: Array = game.states[id].pickups.duplicate()
	for plot: Vector2 in game.Harvest.PLOTS[id]:
		occupied.append({"position": plot})
	occupied.append_array(game.states[id].enemies)
	occupied.append_array(regions[id])
	var door := Buildings.entrance(id)
	var altar := Buildings.altar_position(id)
	var separated_point := Vector2.INF
	var preferred_margin := 150.0
	if Maps.Art.has_art(id):
		preferred_margin = float(Maps.MAPS[id].art_radius) - 35.0
	# Prefer roomy ground so the initial encounter has safe, reachable spawn positions.
	for attempt in range(200):
		var point: Vector2 = game._free_point(id, rng, occupied, 220.0 if mutated else 0.0)
		# Keep the chest's E prompt out of the doorway and contract interaction zones.
		var separated := point.distance_to(door) > REACH + Buildings.DOOR_RADIUS and point.distance_to(altar) > REACH + Buildings.ALTAR_RADIUS
		for resource: Dictionary in game.states[id].pickups:
			if resource.get("hp", 0) > 0 and point.distance_to(resource.position) <= REACH + game.Harvest.REACH:
				separated = false
				break
		for other: Dictionary in regions[id]:
			separated = separated and point.distance_to(other.position) >= 240
		if separated:
			separated_point = point
			if Maps.walkable(id, point, preferred_margin):
				break
	# A failed preference search must never discard the mandatory chest spacing.
	assert(separated_point != Vector2.INF, "找不到可用宝箱落点 " + id)
	return separated_point

func interaction_target() -> Dictionary:
	if not initialized:
		return {}
	var closest: Dictionary = {}
	var distance := REACH
	for chest: Dictionary in regions[game.region]:
		var current: float = game.player_foot.distance_to(chest.position)
		if chest.state == "opened" or current > distance:
			continue
		distance = current
		var name := "异变宝箱 · 触发守卫战" if chest.mutated else "开启普通宝箱"
		if chest.state == "guarding":
			name = "异变宝箱 · 先击败全部守卫"
		elif chest.state == "cleared":
			name = "异变宝箱 · 领取战利品"
		closest = {"kind": "chest", "chest": chest, "name": name, "distance": distance}
	return closest

func interact(chest: Dictionary, fill_missing := false) -> void:
	if game.finished or game._paused() or not regions[game.region].has(chest) or game.player_foot.distance_to(chest.position) > REACH:
		return
	if chest.state in ["opened", "guarding"] or (fill_missing and not _can_fill(chest)):
		return
	if chest.mutated and chest.state == "sealed":
		_start_encounter(chest)
	else:
		_pay_chest(chest, fill_missing)
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func _path_clear(id: String, start: Vector2, end: Vector2) -> bool:
	var steps := maxi(1, ceili(start.distance_to(end) / 16))
	for i in range(steps + 1):
		if not Maps.walkable(id, start.lerp(end, float(i) / steps), 28):
			return false
	return true

func _spawn_points(id: String, chest: Dictionary) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var phase := rng.randf_range(0, TAU)
	for i in range(120):
		var angle := phase + i * TAU / 24.0
		var point: Vector2 = chest.position + Vector2.from_angle(angle) * (160.0 + (i / 24) * 28.0)
		if Maps.safe(id, point, 22) or (game.region == id and point.distance_to(game.player_foot) < 125) or not _path_clear(id, chest.position, point):
			continue
		var clear := true
		for other: Vector2 in result:
			clear = clear and point.distance_to(other) > 75
		if clear:
			result.append(point)
		if result.size() == Rules.GUARD_COUNT + 1:
			break
	if result.size() == Rules.GUARD_COUNT + 1:
		# Keep the tall boss near the player's horizontal line so its warning and bar are visible.
		var best := 0
		for i in range(1, result.size()):
			if absf(result[i].y - chest.position.y) < absf(result[best].y - chest.position.y):
				best = i
		var boss_point := result[best]
		result[best] = result[-1]
		result[-1] = boss_point
	return result

func _start_encounter(chest: Dictionary) -> void:
	var points := _spawn_points(game.region, chest)
	if points.size() < Rules.GUARD_COUNT + 1:
		return # Remain sealed and retryable; never lock a chest without its guards.
	var art_id: String = Rules.REGION_BOSS[game.region]
	var base: Dictionary = Bosses.DEFINITIONS[art_id]
	for i in range(Rules.GUARD_COUNT):
		var mob := {"position": points[i], "home": points[i], "hp": 36, "max_hp": 36, "damage": 6, "speed": 72.0, "flash": 0.0, "paid": false}
		Guards.reset_walk(mob)
		chest.mobs.append(mob)
	var hp := ceili(float(base.hp) * Rules.BOSS_HP_SCALE)
	chest.boss = {"position": points[-1], "home": points[-1], "hp": hp, "max_hp": hp, "damage": ceili(float(base.damage) * Rules.BOSS_DAMAGE_SCALE), "flash": 0.0, "cooldown": 2.0, "windup": 0.0, "target": points[-1], "art": art_id, "paid": false, "hit_radius": 38.0, "hit_height": 45.0}
	chest.boss.merge({"id":art_id,"skill_index":0,"cast_fx":{}})
	EnemyFeedback.reset_boss(chest.boss)
	chest.state = "guarding"
	chest.warning = 1.2
	_shake_chest(chest.position, 0.32)

func _owned_slots() -> Dictionary:
	var owned := {}
	for item: String in game.inventory:
		if game.inventory[item] > 0 and Loot.ITEMS.has(item):
			owned[Gear.slot(item)] = true
	for state: Dictionary in game.states.values():
		for pickup: Dictionary in state.pickups:
			if Loot.ITEMS.has(pickup.item):
				owned[Gear.slot(pickup.item)] = true
	return owned

func _first_grove_box() -> bool:
	return not regions.grove.any(func(box: Dictionary) -> bool: return not box.mutated and box.rewarded)

func _pay_chest(chest: Dictionary, fill_missing := false) -> void:
	if chest.rewarded:
		return
	var choices := Loot.pool(Loot.REGIONS[game.region])
	var item: String = choices[rng.randi_range(0, choices.size() - 1)]
	var title := "异变宝箱掉落" if chest.mutated else "宝箱掉落"
	var first: bool = game.region == "grove" and not chest.mutated and _first_grove_box()
	if first or fill_missing:
		var owned := _owned_slots()
		if first and not owned.has("weapon"):
			item = Loot.REGIONS.grove.weapon
		elif fill_missing and owned.has(Gear.slot(item)):
			for candidate: String in choices:
				if not owned.has(Gear.slot(candidate)):
					item = candidate
					title = "宝箱补缺"
					break
	chest.rewarded = true
	chest.state = "opened"
	game._spawn_equipment(game.region, item, chest.position, "chest_drop")
	game.rewards.announce(title, Loot.ITEMS[item].name)
	# Each pool has five armor pieces and one weapon.
	_shake_chest(chest.position, 0.82 if Gear.WEAPONS.has(item) else 0.48)
	var materials: Array = Items.REGIONS[game.region].resources.keys()
	for i in range(3):
		game.states[game.region].pickups.append({"item": materials[rng.randi_range(0, materials.size() - 1)], "position": chest.position + Vector2(i * 16, 0), "chest_drop": true})
	if game.hard_mode:
		game.states[game.region].pickups.append({"item": "crystal", "position": chest.position, "chest_drop": true})
	game.world_events.autumn_drop(chest.position)

func targets(id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not initialized:
		return result
	for chest: Dictionary in regions[id]:
		if chest.state != "guarding":
			continue
		for mob: Dictionary in chest.mobs:
			if int(mob.hp) > 0:
				result.append(mob)
		if int(chest.boss.hp) > 0:
			result.append(chest.boss)
	return result

func remaining() -> int:
	var count := 0
	for id: String in regions:
		count += targets(id).size()
	return count

func collect_defeated() -> void:
	if not initialized:
		return
	for id: String in regions:
		for chest: Dictionary in regions[id]:
			if chest.state != "guarding":
				continue
			var boss: Dictionary = chest.boss
			if int(boss.hp) <= 0 and not boss.paid:
				boss.paid = true
				if game.hard_mode:
					game.states[id].pickups.append({"item": "crystal", "position": boss.position, "chest_boss_drop": true})
				if id == game.region:
					game.rewards.announce("击败守箱首领", Bosses.DEFINITIONS[boss.id].name)
				if rng.randf() < Rules.BOSS_DROP_CHANCE:
					var choices := Loot.chest_boss_pool(id)
					var item: String = choices[rng.randi_range(0, choices.size() - 1)] + "@mutated"
					game._spawn_equipment(id, item, boss.position, "chest_boss_drop")
					if id == game.region:
						_shake_chest(chest.position, 1.0)
			var living := int(int(boss.hp) > 0)
			for mob: Dictionary in chest.mobs:
				living += int(int(mob.hp) > 0)
				if int(mob.hp) <= 0 and not mob.paid:
					mob.paid = true
					game.world_events.summer_drop(mob.position, id)
					var item := Loot.roll_monster(id, rng)
					if not item.is_empty():
						game._spawn_equipment(id, item, mob.position, "chest_guard_drop")
			if living == 0:
				chest.state = "cleared"
				chest.warning = 0.0

func reset_region_active(region_id: String) -> void:
	for chest: Dictionary in regions[region_id]:
		if chest.state != "guarding":
			continue
		chest.warning = 1.2
		for mob: Dictionary in chest.mobs:
			if mob.hp > 0:
				mob.hp = mob.max_hp
				mob.position = mob.home
		var boss: Dictionary = chest.boss
		if boss.hp > 0:
			boss.hp = boss.max_hp
			boss.position = boss.home
			boss.skill_index = 0
			boss.cooldown = 2.0

func enter_region() -> void:
	opening_shakes.clear()
	for chests: Array in regions.values():
		for chest: Dictionary in chests:
			if chest.state == "guarding":
				chest.boss.windup = 0.0
				chest.boss.flash = 0.0
				chest.boss.cast_fx = {}
				EnemyFeedback.reset_boss(chest.boss)
				chest.boss.cooldown = maxf(1.8, float(chest.boss.cooldown))
				for mob: Dictionary in chest.mobs:
					Guards.reset_walk(mob)
					mob.flash = 0.0

func _process(_delta: float) -> void:
	if initialized and game.is_processing() and not game.finished and not game._paused():
		tick(game.combat.enemy_step)

func tick(delta: float) -> void:
	if not initialized or game.boss_room.active or game.finished or game._paused() or delta <= 0:
		return
	collect_defeated()
	for point: Vector2 in opening_shakes.keys():
		var shake: Dictionary = opening_shakes[point]
		shake.left -= delta
		if shake.left <= 0:
			opening_shakes.erase(point)
	if game.in_safe_zone(): return
	for chest: Dictionary in regions[game.region]:
		if chest.state != "guarding":
			continue
		if float(chest.warning) > 0:
			chest.warning = maxf(0, float(chest.warning) - delta)
			continue
		for mob: Dictionary in chest.mobs:
			if int(mob.hp) <= 0 or game.equipment.effects.paralyzed(mob):
				continue
			mob.flash = maxf(0, float(mob.flash) - delta)
			mob.attack_fx = maxf(0, mob.attack_fx - delta)
			if mob.quake:
				if mob.guard_left > 0:
					mob.guard_left = maxf(0, mob.guard_left - delta)
					mob.prepare = mini(2, floori(Guards.windup_progress(mob) * 3))
					if mob.guard_left == 0:
						mob.technique = (mob.technique + 1) % 3
						mob["attack_angle"] = mob.guard_direction.angle()
						game.guards.land_quake(mob)
					continue
				if mob.attack_fx > 0: continue
				mob.quake = false
			# Don't stack the guards' circle on top of their boss's next warning.
			if chest.boss.hp <= 0 or (chest.boss.windup == 0 and chest.boss.cooldown > Guards.QUAKE_WINDUP):
				if game.guards.try_quake(mob, game.player_foot):
					mob.prepare = 0
					continue
			var previous: Vector2 = mob.position
			var offset: Vector2 = game.player_foot - mob.position
			# Telegraph the next blow during the last three steps or as immunity wears off.
			var ready_in := maxf((offset.length() - MUTANT_REACH) / mob.speed, game.hurt_timer)
			mob.prepare = clampi(2 - floori(ready_in / 0.12), -1, 2)
			if offset.length() > MUTANT_REACH and offset.length() < 600:
				var slow: float = game.equipment.effects.enemy_speed_scale(mob)
				mob.position = game.move_enemy(mob.position, offset.normalized() * minf(float(mob.speed) * slow * delta, offset.length() - MUTANT_REACH))
			elif offset.length() <= MUTANT_REACH:
				if game.hurt_timer <= 0:
					mob.quake_ready = true
					mob.technique = (mob.technique + 1) % 3
					mob["attack_fx"] = VFX.LIFETIME
					mob["attack_point"] = game.player_foot
					mob["attack_angle"] = offset.angle()
				game.take_enemy_hit(int(mob.damage), "", Vector2(mob.position).direction_to(game.player_foot))
			Guards.step(mob, previous)
		_tick_boss(chest, delta)
	if game.health <= 0:
		game._end_round(false)
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func _shake_chest(point: Vector2, strength: float) -> void:
	opening_shakes[point] = {"strength": strength, "left": SHAKE_DURATION}

func weather_boost() -> float:
	var boost := 0.0
	for shake: Dictionary in opening_shakes.values():
		boost = maxf(boost, shake.strength * shake.left / SHAKE_DURATION)
	return boost

func _tick_boss(chest: Dictionary, delta: float) -> void:
	var boss: Dictionary = chest.boss
	if int(boss.hp) <= 0:
		boss["cast_fx"] = {}
		return
	var skill := Skills.current(boss)
	if not boss.cast_fx.is_empty():
		boss.cast_fx.life -= delta
		if float(boss.cast_fx.life) <= 0: boss.cast_fx = {}
	boss.flash = maxf(0, float(boss.flash) - delta)
	boss.walking = false
	boss.attack_pose = maxf(0, float(boss.attack_pose) - delta)
	if float(boss.windup) > 0:
		boss.windup = maxf(0, float(boss.windup) - delta)
		if float(boss.windup) == 0:
			boss.attack_pose = EnemyFeedback.BOSS_RELEASE
			boss.cast_fx = {"boss_id":boss.id,"skill":skill,"target":boss.target,"origin":boss.cast_origin,"direction":boss.direction,"zones":boss.zones.duplicate(),"life":VFX.LIFETIME}
			if Skills.hits(boss,game.player_foot):
				game.take_enemy_hit(ceili(float(skill.damage)*Rules.BOSS_DAMAGE_SCALE), Skills.HIT_AILMENTS.get(boss.id, ""), Vector2(boss.cast_origin).direction_to(game.player_foot))
			boss.cooldown = skill.cooldown
			boss.skill_index = (int(boss.skill_index)+1)%5
		return
	boss.cooldown = maxf(0, float(boss.cooldown) - delta)
	var offset: Vector2 = game.player_foot - boss.position
	if game.player_foot.distance_to(chest.position) > Bosses.LEASH_RANGE:
		EnemyFeedback.step_boss(boss, game.move_enemy(boss.position, boss.position.direction_to(chest.position) * minf(55 * delta, boss.position.distance_to(chest.position))))
	elif offset.length() <= float(skill.reach) and float(boss.cooldown) <= 0 and _path_clear(game.region, boss.position, game.player_foot):
		Skills.lock(boss,game.player_foot)
		boss.windup = skill.windup
	elif offset.length() > 65:
		var slow: float = game.equipment.effects.enemy_speed_scale(boss)
		EnemyFeedback.step_boss(boss, game.move_enemy(boss.position, offset.normalized() * minf(55 * slow * delta, offset.length() - 65)))

func summary(id: String) -> String:
	var normal := 0
	var mutated := 0
	var active := 0
	for chest: Dictionary in regions.get(id, []):
		if chest.state == "opened":
			continue
		if chest.mutated:
			mutated += 1
		else:
			normal += 1
		active += int(chest.state == "guarding")
	var text := "普通箱未领取 %d 个。" % normal if id in Maps.TOWNS else "普通%d / 异变%d未领取，守卫战%d场。%s" % [normal, mutated, active, Rules.rules()]
	if id == "grove" and _first_grove_box() and not _owned_slots().has("weapon"):
		text += " 灶街先开的普通箱必出骨枝长戟。"
	if id in FILL_REGIONS and normal > 0:
		text += " 普通箱 E 原抽，T 遇重复部位优先补缺，含各地待拾取装备。"
	if game.hard_mode:
		text += " 险境试炼中，守箱首领和箱内各多掉 1 灵晶。"
	return text

func draw_world() -> void:
	if game.boss_room.active:
		area.hide()
		return
	if not initialized:
		return
	var active := false
	var canvas: Control = game.world_canvas
	var sun: float = game.field_sun()
	var font := ThemeDB.fallback_font
	for chest: Dictionary in regions[game.region]:
		var point: Vector2 = chest.position
		var color := Color("#c38bff") if chest.mutated else Color("#e7c076")
		if chest.state == "opened":
			color = Color("#7b8c88")
		var tint := Color(0.72, 0.78, 0.75, 0.92) if chest.state == "opened" else Color("#e0e6ea")
		var texture := Art.chest_texture(chest.mutated, str(chest.state))
		if sun > 0.0:
			var footprint := Rect2(-CHEST_SIZE * 0.5, 8 - CHEST_SIZE, CHEST_SIZE, CHEST_SIZE)
			Art.draw_shadow(canvas, texture, footprint, Rect2(Vector2.ZERO, texture.get_size()),
				Art.shadow_projection(point - Vector2(0, 8), sun), 0.42 * sun)
		canvas.draw_ellipse(point - Vector2(0, 8), 32, 9, Color("#09162366"))
		if opening_shakes.has(point):
			var shake: Dictionary = opening_shakes[point]
			var age: float = SHAKE_DURATION - shake.left
			var amplitude: float = shake.strength * pow(shake.left / SHAKE_DURATION, 2)
			var tilt := sin(age * TAU * 9.0) * amplitude * 0.14
			var lift := sin(age * TAU * 4.5)
			var motion := Vector2(tilt * 32, -lift * lift * amplitude * 8)
			canvas.draw_set_transform(point + motion, tilt)
			Art.draw_chest(canvas, texture, Vector2.ZERO, CHEST_SIZE, tint.lerp(Color.WHITE, amplitude))
			canvas.draw_set_transform(Vector2.ZERO)
			VFX.draw(canvas, "pickup-flash", point + motion - Vector2(0, 27), age, Vector2.ONE * 0.625, 0.0, color.lerp(Color.WHITE, 0.5))
		else:
			Art.draw_chest(canvas, texture, point, CHEST_SIZE, tint)
		if chest.state == "guarding" and game.focus.get("chest") == chest:
			game.draw_field_label(point + Vector2(0, 34), _label(chest), 16, color)
		else:
			game.draw_interaction(point, _label(chest), _focused(chest))
		if chest.state == "opened":
			var materials := PackedStringArray()
			for pickup: Dictionary in game.states[game.region].pickups:
				if not pickup.get("chest_drop", false) or Loot.ITEMS.has(pickup.item): continue
				if point.distance_to(pickup.position) <= 32 and game.player_foot.distance_to(pickup.position) < 140:
					materials.append(Items.ITEMS[pickup.item].name)
			if not materials.is_empty():
				game.draw_field_label(point + Vector2(0, 64), " · ".join(materials), 15, Color("#d3f4cf"))
		if chest.state != "guarding":
			continue
		for mob: Dictionary in chest.mobs:
			if int(mob.hp) <= 0:
				continue
			EnemyFeedback.draw_guard(canvas, mob, game.player_foot, game.loot_glint_time, sun)
			_draw_health(canvas, mob, Guards.BAR_OFFSET.y, "裂地震 · 离开红圈" if mob.quake and mob.guard_left > 0 else "异变守卫", 25)
			if mob.quake:
				Guards.draw_quake(canvas, mob)
			elif mob.attack_fx > 0:
				var age := VFX.LIFETIME - float(mob.attack_fx)
				VFX.draw(canvas, "guard-fog", mob.attack_point, age)
				VFX.draw(canvas, "guard-swipe", mob.attack_point - Vector2(0, 20), age, Vector2.ONE, mob.attack_angle, Color("#f0baff"))
		var boss: Dictionary = chest.boss
		if int(boss.hp) > 0:
			EnemyFeedback.draw_boss_shadow(canvas, boss, game.player_foot, game.loot_glint_time, sun)
			var height: float = EnemyFeedback.BOSS_HEIGHT[boss.id] * EnemyFeedback.CHEST_BOSS_SCALE
			if float(boss.windup) > 0:
				active = true
				Skills.draw_warning(canvas, boss, area)
				var skill := Skills.current(boss)
				game.draw_field_label(boss.position - Vector2(0, height + 45), "%s · %s" % [skill.name, skill.hint], 16, Color("#fff0c0"))
			EnemyFeedback.draw_boss(canvas, boss, game.player_foot, game.loot_glint_time)
			_draw_health(canvas, boss, height + 15, "守箱·" + str(Bosses.DEFINITIONS[boss.art].name), 56)
			if not boss.cast_fx.is_empty():
				active = true
				Skills.draw_cast(canvas, boss.cast_fx, area)
		if float(chest.warning) > 0:
			VFX.cue_arc(canvas, point, 135.0, 0.0, TAU, 5.0, Color("#e3a3ff"))
			canvas.draw_string(font, point + Vector2(55, -55), "异变惊醒！准备迎战", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#e8c4ff"))
	area.visible = active

func _draw_health(canvas: Control, guard: Dictionary, height: float, name: String, width: float) -> void:
	var top: Vector2 = guard.position - Vector2(width, height)
	if guard.has("skill_index"):
		HealthBar.draw(canvas, Rect2(top, Vector2(width * 2, 8)), guard, Color("#cc9dee"))
	else:
		canvas.draw_rect(Rect2(top, Vector2(width * 2, 5)), Color("#28212f"))
		canvas.draw_rect(Rect2(top, Vector2(width * 2 * float(guard.hp) / float(guard.max_hp), 5)), Color("#cc9dee"))
	game.draw_field_label(top + Vector2(width, -7), name, 15, Color("#e4c3f5"))

func draw_minimap() -> void:
	if not initialized or game.companion.active == "cen-chi":
		return
	for chest: Dictionary in regions[game.region]:
		if chest.state != "opened":
			game.minimap.mark(chest.position, game.minimap.Icon.MUTATED if chest.mutated else game.minimap.Icon.CHEST)
