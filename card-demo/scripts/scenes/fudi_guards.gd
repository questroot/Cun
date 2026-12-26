extends Node
## Field attacks lock their aim. Travel cancels attacks and shots.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const PixelVFX = preload("res://scripts/scenes/pixel_vfx.gd")
const NAMES := {"melee": "蓄力守卫", "ranged": "投石守卫", "charger": "冲锋守卫",
	"thorn": "荆棘花妖", "moth": "灯翅妖蛾", "crab": "铜钳岩蟹", "jelly": "潮铃水母", "wolf": "霜牙狼", "drake": "炭火蜥"}
const STONES := ["melee", "ranged", "charger"]
const BEASTS := ["thorn", "moth", "crab", "jelly", "wolf", "drake"]
const KINDS := STONES + BEASTS
# First three slots teach the original attacks. The other slots follow the habitat.
const LOCAL := {
	"grove": ["thorn"], "post": ["moth", "thorn"], "quarry": ["crab", "drake"],
	"ruins": ["jelly", "moth", "crab"], "refuge": ["wolf", "thorn", "moth"],
	"wetland": ["jelly", "crab", "thorn"], "causeway": ["crab", "moth", "jelly"],
	"kilnwood": ["drake", "thorn", "moth", "drake"], "archive": ["moth", "jelly", "wolf", "crab"],
	"snowridge": ["wolf", "crab", "jelly", "wolf", "moth"],
}
const BAR_OFFSET := Vector2(28, 112)
const SIGHT_RANGE := 420.0
const SHOT_SPEED := 310.0
const SHOT_LIFE := 1.6
const WINDUP := {"melee": 0.65, "ranged": 0.65, "charger": 0.9,
	"thorn": 0.95, "moth": 0.85, "crab": 0.72, "jelly": 1.05, "wolf": 0.6, "drake": 0.9}
const REACH := {"melee": 95.0, "ranged": 340.0, "charger": 260.0,
	"thorn": 300.0, "moth": 320.0, "crab": 150.0, "jelly": 175.0, "wolf": 220.0, "drake": 270.0}
const RADIUS := {"melee": 66.0, "thorn": 78.0, "wolf": 72.0}
const BITE_ANGLE := PI * 0.36
const INNER_RING := 72.0
const FLAME_WIDTH := 36.0
const SPREAD := [-0.34, 0.0, 0.34]
const LEAP := 0.32
const RECOVERY := 1.3
const MUTANT_RELEASE := 0.49
const HIT_AILMENTS := {"heat": "status-burn", "snow": "status-freeze", "storm": "status-stun"}
var game
var shots: Array[Dictionary] = []
var shot_impacts: Array[Dictionary] = []

static func create(point: Vector2, behavior: String) -> Dictionary:
	var enemy := {"position": point, "home": point, "hp": 60, "max_hp": 60, "flash": 0.0, "behavior": behavior, "speed": 76.0, "damage": 10, "weather": "clear", "name": "石灵"}
	reset(enemy)
	return enemy

func _ready() -> void:
	game = get_parent()
	game.world_canvas.draw.connect(draw_world)

static func reset(enemy: Dictionary) -> void:
	enemy.merge({"guard_phase": "idle", "guard_left": 1.0, "guard_target": enemy.position, "guard_direction": Vector2.RIGHT, "guard_hit": false}, true)
	reset_walk(enemy)

static func reset_walk(enemy: Dictionary) -> void:
	enemy["stride"] = 0.0
	enemy["walking"] = false
	enemy["attack_fx"] = 0.0
	if not enemy.has("behavior"):
		enemy["technique"] = int(enemy.home.x) % 3
		enemy["prepare"] = -1

static func step(enemy: Dictionary, previous: Vector2) -> void:
	var distance: float = previous.distance_to(enemy.position)
	enemy.walking = distance > 0.0
	enemy.stride = fmod(enemy.stride + distance, 48.0)

static func pose(enemy: Dictionary, clock: float) -> int:
	# Frame ranges in pixel-art/fudi-ecology/guards.py. Keep the attack tied to its warning.
	if enemy.has("behavior"):
		if enemy.guard_phase == "windup":
			return 14 + mini(3, floori(4 * (1.0 - enemy.guard_left / WINDUP[enemy.behavior])))
		if enemy.guard_phase == "charge":
			return 18 + floori((0.36 - enemy.guard_left) / 0.045) % 4
		if enemy.guard_phase == "leap":
			return 18 + mini(3, floori(4 * (1.0 - enemy.guard_left / LEAP)))
		if enemy.guard_phase == "recover":
			var elapsed := RECOVERY - float(enemy.guard_left)
			if enemy.behavior not in ["charger", "wolf"]: elapsed -= 0.32
			if elapsed >= 0 and elapsed < 0.72: return 28 + floori(elapsed / 0.12)
	var age: float = PixelVFX.LIFETIME - enemy.attack_fx
	if not enemy.has("behavior"):
		if age < MUTANT_RELEASE: return 28 + ((enemy.technique + 2) % 3) * 10 + 3 + mini(6, floori(age / 0.07))
		if enemy.prepare >= 0: return 28 + enemy.technique * 10 + enemy.prepare
	if age < 0.32 and enemy.get("behavior") not in ["charger", "wolf"]:
		return 18 + floori(age / 0.08)
	if enemy.walking:
		return 6 + floori(enemy.stride / 6.0)
	return floori(clock * 4.8 + enemy.home.x) % 6

static func lift(enemy: Dictionary) -> float:
	return roundf(60.0 * sin(PI * enemy.guard_left / LEAP)) if enemy.get("guard_phase") == "leap" else 0.0

static func show_health(enemy: Dictionary, player: Vector2) -> bool:
	return enemy.hp < enemy.max_hp or enemy.guard_phase != "idle" or player.distance_to(enemy.position) <= SIGHT_RANGE

func enter_region() -> void:
	shots.clear()
	shot_impacts.clear()
	for enemy: Dictionary in game.states[game.region].enemies: reset(enemy)

func tick(delta: float) -> void:
	if game._paused() or game.finished or delta <= 0: return
	for enemy: Dictionary in game.current_guards():
		if enemy.hp <= 0 or game.equipment.effects.paralyzed(enemy): continue
		enemy.flash = maxf(0, float(enemy.flash) - delta)
		enemy.attack_fx = maxf(0, enemy.attack_fx - delta)
		var attack_step := minf(delta, float(enemy.guard_left))
		enemy.guard_left = maxf(0, float(enemy.guard_left) - delta)
		var target: Vector2 = game.charms.guard_target(game, enemy)
		var offset := target - Vector2(enemy.position)
		var slow: float = game.equipment.effects.enemy_speed_scale(enemy)
		match enemy.guard_phase:
			"windup":
				if enemy.guard_left == 0: release(enemy)
			"leap":
				enemy.position = enemy.position.lerp(enemy.guard_target, attack_step / (enemy.guard_left + attack_step))
				if enemy.guard_left == 0:
					impact(enemy)
			"charge":
				var start: Vector2 = enemy.position
				enemy.position = game.move_world(start, enemy.guard_direction * 620.0 * slow * attack_step)
				var nearest := Geometry2D.get_closest_point_to_segment(game.player_foot, start, enemy.position)
				if not enemy.guard_hit and nearest.distance_to(game.player_foot) <= 32:
					hit(enemy.damage, enemy.weather, enemy.guard_direction)
					enemy.guard_hit = true
				if enemy.guard_left == 0 or enemy.position.distance_to(start) < 1: recover(enemy)
			"recover":
				if enemy.guard_left == 0: enemy.guard_phase = "idle"
			"idle":
				enemy.walking = false
				if offset.length() > SIGHT_RANGE or not game.get_node("Bosses").visible_path(enemy.position, target): continue
				var previous: Vector2 = enemy.position
				var reach: float = REACH[enemy.behavior]
				if enemy.behavior == "jelly" and offset.length() < INNER_RING:
					enemy.position = game.move_world(enemy.position, -offset.normalized() * float(enemy.speed) * slow * delta)
				elif offset.length() <= reach and enemy.guard_left == 0:
					enemy.guard_phase = "windup"
					enemy.guard_left = WINDUP[enemy.behavior]
					enemy.guard_direction = offset.normalized() if offset.length() > 0 else Vector2.RIGHT
					match enemy.behavior:
						"melee": enemy.guard_target = enemy.position + enemy.guard_direction * 45.0
						"thorn": enemy.guard_target = target
						"wolf": enemy.guard_target = _clear_path(enemy.position, offset, 22)
						"drake": enemy.guard_target = _clear_path(enemy.position, enemy.guard_direction * reach, 0)
						_: enemy.guard_target = enemy.position + enemy.guard_direction * reach
				elif offset.length() > reach * 0.8:
					enemy.position = game.move_world(enemy.position, offset.normalized() * float(enemy.speed) * slow * delta)
				elif enemy.behavior in ["ranged", "moth", "thorn"] and offset.length() < 140:
					enemy.position = game.move_world(enemy.position, -offset.normalized() * float(enemy.speed) * slow * delta)
				step(enemy, previous)
	for i in range(shot_impacts.size() - 1, -1, -1):
		shot_impacts[i].life -= delta
		if float(shot_impacts[i].life) <= 0.0:
			shot_impacts.remove_at(i)
	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		if shot.owner.hp <= 0:
			shots.remove_at(i)
			continue
		var start: Vector2 = shot.position
		var end: Vector2 = start + shot.velocity * minf(delta, shot.life)
		var distance: float = start.distance_to(end)
		# Sweep in order: a wall before the player absorbs the shot.
		var stopped := false
		var hit_player := false
		for sample in range(1, maxi(1, ceili(distance / 8.0)) + 1):
			shot.position = start.lerp(end, float(sample) / maxi(1, ceili(distance / 8.0)))
			if not Maps.walkable(game.region, shot.position, 0):
				stopped = true
				break
			if shot.position.distance_to(game.player_foot) <= 22:
				hit(shot.damage, shot.weather, shot.velocity.normalized())
				hit_player = true
				stopped = true
				break
		shot.life -= delta
		if stopped:
			shot_impacts.append({"position": shot.position, "direction": shot.velocity.normalized(),
				"weather": shot.weather, "hit_player": hit_player, "life": PixelVFX.LIFETIME})
		if stopped or shot.life <= 0: shots.remove_at(i)
	if game.health <= 0: game._end_round(false)

func _clear_path(start: Vector2, offset: Vector2, margin: int) -> Vector2:
	# Lock the reachable endpoint before drawing the warning. Never shift it on impact.
	var point := start
	var steps := ceili(offset.length() / 6.0)
	for i in steps:
		var next := start + offset * ((i + 1.0) / steps)
		if not Maps.walkable(game.region, next, margin): break
		point = next
	return point

func release(enemy: Dictionary) -> void:
	if enemy.behavior == "wolf":
		enemy.guard_phase = "leap"
		enemy.guard_left = LEAP
		return
	if enemy.behavior == "charger":
		enemy.guard_phase = "charge"
		enemy.guard_left = 0.36
		return
	impact(enemy)

func impact(enemy: Dictionary) -> void:
	enemy["attack_fx"] = PixelVFX.LIFETIME
	enemy["attack_weather"] = enemy.weather
	enemy["attack_point"] = enemy.position if enemy.behavior == "ranged" else enemy.guard_target
	var offset: Vector2 = game.player_foot - enemy.position
	var connects := false
	match enemy.behavior:
		"melee", "thorn", "wolf":
			connects = game.player_foot.distance_to(enemy.guard_target) <= RADIUS[enemy.behavior]
		"ranged", "moth":
			for angle: float in (SPREAD if enemy.behavior == "moth" else [0.0]):
				shots.append({"owner": enemy, "position": enemy.position, "velocity": enemy.guard_direction.rotated(angle) * SHOT_SPEED,
					"damage": enemy.damage, "life": SHOT_LIFE, "weather": enemy.weather})
		"crab":
			connects = offset.length() <= REACH.crab and absf(enemy.guard_direction.angle_to(offset)) <= BITE_ANGLE
		"jelly":
			connects = offset.length() >= INNER_RING and offset.length() <= REACH.jelly
		"drake":
			var nearest := Geometry2D.get_closest_point_to_segment(game.player_foot, enemy.position, enemy.guard_target)
			connects = nearest.distance_to(game.player_foot) <= FLAME_WIDTH
	if connects and game.get_node("Bosses").visible_path(enemy.position, game.player_foot):
		hit(enemy.damage, enemy.weather, enemy.guard_direction)
	recover(enemy)

func recover(enemy: Dictionary) -> void:
	enemy.guard_phase = "recover"
	enemy.guard_left = RECOVERY

func hit(amount: int, weather: String, direction: Vector2) -> void:
	game.take_enemy_hit(amount, HIT_AILMENTS.get(weather, ""), direction)

func play_visible() -> Array:
	var warnings: Array = []
	if game._paused() or game.finished: return warnings
	for enemy: Dictionary in game.current_guards():
		if enemy.hp <= 0 or enemy.guard_phase not in ["windup", "leap"]: continue
		if not game.fog.in_sight(enemy.position): continue
		var bounds := Rect2(enemy.position, Vector2.ZERO)
		match enemy.behavior:
			"melee", "thorn", "wolf":
				if not game.fog.in_sight(enemy.guard_target): continue
				bounds = Rect2(enemy.guard_target, Vector2.ZERO).grow(RADIUS[enemy.behavior])
			"crab":
				for point in _claw(enemy): bounds = bounds.expand(point)
			"jelly":
				bounds = bounds.grow(REACH.jelly)
			"drake":
				bounds = bounds.expand(enemy.guard_target).grow(FLAME_WIDTH)
			"moth":
				for angle: float in SPREAD:
					bounds = bounds.expand(enemy.position + enemy.guard_direction.rotated(angle) * SHOT_SPEED * SHOT_LIFE)
				bounds = bounds.grow(22)
			_:
				var side: Vector2 = enemy.guard_direction.orthogonal() * (32 if enemy.behavior == "charger" else 22)
				var end: Vector2 = enemy.position + enemy.guard_direction * (225 if enemy.behavior == "charger" else SHOT_SPEED * SHOT_LIFE)
				bounds = Rect2(enemy.position + side, Vector2.ZERO).expand(enemy.position - side).expand(end + side).expand(end - side)
				bounds = bounds.grow(32 if enemy.behavior == "charger" else 22)
		var clipped: Rect2 = game.ARENA.intersection(Rect2(game.world_to_screen(bounds.position), bounds.size * game.WORLD_ZOOM))
		if clipped.has_area(): warnings.append({"appearance": NAMES[enemy.behavior] + "的黄色攻击预警", "visible_bounds": {"x": clipped.position.x, "y": clipped.position.y, "width": clipped.size.x, "height": clipped.size.y}})
	return warnings

static func _claw(enemy: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array([enemy.position])
	for i in 21:
		points.append(enemy.position + enemy.guard_direction.rotated(BITE_ANGLE * (i / 10.0 - 1.0)) * REACH.crab)
	return points

static func _lane(canvas: Control, source: Vector2, end: Vector2, radius: float, progress: float) -> void:
	var direction := source.direction_to(end)
	var side := direction.orthogonal() * radius
	var shade := Color(1, 0.55, 0.2, 0.26)
	PixelVFX.cue_fill(canvas, PackedVector2Array([source + side, end + side, end - side, source - side]), shade)
	PixelVFX.cue_circle(canvas, end, radius, shade)
	PixelVFX.cue_segment(canvas, source, end, 4.0, Color("#ffd389"))
	var head := source.lerp(end, lerpf(0.12, 0.90, progress))
	var tail := head - direction * 15.0
	for sign: float in [-1.0, 1.0]:
		PixelVFX.cue_segment(canvas, tail + side * 0.52 * sign, head, 3.0, Color("#fff1c9"))

static func _warning(canvas: Control, enemy: Dictionary) -> void:
	const EDGE := Color("#ffd389")
	const HOT := Color("#fff1c9")
	const SHADE := Color(1, 0.55, 0.2, 0.25)
	var point: Vector2 = enemy.position
	var direction: Vector2 = enemy.guard_direction
	var progress := 1.0 if enemy.guard_phase == "leap" else 1.0 - float(enemy.guard_left) / float(WINDUP[enemy.behavior])
	match enemy.behavior:
		"melee", "thorn", "wolf":
			var radius: float = RADIUS[enemy.behavior]
			var start := direction.angle() - PI * 0.5
			PixelVFX.cue_circle(canvas, enemy.guard_target, radius, SHADE)
			PixelVFX.cue_arc(canvas, enemy.guard_target, radius, 0.0, TAU, 4.0, EDGE)
			PixelVFX.cue_arc(canvas, enemy.guard_target, radius - 9, start, start + maxf(0.02, progress * TAU), 3.0, HOT)
		"crab":
			var points := _claw(enemy)
			PixelVFX.cue_fill(canvas, points, SHADE)
			PixelVFX.cue_segment(canvas, point, points[1], 3, EDGE)
			PixelVFX.cue_segment(canvas, point, points[-1], 3, EDGE)
			PixelVFX.cue_arc(canvas, point, REACH.crab, direction.angle() - BITE_ANGLE, direction.angle() + BITE_ANGLE, 4, EDGE)
			PixelVFX.cue_arc(canvas, point, lerpf(20, REACH.crab, progress), direction.angle() - BITE_ANGLE, direction.angle() + BITE_ANGLE, 3, HOT)
		"jelly":
			var width: float = REACH.jelly - INNER_RING
			PixelVFX.cue_arc(canvas, point, INNER_RING + width / 2, 0, TAU, width, SHADE)
			for radius: float in [INNER_RING, REACH.jelly]:
				PixelVFX.cue_arc(canvas, point, radius, 0, TAU, 4, EDGE)
			PixelVFX.cue_arc(canvas, point, INNER_RING + width * progress, 0, TAU, 3, HOT)
		"drake":
			_lane(canvas, point, enemy.guard_target, FLAME_WIDTH, progress)
			PixelVFX.cue_circle(canvas, point, FLAME_WIDTH, SHADE)
		"charger":
			_lane(canvas, point, point + direction * 225, 32, progress)
		"ranged", "moth":
			PixelVFX.cue_circle(canvas, point, 22, SHADE)
			for angle: float in (SPREAD if enemy.behavior == "moth" else [0.0]):
				_lane(canvas, point, point + direction.rotated(angle) * SHOT_SPEED * SHOT_LIFE, 22, progress)

func draw_world() -> void:
	var canvas: Control = game.world_canvas
	for enemy: Dictionary in game.current_guards():
		if enemy.hp <= 0: continue
		_draw_release(canvas, enemy)
		if not show_health(enemy, game.player_foot): continue
		var aiming: bool = enemy.guard_phase in ["windup", "leap"]
		var color := Color("#ffd389") if aiming else Color("#c0d9d5")
		var title: String = NAMES[enemy.behavior] if aiming else enemy.name
		if not enemy.has("affix"):
			game.draw_field_label(enemy.position - Vector2(0, BAR_OFFSET.y + lift(enemy) + 9), title, 16, color)
		if aiming: _warning(canvas, enemy)
	for shot: Dictionary in shots:
		var stone: Vector2 = shot.position - Vector2(0, 18)
		var age := SHOT_LIFE - float(shot.life)
		if shot.owner.behavior == "moth":
			PixelVFX.draw(canvas, "H02-seed", stone, age * 2.0, Vector2.ONE, shot.velocity.angle(), Color("#ffe08e"), true)
			canvas.draw_circle(stone, 8, Color("#ff8f3b"))
			canvas.draw_circle(stone, 5, Color("#fff8bb"))
		else:
			PixelVFX.draw(canvas, "guard-stone", stone, age * 2.0, Vector2.ONE, shot.velocity.angle(), Color.WHITE, true)
		if shot.weather == "storm":
			PixelVFX.draw_lightning(canvas, PixelVFX.Bolt.STONE, stone, fmod(age, 0.48))
	for impact: Dictionary in shot_impacts:
		var age := PixelVFX.LIFETIME - float(impact.life)
		PixelVFX.draw(canvas, "guard-chip", impact.position - Vector2(0, 14), age, Vector2.ONE, impact.direction.angle())
		if impact.weather == "storm":
			PixelVFX.draw_lightning(canvas, PixelVFX.Bolt.SPARKS, impact.position - Vector2(0, 14), age)
		elif impact.hit_player:
			PixelVFX.draw(canvas, "guard-" + str(impact.weather), impact.position, age, Vector2.ONE)

func _draw_release(canvas: Control, enemy: Dictionary) -> void:
	var direction: Vector2 = enemy.guard_direction
	if enemy.behavior == "charger":
		if enemy.guard_phase == "charge":
			PixelVFX.draw(canvas, "guard-wake", enemy.position - direction * 28.0, (0.36 - float(enemy.guard_left)) * 3.0,
				Vector2(2, 1), direction.angle(), Color.WHITE, true)
			if enemy.weather == "storm":
				PixelVFX.draw_lightning(canvas, PixelVFX.Bolt.CHARGE, enemy.position - Vector2(0, 24), 0.36 - float(enemy.guard_left))
		elif enemy.guard_phase == "recover":
			var skid_age := RECOVERY - float(enemy.guard_left)
			if skid_age < PixelVFX.LIFETIME:
				PixelVFX.draw(canvas, "guard-skid", enemy.position, skid_age, Vector2(2, 1), direction.angle())
		return
	var left: float = enemy.attack_fx
	if left <= 0.0:
		return
	var age := PixelVFX.LIFETIME - left
	var point: Vector2 = enemy.attack_point
	var origin: Vector2 = enemy.position
	if enemy.behavior in ["ranged", "moth"]:
		PixelVFX.draw(canvas, "guard-throw", origin + direction * 18.0 - Vector2(0, 22), age, Vector2.ONE, direction.angle())
	elif enemy.behavior == "thorn":
		PixelVFX.draw(canvas, "H02-grove", point, age, Vector2.ONE * 2)
		for i in 3:
			var root := point + Vector2.from_angle(i * TAU / 3.0) * 34
			PixelVFX.draw(canvas, "H02-vine", root - Vector2(0, 24), age, Vector2.ONE, i * 0.28 - 0.28)
	elif enemy.behavior == "crab":
		for angle: float in [-0.5, 0.5]:
			PixelVFX.draw(canvas, "guard-swipe", origin + direction.rotated(angle) * 80, age, Vector2.ONE * 2, direction.angle() - angle)
	elif enemy.behavior == "jelly":
		var radius := lerpf(INNER_RING, REACH.jelly, ease(age / PixelVFX.LIFETIME, 0.3))
		PixelVFX.cue_arc(canvas, origin, radius, 0, TAU, 9, Color(0.35, 0.86, 1, left))
		for i in 10:
			PixelVFX.draw_lightning(canvas, PixelVFX.Bolt.SPARKS, origin + Vector2.from_angle(i * TAU / 10) * radius, age)
	elif enemy.behavior == "wolf":
		PixelVFX.draw(canvas, "H05-frost", point, age, Vector2.ONE * 2)
	elif enemy.behavior == "drake":
		for i in 6:
			var flame := origin.lerp(point, (i + 1) / 6.0)
			PixelVFX.draw(canvas, "guard-heat", flame - Vector2(0, 16), maxf(age - 0.02 * i, 0), Vector2.ONE, direction.angle())
	else:
		if enemy.attack_weather == "storm":
			PixelVFX.draw_lightning(canvas, PixelVFX.Bolt.FIST, point, age)
		else:
			PixelVFX.draw(canvas, "guard-" + str(enemy.attack_weather), point, age, Vector2.ONE * 2)
		PixelVFX.draw(canvas, "guard-swipe", point - Vector2(0, 20), age, Vector2.ONE, direction.angle())
