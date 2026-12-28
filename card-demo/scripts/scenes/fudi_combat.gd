extends RefCounted
## Combat rules share one expedition state with the field and the arena.
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Bosses = preload("res://scripts/scenes/fudi_bosses.gd")
const PixelVFX = preload("res://scripts/scenes/pixel_vfx.gd")
const PlayerVFX = preload("res://scripts/scenes/fudi_player_vfx.gd")
const EnemyFeedback := preload("res://scripts/scenes/fudi_enemy_feedback.gd")

const STEP := [14.0, 16.0, 24.0]
const SLASH_POWER := [1.0, 1.1, 1.5]
const MOUSE_KEYS := {KEY_Q: 1, KEY_R: 2, KEY_F: 3, KEY_3: 4, KEY_4: 5, KEY_5: 6}
const PERFECT_TIME := 0.08
var perfect_left := 0.0
var dramatic_left := 0.0
var dramatic_scale := 1.0
var enemy_step := 0.0
var game

func _init(scene) -> void:
	game = scene

func trigger_slow(duration: float, scale: float) -> void:
	if duration >= dramatic_left:
		dramatic_left = duration
		dramatic_scale = scale

func enemy_delta(delta: float) -> float:
	# Break and finisher are at least as slow as a perfect dodge. Count overlaps only once.
	var dramatic := minf(dramatic_left, delta)
	var perfect := maxf(0.0, minf(perfect_left, delta) - dramatic)
	return delta - (1.0 - dramatic_scale) * dramatic - 0.75 * perfect

func tick_slow(delta: float) -> void:
	# All enemy controllers use the same step before the timers advance.
	enemy_step = minf(enemy_delta(delta), 0.1)
	dramatic_left = maxf(0.0, dramatic_left - delta)
	if perfect_left > 0.0:
		perfect_left = maxf(0.0, perfect_left - delta)
		game.perfect_flash.queue_redraw()

func skill_key(key: int) -> void:
	var slot: int = MOUSE_KEYS[key] if game.mouse_combat and MOUSE_KEYS.has(key) else game.ATTACK_KEYS[key]
	var kind: String = game.skills.order[slot]
	if game.cooldowns.has(kind):
		var aim := Vector2.ZERO
		if game.mouse_combat:
			aim = game.world_to_screen(game.player_foot).direction_to(game.get_local_mouse_position())
		request_attack(kind, aim)
	elif not game.arena.active:
		game.open_journal(true)

func mouse_attack(event: InputEventMouseButton) -> void:
	if game.finished or game._paused() or not game.world_view.get_global_rect().has_point(event.position): return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			var aim: Vector2 = event.position - game.world_to_screen(game.player_foot)
			request_attack(game.skills.order[0], aim.normalized())
		MOUSE_BUTTON_RIGHT: dodge()
		_: return
	game.get_viewport().set_input_as_handled()

func tick_attacks(delta: float, visual_delta: float) -> void:
	tick_projectiles(delta)
	for i in range(game.effects.size() - 1, -1, -1):
		var effect: Dictionary = game.effects[i]
		var winding_up: bool = effect.life > PixelVFX.LIFETIME
		effect.life -= visual_delta
		if effect.kind == "p" and not effect.has("origin") and effect.life <= PixelVFX.LIFETIME + PlayerVFX.FLIGHT:
			launch_dragon(effect)
		if winding_up and effect.life <= PixelVFX.LIFETIME:
			release_spell(effect)
		if effect.life <= 0:
			game.effects.remove_at(i)

func request_attack(kind: String, aim := Vector2.ZERO) -> void:
	if game._paused() or game.finished or not game.cooldowns.has(kind): return
	var delay := maxf(game.cooldowns[kind], Hero.DODGE_DURATION - game.dodge_age)
	if casting(): delay = maxf(delay, game.effects[-1].life - PixelVFX.LIFETIME)
	if delay > 0.0:
		if delay <= game.SLASH_BUFFER and game.mana >= game.ATTACKS[kind].mana:
			game.queued_skill = kind
			game.queued_aim = aim
		return
	if aim != Vector2.ZERO: game.facing = aim
	attack(kind)

func clear_combo() -> void:
	game.charms.clear_transients()
	perfect_left = 0.0
	dramatic_left = 0.0
	dramatic_scale = 1.0
	game.perfect_flash.queue_redraw()
	game.counter_left = 0.0
	game.slash_chain_left = 0.0
	game.queued_skill = ""
	game.dodge_age = game.DODGE_COOLDOWN
	game.dodge_trail.clear()
	game.dodge_success = false

func casting() -> bool:
	return not game.effects.is_empty() and game.effects[-1].life > PixelVFX.LIFETIME

func movement_direction() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()

func dodge_cooldown() -> float:
	return game.DODGE_COOLDOWN - (0.18 if game.charms.has("post") else 0.0)

func dodge() -> void:
	game.get_node("Bosses").skip_intro()
	if game.dodge_age < dodge_cooldown() or game._paused() or game.finished: return
	if casting() and not game.effects[-1].has("origin"):
		var cast: Dictionary = game.effects.pop_back()
		if game.equipment.effects.count("s2") >= 4: game.equipment.effects.flame_left = 0.0
		game.mana = minf(game.MAX_MANA, game.mana + cast.mana_paid * 0.5)
		game.cooldowns[cast.kind] = maxf(0.0, game.cooldowns[cast.kind] - cast.cooldown_paid * 0.5)
		game._refresh_ui()
	game.charms.start_dodge(game)
	game._finish_hint(game.Hint.EVADE)
	var direction := movement_direction()
	if direction != Vector2.ZERO: game.facing = direction
	game.queued_skill = ""
	game.dodge_age = 0.0
	game.dodge_success = false
	game.model.strike("dodge", game.facing, 0)
	game.dodge_trail.assign([{"point": game.player_foot, "frame": game.model.frame, "age": 0.0}])
	game.sound_requested.emit("slash")

func aim_direction(max_range: float, half_angle_deg: float, facing := Vector2.ZERO) -> Vector2:
	if facing == Vector2.ZERO: facing = game.facing
	var candidates: Array[Vector2] = []
	var best_angle := INF
	var cone := deg_to_rad(half_angle_deg)
	var bosses: Node = game.get_node("Bosses")
	for target: Dictionary in game.combat_targets():
		if target.hp <= 0: continue
		var offset: Vector2 = target.position - game.player_foot
		var distance := offset.length()
		if distance == 0 or distance > max_range: continue
		var angle := absf(facing.angle_to(offset))
		if angle > cone or not bosses.visible_path(game.player_foot, target.position): continue
		best_angle = minf(best_angle, angle)
		candidates.append(offset)
	# Compare against the smallest angle, so a chain of near ties cannot steer the shot away.
	var nearest := INF
	var aim: Vector2 = facing
	for offset in candidates:
		if absf(facing.angle_to(offset)) > best_angle + deg_to_rad(1.0): continue
		if offset.length_squared() < nearest:
			nearest = offset.length_squared()
			aim = offset.normalized()
	return facing if aim.is_equal_approx(facing) else aim

func attack(kind: String) -> bool:
	game.get_node("Bosses").skip_intro()
	if not game.cooldowns.has(kind) or game.finished or game._paused() or float(game.cooldowns[kind]) > 0:
		return false
	if game.dodge_age < Hero.DODGE_DURATION or casting():
		return false
	var config: Dictionary = game.ATTACKS[kind]
	if game.mana < config.mana:
		return false
	game.queued_skill = ""
	var full_cast: bool = config.mana > 0 and game.mana == game.MAX_MANA and game.charms.has("ruins")
	var cost := float(config.mana) * (0.6 if full_cast else 1.0)
	var scale := 1.25 if full_cast else 1.0
	game.mana -= cost
	if kind in ["k", "l", "u"]: game.sound_requested.emit(config.sound)
	game.cooldowns[kind] = config.cooldown * (game.equipment.effects.cooldown_scale() if game.equipment != null else 1.0)
	if game.buildings != null:
		game.cooldowns[kind] *= game.buildings.multiplier("cooldown")
	game.cooldowns[kind] *= game.supplies.multiplier("cooldown")
	var radius := float(config.radius)
	var weapon := ""
	if game.equipment != null:
		radius = game.equipment.effects.attack_radius(kind, radius)
		weapon = game.equipment.effects.weapon()
	radius *= scale
	if kind == "j": game.facing = aim_direction(radius, 18.0)
	if kind in ["k", "i"]: scale *= 1.25
	var art: String
	var point: Vector2 = game.player_foot
	var windup := 0.0
	var hit := false
	var power: int = config.damage
	if kind == "k":
		var prism := weapon == "w03-prism-saber"
		art = "attack-cast-prism" if prism else "attack-cast"
		var bolt_art := "attack-bolt-prism" if prism else "attack-bolt"
		var origin: Vector2 = game.player_foot - Vector2(0, 30)
		var aim := aim_direction(config.reach, 18.0)
		var angles: Array = [-0.18, 0.0, 0.18] if prism else [0.0]
		for angle: float in angles:
			game.projectiles.append({"position": origin + aim * 30, "velocity": aim.rotated(angle) * config.speed,
				"life": game.PROJECTILE_LIFETIME, "fx": bolt_art, "scale": scale})
	elif kind == "i":
		art = "attack-arrow"
		windup = Hero.FRAME_ENDS.i[1]
	elif kind == "p":
		art = "ink-dragon"
		windup = Hero.FRAME_ENDS.p[4]
		game.sound_requested.emit("cast")
	elif kind == "o":
		art = "attack-thunder"
		windup = Hero.FRAME_ENDS.o[2]
		point = spell_target(game.facing, config.reach, config.empty_range)
		if point != game.player_foot: game.facing = game.player_foot.direction_to(point)
	else:
		var impact := "impact-enemy"
		if kind == "l":
			art = "attack-quake-crag" if weapon == "w06-falling-crag" else "attack-quake"
			impact = "impact-quake"
		elif kind == "u":
			art = "attack-spin"
		else:
			art = slash_art(weapon)
			game.sound_requested.emit("slash_heavy" if game.slash_step == 2 else config.sound)
			power = roundi(power * SLASH_POWER[game.slash_step])
			var previous := point
			point = game.move_world(point, game.facing * STEP[game.slash_step], true)
			game.player_foot = point
			game.disengage_on_town_entry(previous)
			game.model.position = point
		game.equipment.effects.before_melee(kind, radius)
		for enemy: Dictionary in game._attack_targets():
			var offset: Vector2 = enemy.position - game.player_foot
			if offset.length() <= radius and (kind != "j" or offset.length() < 25 or offset.normalized().dot(game.facing) >= 0.15):
				if enemy.has("skill_index") and not game.get_node("Bosses").visible_path(game.player_foot, enemy.position): continue
				if not enemy.has("pot_bit") and not enemy.has("item") and enemy.hp > 0: hit = true
				damage(enemy, power, kind, Vector2.ZERO, impact)
		if hit and kind == "j" and game.slash_step == 2:
			var tide: bool = game.equipment.gems.active("tide", game.equipment.equipped)
			if tide and game.mana + 8 < game.MAX_MANA:
				game.equipment.effects.pulse(game.player_foot, "回潮珠", Color("#79dcff"))
			game.mana = minf(game.MAX_MANA, game.mana + (12.0 if tide else 8.0))
	game.model.strike(kind, game.facing, game.slash_step, hit)
	game.effects.append({"position": point, "radius": radius, "life": PixelVFX.LIFETIME + windup, "kind": kind, "facing": game.facing, "fx": art, "combo": game.slash_step})
	if game.equipment.effects.count("s2") >= 4: game.equipment.effects.flame_left = 0.58 + windup
	if windup > 0:
		game.effects[-1].mana_paid = cost
		game.effects[-1].scale = scale
		game.effects[-1].cooldown_paid = game.cooldowns[kind]
	else:
		if kind in ["j", "u"]: game.charms.echo(game, game.effects[-1], power)
		game.equipment.effects.after_attack(kind, radius)
	game._remove_dead()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	return true

func slash_art(weapon: String) -> String:
	game.slash_step = (game.slash_step + 1) % game.UNARMED_SLASHES.size() if game.slash_chain_left > 0.0 else 0
	game.slash_chain_left = game.SLASH_CHAIN_WINDOW
	if weapon != "":
		return "player-" + weapon.get_slice("-", 0)
	return game.UNARMED_SLASHES[game.slash_step]

func _clear_shot(point: Vector2) -> bool:
	if game.arena.active: return true
	if game.boss_room.active: return game.boss_room.BOUNDS.has_point(point)
	return Maps.walkable(game.region, point, 0)

# Keyboard aims at the nearest visible foe ahead. Mouse casts favour the pointer.
func spell_target(aim: Vector2, reach: float, empty_range: float) -> Vector2:
	var bosses: Node = game.get_node("Bosses")
	var origin: Vector2 = game.player_foot
	var best := INF
	var target := origin
	for enemy: Dictionary in game.combat_targets():
		var offset: Vector2 = enemy.position - origin
		var distance := offset.length()
		if distance > reach or offset.dot(aim) < 0 or enemy.hp <= 0: continue
		var score := distance
		if game.mouse_combat:
			var angle := absf(aim.angle_to(offset))
			if angle > PI / 5: continue
			score = angle * reach * 3.0 + distance
		if score < best and bosses.visible_path(origin, enemy.position):
			target = enemy.position
			best = score
	if best == INF:
		for step in range(16, int(empty_range) + 1, 16):
			var point := origin + aim * step
			if not _clear_shot(point): break
			target = point
	return target

func launch_dragon(effect: Dictionary) -> void:
	effect.origin = game.player_foot
	effect.position = spell_target(effect.facing, game.ATTACKS.p.reach, game.ATTACKS.p.empty_range)
	if effect.position != effect.origin:
		effect.facing = game.player_foot.direction_to(effect.position)
	game.sound_requested.emit("slash")

func release_spell(effect: Dictionary) -> void:
	game.equipment.effects.after_attack(effect.kind, effect.radius, effect.position)
	game.sound_requested.emit(game.ATTACKS[effect.kind].sound)
	if effect.kind == "i":
		effect.position = game.player_foot
		effect.facing = aim_direction(game.ATTACKS.i.reach, 18.0, effect.facing if game.mouse_combat else game.facing)
		game.charms.echo(game, effect, game.ATTACKS.i.damage)
		var angles: Array = [0.0, -0.10, 0.10] if game.equipment.effects.weapon() == "w03-prism-saber" else [0.0]
		for angle: float in angles:
			game.projectiles.append({"position": game.player_foot - Vector2(0, 30), "velocity": effect.facing.rotated(angle) * game.ATTACKS.i.speed,
				"damage": game.ATTACKS.i.damage if angle == 0 else ceili(game.ATTACKS.i.damage * 0.5),
				"life": game.PROJECTILE_LIFETIME, "fx": effect.fx, "pierced": [], "scale": effect.scale})
	elif effect.kind == "p":
		var bosses: Node = game.get_node("Bosses")
		for enemy: Dictionary in game._attack_targets():
			if effect.position.distance_to(enemy.position) > effect.radius: continue
			if not bosses.visible_path(effect.position, enemy.position): continue
			damage(enemy, game.ATTACKS.p.damage, "p", effect.facing, "impact-quake")
		game._remove_dead()
	else:
		if game.equipment.effects.weapon() == "w06-falling-crag":
			game.equipment.effects.queue_quake(effect.position, 110.0, 14)
		var primary: Dictionary = {}
		var nearest: float = INF
		for enemy: Dictionary in game._attack_targets():
			var distance: float = effect.position.distance_to(enemy.position)
			if distance > effect.radius or not game.get_node("Bosses").visible_path(effect.position, enemy.position): continue
			if not enemy.has("pot_bit") and not enemy.has("item") and enemy.hp > 0 and distance < nearest:
				primary = enemy
				nearest = distance
			damage(enemy, game.ATTACKS.o.damage, "o", Vector2.DOWN, "impact-bolt")
		if not primary.is_empty(): game.equipment.effects.chain_lightning(primary)
		game._remove_dead()

func damage(enemy: Dictionary, amount: int, kind: String = "", direction: Vector2 = Vector2.ZERO, impact: String = "impact-enemy") -> void:
	if enemy.has("item"):
		if kind in ["k", "i"] or game.get_node("Bosses").visible_path(game.player_foot, enemy.position):
			game.harvest.hit(game, enemy, amount, direction)
		return
	if enemy.has("pot_bit"):
		if kind in ["k", "i"] or game.get_node("Bosses").visible_path(game.player_foot, enemy.position):
			game.pots.smash(game, enemy, direction)
		return
	if int(enemy.hp) <= 0:
		return
	if game.equipment != null:
		amount += int(game.equipment.bonuses().attack)
		amount = game.equipment.effects.direct_damage(enemy, amount, kind)
	amount = ceili(amount * (1.0 if game.arena.active else game.buildings.multiplier("attack")) * game.supplies.multiplier("attack"))
	var counter: bool = game.counter_left > 0.0 and kind in ["j", "u"]
	if counter:
		game.counter_left = 0.0
		game.cooldowns.j = 0.0
		amount = ceili(amount * game.COUNTER_SCALE)
		game.equipment.effects.pulse(enemy.position, "看破反击", Color("#ffdb78"))
	if kind in ["k", "i"] and game.charms.has("ruins"):
		amount = ceili(amount * 1.12)
	if kind != "" and enemy.get("stagger_left", 0.0) > 0:
		amount = ceili(amount * 1.5 * (1.15 if game.charms.has("quarry") else 1.0))
	var hp_before: int = enemy.hp
	apply_enemy_damage(enemy, amount, "", direction, impact)
	var direct: int = hp_before - enemy.hp
	if kind != "":
		if direct > 0 and enemy.has("guard_phase"): game.guards.on_hit(enemy, kind, counter)
		game.charms.on_hit(game, enemy, counter)
		var broke := false
		if enemy.has("poise") and Bosses.POISE_DAMAGE.has(kind):
			var loss: int = Bosses.POISE_DAMAGE[kind]
			if kind == "j" and game.slash_step == 2: loss *= 2
			if kind in ["l", "o"] and game.charms.has("quarry"): loss = ceili(loss * 1.3)
			broke = game.get_node("Bosses").damage_poise(enemy, loss + (30 if counter else 0))
		if counter and not broke and enemy.hp > 0: game.companion.hammer(enemy)
		var strength: float = game.ATTACKS[kind].force
		if counter: strength += 3.0
		if kind == "j": strength += [0.0, 0.6, 2.0][game.slash_step]
		if enemy.has("skill_index"):
			strength += 0.5
		var contact: Vector2 = enemy.position - Vector2(0, 12 if kind == "l" else 68 if enemy.has("skill_index") else 34)
		game.enemy_feedback.strike(contact, Vector2.DOWN if kind == "l" else enemy.hit_direction, strength, kind in ["k", "o"], kind == "j" and game.slash_step == 2)
		enemy.flash += game.enemy_feedback.hitstop
	game.sound_requested.emit("hit")
	if game.equipment != null:
		game.equipment.effects.after_hit(enemy, kind, hp_before, direct)

func apply_enemy_damage(enemy: Dictionary, amount: int, ailment: String = "", direction: Vector2 = Vector2.ZERO, impact: String = "impact-enemy") -> void:
	if enemy.has("affix"): amount = game.world_events.absorb_hit(amount)
	var before := int(enemy.hp)
	enemy.hp = maxi(0, before - amount)
	if enemy.has("skill_index") and enemy.hp < before:
		game.get_node("Bosses").record_hit(enemy, before)
	enemy.flash = EnemyFeedback.HIT_FLASH
	if direction == Vector2.ZERO:
		direction = game.player_foot.direction_to(enemy.position)
	enemy["hit_direction"] = game.facing if direction == Vector2.ZERO else direction
	game.enemy_feedback.record(enemy, enemy.hit_direction, ailment, impact, before - enemy.hp)

func take_enemy_hit(amount: int, ailment: String = "", direction: Vector2 = Vector2.ZERO) -> int:
	if game.in_safe_zone() or game.hurt_timer > 0:
		return 0
	if game.dodge_age < game.DODGE_SAFE + (0.03 if game.charms.has("causeway") else 0.0):
		if not game.dodge_success:
			game.dodge_success = true
			perfect_left = PERFECT_TIME
			game.perfect_flash.queue_redraw()
			game.mana = minf(game.MAX_MANA, game.mana + game.COUNTER_MANA + (10 if game.charms.has("refuge") else 0))
			if game.health < 100 and game.equipment.gems.active("ember", game.equipment.equipped):
				var healing := mini(4, 100 - game.health)
				game.health += healing
				game.equipment.effects.pulse(game.player_foot, "烬心石 +%d生命" % healing, Color("#ffbc86"), "status-heal")
			game.counter_left = 2.0 if game.charms.has("refuge") else game.COUNTER_WINDOW
			game.sound_requested.emit("evade_counter")
		return 0
	var damage := incoming_damage(amount)
	game.hurt_timer = 1.0
	if damage > 0:
		if direction == Vector2.ZERO:
			direction = -game.facing
		game.enemy_feedback.strike(game.player_foot - Vector2(0, 53), direction, 4.5)
		game.enemy_feedback.splatter(game.player_foot, direction, 53.0, damage >= 20)
		game.player_hit_angle = direction.angle()
		game.player_hit_left = game.PLAYER_HIT_DURATION
		game.model.modulate = Color("#ff9c8c")
		game.status_canvas.queue_redraw()
		if ailment != "":
			game.show_player_ailment(ailment, 0.96)
		lose_health(damage)
	return damage

func lose_health(damage: int) -> void:
	game._finish_hint(game.Hint.EVADE)
	game.enemy_feedback.damage_number(game.player_foot, 105, mini(game.health, damage), EnemyFeedback.NumberStyle.HURT)
	game.health = maxi(0, game.health - damage)
	if game.health > 0 or game.inventory.get("spirit_talisman", 0) == 0: return
	game.inventory.spirit_talisman -= 1
	game.health = 45
	game.hurt_timer = 2.0
	game.player_ailments.clear()
	game.equipment.effects.pulse(game.player_foot, "替身符护身 · 生命 45", Color("#ffe09b"), "status-shield")
	game.sound_requested.emit("talisman_break")
	game.persistence.request_save()
	game._refresh_ui()

func incoming_damage(amount: int) -> int:
	if game.buildings != null:
		amount = maxi(1, ceili(amount * game.buildings.multiplier("incoming")))
	return game.supplies.absorb(game.equipment.effects.incoming_damage(amount))

func tick_projectiles(delta: float) -> void:
	for i in range(game.projectiles.size() - 1, -1, -1):
		var shot: Dictionary = game.projectiles[i]
		var start: Vector2 = shot.position
		shot.position += shot.velocity * minf(delta, shot.life)
		shot.life -= delta
		# Sweep the whole segment so fast shots cannot cross an obstacle between frames.
		var blocked := false
		for sample in range(1, maxi(1, ceili(start.distance_to(shot.position) / 12.0)) + 1):
			var count := maxi(1, ceili(start.distance_to(shot.position) / 12.0))
			if not _clear_shot(start.lerp(shot.position, float(sample) / count)):
				shot.position = start.lerp(shot.position, float(sample - 1) / count)
				blocked = true
				break
		var hit: Dictionary = {}
		var nearest := INF
		for enemy: Dictionary in (game.combat_targets() if shot.has("secondary") else game._attack_targets()):
			var center: Vector2 = enemy.position - Vector2(0, float(enemy.get("hit_height", 30)))
			var closest := Geometry2D.get_closest_point_to_segment(center, start, shot.position)
			if int(enemy.hp) <= 0 or center.distance_to(closest) > float(enemy.get("hit_radius", 28)) * shot.get("scale", 1.0): continue
			if shot.fx == "attack-arrow":
				if enemy not in shot.pierced:
					shot.pierced.append(enemy)
					if shot.has("secondary"):
						game.equipment.effects.secondary_damage(enemy, shot.damage, shot.secondary, Color("#a7f9ff"), "", "impact-bolt")
					else:
						damage(enemy, shot.damage, "i", shot.velocity.normalized())
			elif start.distance_to(closest) < nearest:
				hit = enemy
				nearest = start.distance_to(closest)
		if not hit.is_empty():
			var impact := "impact-bolt-prism" if shot.fx == "attack-bolt-prism" else "impact-bolt"
			damage(hit, int(game.ATTACKS.k.damage), "k", shot.velocity.normalized(), impact)
			shot.life = 0.0
		if blocked or float(shot.life) <= 0 or not _clear_shot(shot.position):
			game.projectiles.remove_at(i)
	game._remove_dead()
