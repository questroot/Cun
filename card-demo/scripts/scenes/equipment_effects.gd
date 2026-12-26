extends Node
## Combat-only timers use active game time; secondary damage never triggers procs.
const Catalog = preload("res://scripts/scenes/equipment_catalog.gd")
const PixelVFX = preload("res://scripts/scenes/pixel_vfx.gd")
const Fire = preload("res://scripts/scenes/fudi_fire.gd")
var gear
var game
var elapsed := 0.0
var heal_ready := 0.0
var heal_glow := 0.0
var flame_left := 0.0
var echo_ready := 0.0
var fire_ready := 0.0
var shield_charge := 0.0
var shield_points := 0
var pending: Array[Dictionary] = []
var burns: Array[Dictionary] = []
var impaired: Array[Dictionary] = []
var visuals: Array[Dictionary] = []
var banner: Label
var notice := ""
var notice_left := 0.0

func _ready() -> void:
	gear = get_parent()
	game = gear.game
	game.world_canvas.draw.connect(draw_world)
	game.status_canvas.draw.connect(draw_fire.bind(game.status_canvas, true))
	banner = Label.new()
	banner.position = Vector2(350, 191)
	banner.add_theme_font_size_override("font_size", 15)
	banner.add_theme_color_override("font_color", Color("#f0d28e"))
	game.add_child(banner)

func count(id: String) -> int:
	return int(Catalog.set_counts(gear.equipped).get(id, 0))

func weapon() -> String:
	return Catalog.Loot.base_item(gear.equipped.get("weapon", ""))

func cooldown_scale() -> float:
	if count("s4") >= 4: return 0.88
	return 0.85 if count("s1") >= 4 else 1.0

func attack_radius(kind: String, base: float) -> float:
	if kind == "l" and count("s2") >= 5: return base + 50.0
	if weapon() == "w05-bone-halberd":
		if kind == "j": return base + 70.0
		if kind == "u": return base + 36.0
	return base

func _executes(target: Dictionary, hp: int) -> bool:
	return weapon() == "w02-ruinsplitter" and float(hp) / float(target.get("max_hp", 60)) <= 0.35

func set_damage(kind: String) -> int:
	if kind in ["k", "i", "o"] and count("s4") >= 5: return 10
	if kind in ["j", "l", "u"] and count("s5") >= 5: return 10
	if kind in ["l", "u"] and count("s2") >= 5:
		return 12 if kind == "l" else 8
	return 0

func direct_damage(target: Dictionary, amount: int, kind: String) -> int:
	amount += set_damage(kind)
	if kind != "" and _executes(target, target.hp):
		amount = ceili(amount * 1.6)
		pulse(target.position, "破墟斩", Color("#ffc391"), "proc-execute")
	return amount

func incoming_damage(amount: int) -> int:
	# Defense has diminishing returns: 20 / 40 / 80 gives 33% / 50% / 67%.
	# Even maximum fusion retains a reason to avoid a boss attack.
	var damage := armor_damage(amount, int(gear.bonuses().defense))
	if count("s3") >= 4:
		damage = maxi(1, ceili(damage * 0.8))
	if shield_points > 0 and count("s3") >= 5:
		var absorbed := mini(shield_points, damage)
		shield_points -= absorbed
		damage -= absorbed
		pulse(game.player_foot, "镜潮吸收 %d" % absorbed, Color("#9ae7ff"))
	return damage

static func armor_damage(amount: int, defense: int) -> int:
	return maxi(1, ceili(amount * maxf(0.30, 40.0 / (float(maxi(0, defense)) + 40.0))))

func after_hit(target: Dictionary, kind: String, hp_before: int, direct: int) -> void:
	if kind == "" or game.health <= 0:
		return
	if count("s1") >= 5 and elapsed + 0.000001 >= heal_ready and game.health < 100:
		var healing := mini(4, 100 - int(game.health))
		game.health = mini(100, game.health + 4)
		heal_ready = elapsed + 1.0
		heal_glow = 0.8
		pulse(game.player_foot, "追归 +%d生命" % healing, Color("#9fe0ad"))
	if int(target.hp) <= 0:
		if _executes(target, hp_before):
			game.mana = minf(game.MAX_MANA, game.mana + 8)
		return
	if kind == "l":
		_shatter(target, direct)
		if target.hp <= 0: return
	if kind in ["l", "o"] and game.world_events.chilling():
		_impair(target, "chill_until", 1.5)
	if count("s2") >= 4:
		var burning := _ignite(target)
		if (kind == "u" and burning) or game.get_node("Weather").current_weather(game.region) == "wind":
			_fire_whirl(target)
	elif kind == "u" and burns.any(func(burn): return is_same(burn.target, target)):
		_fire_whirl(target)
	if target.hp <= 0: return
	if kind in ["j", "u"] and weapon() == "w01-ashen-echo" and elapsed + 0.000001 >= echo_ready:
		echo_ready = elapsed + 2.0
		flame_left = 0.58
		pending.append({"kind": "echo", "target": target, "at": elapsed + 0.35})
	if kind in ["j", "u"] and weapon() == "w05-bone-halberd":
		_impair(target, "gear_slow_until", 2.0)
		pulse(target.position, "骨枝缚根", Color("#a9db9a"), "H02-grove")

func _impair(target: Dictionary, key: String, duration: float) -> void:
	target[key] = elapsed + duration
	if not impaired.any(func(other): return is_same(other, target)): impaired.append(target)

func paralyzed(target: Dictionary) -> bool:
	return target.get("shock_until", 0.0) > elapsed

func chain_lightning(primary: Dictionary) -> void:
	var source: Vector2 = primary.position
	if not game.get_node("Weather").is_wet_combat(game.region, source): return
	var candidates: Array[Dictionary] = []
	for enemy: Dictionary in game.combat_targets():
		if enemy.hp > 0 and not is_same(enemy, primary) and source.distance_to(enemy.position) <= 220:
			candidates.append(enemy)
	candidates.sort_custom(func(a, b): return source.distance_squared_to(a.position) < source.distance_squared_to(b.position))
	var limit := 3 if game.charms.has("wetland") else 2
	for i in mini(limit, candidates.size()):
		var enemy := candidates[i]
		secondary_damage(enemy, 28, "感电连锁", Color("#9cdfff"), "", "impact-bolt")
		visuals.back()["arc_from"] = source
		if enemy.has("skill_index"):
			game.get_node("Bosses").damage_poise(enemy, 18)
		elif enemy.hp > 0:
			_impair(enemy, "shock_until", 0.8)

func _ignite(target: Dictionary) -> bool:
	for burn: Dictionary in burns:
		if is_same(burn.target, target):
			# Refresh duration without postponing the next damage tick.
			burn.until = elapsed + 3.0
			return true
	burns.append({"target": target, "next": elapsed + 1.0, "until": elapsed + 3.0})
	return false

func _fire_damage(amount: int) -> int:
	return ceili(amount * 1.2) if game.charms.has("kilnwood") else amount

func _fire_whirl(target: Dictionary) -> void:
	if elapsed < fire_ready: return
	fire_ready = elapsed + 1.5
	pulse(target.position, "风火卷", Color("#ffb46a"), "fire-whirl", 165)
	for enemy: Dictionary in game.combat_targets():
		if enemy.hp <= 0 or target.position.distance_to(enemy.position) > 165: continue
		_ignite(enemy)
		secondary_damage(enemy, _fire_damage(24), "爆燃", Color("#ff9760"), "status-burn", "proc-echo")

func _shatter(target: Dictionary, amount: int) -> void:
	if amount <= 0 or target.hp <= 0: return
	if enemy_speed_scale(target) == 1.0 and game.get_node("Weather").current_weather(game.region) != "snow": return
	var bonus := ceili(amount * 0.35 * (1.15 if game.charms.has("snowridge") else 1.0))
	secondary_damage(target, mini(35, bonus), "碎冰重击", Color("#acebff"), "status-freeze", "status-freeze")

func after_attack(kind: String, radius: float, windup: float) -> void:
	if count("s2") >= 4:
		flame_left = 0.58 + windup
	if kind == "l" and weapon() == "w06-falling-crag":
		queue_quake(game.player_foot, radius, 18)

func queue_quake(point: Vector2, radius: float, damage: int) -> void:
	pending.append({"kind": "quake", "position": point, "radius": radius, "damage": damage, "at": elapsed + 0.45})

func enemy_speed_scale(target: Dictionary) -> float:
	if target.get("gear_slow_until", 0.0) > elapsed: return 0.65
	return 0.85 if target.get("chill_until", 0.0) > elapsed else 1.0

func loadout_changed() -> void:
	clear_transients()
	game.projectiles.clear()
	if count("s3") < 5:
		shield_points = 0
		shield_charge = 0.0

func clear_transients() -> void:
	pending.clear()
	burns.clear()
	fire_ready = 0.0
	for target: Dictionary in impaired:
		target.erase("gear_slow_until")
		target.erase("chill_until")
		target.erase("shock_until")
	impaired.clear()
	visuals.clear()
	heal_glow = 0.0
	flame_left = 0.0
	notice_left = 0.0
	if banner != null:
		banner.text = ""

func tick(delta: float) -> void:
	if delta <= 0 or game.finished or game._paused():
		return
	elapsed += delta
	for i in range(impaired.size() - 1, -1, -1):
		var enemy := impaired[i]
		if enemy.hp <= 0 or (not paralyzed(enemy) and enemy_speed_scale(enemy) == 1.0):
			impaired.remove_at(i)
	if count("s3") >= 5:
		shield_charge += delta
		if shield_charge + 0.000001 >= 8.0:
			shield_charge = maxf(0.0, shield_charge - floor((shield_charge + 0.000001) / 8.0) * 8.0)
			shield_points = 18
			pulse(game.player_foot, "镜潮护盾 +18", Color("#9ae7ff"))
	for i in range(pending.size() - 1, -1, -1):
		var effect: Dictionary = pending[i]
		if elapsed + 0.000001 < float(effect.at):
			continue
		if effect.kind == "echo":
			if effect.target.hp > 0:
				secondary_damage(effect.target, _fire_damage(10), "余烬回响", Color("#f6b576"), "", "proc-echo")
				if game.get_node("Weather").current_weather(game.region) == "wind": _fire_whirl(effect.target)
		else:
			pulse(effect.position, "坠岩余震", Color("#e8bf87"), "attack-quake-wave", effect.radius)
			for target: Dictionary in game.combat_targets():
				if Vector2(target.position).distance_to(effect.position) <= float(effect.radius):
					var before: int = target.hp
					secondary_damage(target, effect.damage, "余震", Color("#e8bf87"))
					_shatter(target, before - target.hp)
		pending.remove_at(i)
	for i in range(burns.size() - 1, -1, -1):
		var burn: Dictionary = burns[i]
		# Catch up all due ticks, including the final one at exactly three seconds.
		while float(burn.next) <= elapsed + 0.00001 and float(burn.next) <= float(burn.until) + 0.00001 and int(burn.target.hp) > 0:
			secondary_damage(burn.target, _fire_damage(6), "烽炉灼烧", Color("#ff9e67"), "status-burn")
			burn.next += 1.0
		if elapsed >= float(burn.until) or int(burn.target.hp) <= 0:
			burns.remove_at(i)
	for i in range(visuals.size() - 1, -1, -1):
		visuals[i].life -= delta
		if float(visuals[i].life) <= 0:
			visuals.remove_at(i)
	heal_glow = maxf(0.0, heal_glow - delta)
	flame_left = maxf(0.0, flame_left - delta)
	notice_left = maxf(0.0, notice_left - delta)
	banner.text = notice if notice_left > 0 else ("镜潮护盾 %d / 18" % shield_points if count("s3") >= 5 else "")
	game._remove_dead()
	game.world_canvas.queue_redraw()

func secondary_damage(target: Dictionary, amount: int, label: String, color: Color, ailment: String = "", fx: String = "pickup-flash") -> void:
	if int(target.hp) <= 0:
		return
	game._apply_enemy_damage(target, amount, ailment)
	pulse(target.position, label, color, fx)

func pulse(point: Vector2, label: String, color: Color, fx: String = "pickup-flash", radius: float = 38.0) -> void:
	visuals.append({"position": point, "text": label, "color": color, "fx": fx, "radius": radius, "life": 0.75})
	if visuals.size() > 30:
		visuals.pop_front()
	notice = label
	notice_left = 1.5
	if banner != null:
		banner.text = label

func draw_fire(canvas: CanvasItem, front: bool) -> void:
	if flame_left <= 0.0: return
	var anchor: Vector2 = game.player_foot - Vector2(game.facing.x * 31, 51 + game.facing.y * 12)
	var power := smoothstep(0.0, 0.48, flame_left) * (1.0 - smoothstep(0.58, 0.86, flame_left))
	Fire.draw(canvas, anchor, game.loot_glint_time, power, Fire.MEDIUM, front, smoothstep(0.0, 0.20, flame_left))

func draw_world() -> void:
	draw_fire(game.world_canvas, false)
	# Shield while it holds, heal on trigger.
	if shield_points > 0 and count("s3") >= 5:
		PixelVFX.draw(game.world_canvas, "status-shield", game.player_foot - Vector2(0, 34), elapsed, Vector2.ONE * 1.7, 0.0, Color(1, 1, 1, 0.85), true)
	if heal_glow > 0.0:
		PixelVFX.draw(game.world_canvas, "status-heal", game.player_foot - Vector2(0, 34), elapsed, Vector2.ONE * 1.7, 0.0, Color(1, 1, 1, minf(1.0, heal_glow / 0.8)), true)
	for effect: Dictionary in visuals:
		var color: Color = effect.color
		color.a = clampf(float(effect.life) / 0.75, 0, 1)
		var age := 0.75 - float(effect.life)
		if effect.has("arc_from"):
			PixelVFX.draw_chain(game.world_canvas, effect.arc_from, effect.position, age)
		if effect.fx == "attack-quake-wave":
			PixelVFX.draw_quake_wave(game.world_canvas, effect.position, age, effect.radius, color)
		elif effect.fx == "fire-whirl":
			PixelVFX.draw_fire_whirl(game.world_canvas, effect.position, effect.radius, age)
		else:
			var tint := color if effect.fx == "pickup-flash" else Color(1, 1, 1, color.a)
			var center: Vector2 = effect.position if effect.fx == "H02-grove" else effect.position - Vector2(0, 22)
			PixelVFX.draw(game.world_canvas, effect.fx, center, age, Vector2.ONE, 0.0, tint)
		game.world_canvas.draw_string(ThemeDB.fallback_font, effect.position + Vector2(-45, -85 - age * 30), effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color)

func draw_ailments() -> void:
	for burn: Dictionary in burns:
		if int(burn.target.hp) > 0:
			draw_target_ailment(burn.target, "status-burn", burn.until - elapsed)
	for target: Dictionary in impaired:
		if target.hp <= 0: continue
		if paralyzed(target): draw_target_ailment(target, "status-stun", target.shock_until - elapsed)
		var slow_end := maxf(target.get("gear_slow_until", 0.0), target.get("chill_until", 0.0))
		if slow_end > elapsed: draw_target_ailment(target, "status-freeze", slow_end - elapsed)

func draw_target_ailment(target: Dictionary, key: String, time_left: float) -> void:
	var size := 2.0 if target.has("skill_index") else 1.0
	var center: Vector2 = target.position - Vector2(0, 35 * size)
	var alpha := 0.85 * minf(1.0, time_left / 0.24)
	PixelVFX.draw(game.world_canvas, key, center, elapsed, Vector2.ONE * size, 0.0, Color(1, 1, 1, alpha), true)
