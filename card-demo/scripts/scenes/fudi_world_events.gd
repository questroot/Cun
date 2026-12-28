extends Node
## Optional encounters never count toward the map's clear condition.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Guards = preload("res://scripts/scenes/fudi_guards.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Save = preload("res://scripts/scenes/fudi_save.gd")
const AFFIXES := {"swift": "迅捷", "iron": "铁壁", "thunder": "雷纹"}
const METALS := ["iron", "copper", "sand", "ore"]
const GIFTS := ["herb", "bloodgrass", "dewleaf", "warmflower", "restflower", "mint", "crystal"]
const RARE := ["ore", "spirit_stone", "memory_sand"]
const INTERVAL := 180.0
const ELITE_HP := 480
const SPIRIT_HP := 90
const SHIELD := 80
const THUNDER_RADIUS := 100.0
const WARNING := 0.9

var game
var weather
var progress := 0.0
var elite := {}
var spirit := {}
var night := -1
var warning := 0.0
var bolt := Vector2.ZERO

func _ready() -> void:
	game = get_parent()
	weather = game.get_node("Weather")
	if game.arena.active: return
	game.tools.atlas.set_meta("bounty_provider", bulletin)
	game.world_canvas.draw.connect(draw_world)

func _pick(options: Array) -> String:
	return options[game.loot_rng.randi_range(0, options.size() - 1)]

func summer_drop(point: Vector2, id: String = game.region) -> void:
	if Art.season(weather.elapsed) == 1 and weather.climates[id] == "heat":
		game.states[id].pickups.append({"position": point, "item": _pick(METALS), "monster_drop": true})

func autumn_drop(point: Vector2) -> void:
	if Art.season(weather.elapsed) == 2:
		game.states[game.region].pickups.append({"position": point, "item": _pick(GIFTS)})

func chilling() -> bool:
	return Art.season(weather.elapsed) == 3 and weather.climates[game.region] == "snow"

func enter_region() -> void:
	warning = 0.0
	if not elite.is_empty(): Guards.reset(elite)
	if not spirit.is_empty() and spirit.region != game.region: spirit = {}

func elite_here() -> bool:
	return not elite.is_empty() and elite.region == game.region

func bulletin() -> Dictionary:
	if elite.is_empty(): return {}
	return {"region": elite.region, "affix": AFFIXES[elite.affix]}

func _new_elite(id: String, foot: Vector2, affix: String) -> void:
	elite = Guards.create(foot, "melee")
	elite.merge({"region": id, "affix": affix, "hp": ELITE_HP, "max_hp": ELITE_HP,
		"speed": 76.0 * (1.3 if affix == "swift" else 1.0), "damage": 16, "tint": Color("#e190ff"),
		"shield": SHIELD if affix == "iron" else 0, "cooldown": 8.0 if affix == "iron" else 0.0}, true)
	progress = 0.0

func _issue() -> void:
	var id := _pick(Maps.IDS.filter(func(key: String) -> bool: return key not in Maps.TOWNS and game.can_fast_travel(key)))
	var occupied: Array = game.states[id].enemies + game.get_node("Chests").regions[id]
	var foot: Vector2 = game._free_point(id, game.loot_rng, occupied, 90.0)
	_new_elite(id, foot, _pick(AFFIXES.keys()))
	game.rewards.announce("精英悬赏 · M 查看", "%s · %s头目" % [game.Catalog.REGIONS[id].name, AFFIXES[elite.affix]])
	game.persistence.request_save()

func absorb_hit(amount: int) -> int:
	match elite.affix:
		"iron":
			var absorbed := mini(elite.shield, amount)
			elite.shield -= absorbed
			return amount - absorbed
		"thunder":
			if elite.cooldown <= 0.0:
				bolt = game.player_foot
				elite.cooldown = 5.0
				warning = WARNING
				game.sound_requested.emit("warning")
	return amount

func _tick_elite(delta: float) -> void:
	if game.equipment.effects.paralyzed(elite): return
	elite.cooldown = maxf(0.0, elite.cooldown - delta)
	if elite.affix == "iron" and elite.cooldown == 0:
		elite.shield = SHIELD
		elite.cooldown = 8.0
	if warning > 0:
		warning = maxf(0.0, warning - delta)
		if warning == 0:
			game.equipment.effects.pulse(bolt, "雷击", Color("#92ddff"))
			if bolt.distance_to(game.player_foot) <= THUNDER_RADIUS:
				game.take_enemy_hit(18, "status-stun", elite.position.direction_to(game.player_foot))
	if elite.guard_phase == "idle" and elite.hitstun_left == 0 and elite.alert_left == 0 and elite.position.distance_to(game.player_foot) > Guards.SIGHT_RANGE:
		var heading := Vector2.from_angle(weather.elapsed * 0.8)
		var foot: Vector2 = elite.position
		elite.position = game.move_enemy(foot, heading * elite.speed * minf(delta, 0.1) * game.equipment.effects.enemy_speed_scale(elite))
		Guards.step(elite, foot)

func _new_spirit(foot: Vector2) -> void:
	spirit = Guards.create(foot, "moth")
	spirit.merge({"region": game.region, "spirit": true, "hp": SPIRIT_HP, "max_hp": SPIRIT_HP,
		"left": 18.0, "tint": Color("#ffcf55")}, true)

func _lantern_points(id: String) -> Array[Vector2]:
	# Some scenery lights in the wetland and archive shine over inaccessible ground.
	var grid: AStarGrid2D = game.npcs._grid(id)
	var start: Vector2i = game.npcs._cell(id, Maps.MAPS[id].spawn * Maps.MAPS[id].size)
	var points: Array[Vector2] = []
	for lamp: Vector2 in game.Lighting.LANTERNS.get(id, []) + game.Lighting.WARM.get(id, []):
		var cell: Vector2i = game.npcs._cell(id, lamp)
		var foot := grid.get_point_position(cell)
		if not Maps.safe(id, foot, 22) and foot.distance_to(lamp) <= 180 and Maps.walkable(id, foot) and not grid.get_point_path(start, cell).is_empty():
			points.append(foot)
	return points

func _tick_night(delta: float) -> void:
	var hour: float = weather.hour()
	if hour >= 4.5 and hour < 20.0:
		spirit = {}
		return
	# The same night spans midnight. Changing maps or reloading never rolls it again.
	var cycle := floori((weather.elapsed - 162.5) / 300.0)
	if night != cycle:
		night = cycle
		var points := _lantern_points(game.region)
		_new_spirit(points[game.loot_rng.randi_range(0, points.size() - 1)])
		game.persistence.request_save()
		return
	if spirit.is_empty(): return
	spirit.left -= delta
	if spirit.left <= 0:
		spirit = {}
		return
	spirit.flash = maxf(0, spirit.flash - delta)
	var foot: Vector2 = spirit.position
	if foot.distance_to(game.player_foot) < 300 and not game.equipment.effects.paralyzed(spirit):
		var away: Vector2 = game.player_foot.direction_to(foot)
		var distance: float = 130.0 * minf(delta, 0.1) * game.equipment.effects.enemy_speed_scale(spirit)
		spirit.position = game.move_enemy(foot, away * distance, true)
	Guards.step(spirit, foot)

func tick(delta: float) -> void:
	if game.arena.active or game.boss_room.active or game.finished or game._paused() or delta <= 0.0: return
	if game.in_safe_zone():
		spirit = {}
		return
	_tick_night(delta)
	if elite.is_empty():
		progress += delta
		if progress >= INTERVAL: _issue()
	elif elite_here() and elite.hp > 0:
		_tick_elite(delta)

func collect_defeated() -> void:
	if game.arena.active: return
	if not spirit.is_empty() and spirit.hp <= 0:
		var item := _pick(RARE)
		game.inventory.crystal += 2
		game.inventory[item] += 2
		spirit = {}
		game.rewards.announce("游荡夜灯灵", "灵晶 ×2 · %s ×2" % game.Catalog.ITEMS[item].name)
		game.persistence.request_save()
	if elite_here() and elite.hp <= 0:
		var reward := "玄铁 ×4 · 灵晶 ×3"
		if game.loot_rng.randi_range(0, 1) == 0:
			game.inventory.ore += 4
			game.inventory.crystal += 3
		else:
			var item := _pick(game.Loot.pool(game.Loot.REGIONS[game.region])) + "@mutated"
			game.inventory[item] += 1
			if not game.hints_seen & game.Hint.EQUIPMENT: game.gear_hint = true
			reward = game.Loot.ITEMS[item].name
		elite = {}
		warning = 0.0
		game.rewards.announce("悬赏完成", reward)
		game.persistence.request_save()

func _title(actor: Dictionary) -> String:
	if actor.has("spirit"): return "游荡夜灯灵 · %d 秒" % ceili(actor.left)
	var text := "悬赏 · %s头目" % AFFIXES[actor.affix]
	if actor.shield > 0: text += " · 盾 %d" % actor.shield
	return text

func play_visible() -> Array:
	var result: Array = []
	if game.finished or game._paused(): return result
	for actor: Dictionary in [spirit, elite]:
		if actor.is_empty() or actor.region != game.region or not game.fog.in_sight(actor.position): continue
		var pose: Vector2 = actor.position - Vector2(0, 38)
		var screen: Vector2 = game.world_to_screen(pose)
		if not game.ARENA.has_point(screen) or not game.fog.in_sight(pose): continue
		var entry := {"kind": "night_spirit" if actor.has("spirit") else "bounty", "x": screen.x, "y": screen.y}
		var title := _title(actor)
		var width := ThemeDB.fallback_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var label: Vector2 = game.world_to_screen(actor.position - Vector2(0, 120))
		if game.ARENA.encloses(Rect2(label - Vector2(width * 0.5, 22) * game.WORLD_ZOOM, Vector2(width, 28) * game.WORLD_ZOOM)):
			entry["title"] = title
		result.append(entry)
	return result

func draw_world() -> void:
	if game.boss_room.active: return
	var canvas: Control = game.world_canvas
	if not spirit.is_empty() and game.fog.in_sight(spirit.position):
		var foot: Vector2 = spirit.position
		var glow := Color(1.0, 0.73, 0.22, 0.15 + sin(spirit.left * 6.0) * 0.05)
		canvas.draw_circle(foot - Vector2(0, 53), 68, glow)
		game.EnemyFeedback.draw_guard(canvas, spirit, game.player_foot, game.loot_glint_time)
		game.draw_field_label(foot - Vector2(0, 120), _title(spirit), 18, Color("#ffdb70"))
		var bar := foot - Guards.BAR_OFFSET
		canvas.draw_rect(Rect2(bar, Vector2(56, 5)), Color("#30211e"))
		canvas.draw_rect(Rect2(bar, Vector2(56.0 * spirit.hp / SPIRIT_HP, 5)), Color("#ffdb70"))
	if not elite_here(): return
	if game.fog.in_sight(elite.position):
		game.draw_field_label(elite.position - Vector2(0, 120), _title(elite), 18, Color("#ffadf3"))
		if elite.shield > 0:
			canvas.draw_arc(elite.position - Vector2(0, 50), 59, 0, TAU * elite.shield / SHIELD, 40, Color("#96dcff"), 4)
	if warning > 0:
		canvas.draw_circle(bolt, THUNDER_RADIUS, Color("#795aff55"))
		canvas.draw_arc(bolt, THUNDER_RADIUS, 0, TAU, 48, Color("#c1abfc"), 2)
		canvas.draw_arc(bolt, THUNDER_RADIUS * warning / WARNING, 0, TAU, 48, Color("#edfaff"), 4)

func capture() -> Dictionary:
	var state := {"progress": progress, "night": night, "spirit": {}, "elite": {}}
	if not spirit.is_empty():
		state.spirit = {"position": spirit.position, "hp": spirit.hp, "left": spirit.left}
	if not elite.is_empty():
		state.elite = {"region": elite.region, "position": elite.position, "hp": elite.hp,
			"affix": elite.affix, "shield": elite.shield, "cooldown": elite.cooldown}
	return state

func valid(value: Variant, data: Dictionary) -> bool:
	if not value is Dictionary or value.size() != 4: return false
	if not Save.number(value.get("progress"), 0.0, INTERVAL) or value.progress >= INTERVAL: return false
	if not Save.integer(value.get("night"), -1): return false
	var cycle := floori((float(data.weather_time) - 162.5) / 300.0)
	if value.night > cycle: return false
	if not value.get("spirit") is Dictionary or not value.get("elite") is Dictionary: return false
	var lamp: Dictionary = value.spirit
	if not lamp.is_empty():
		if lamp.size() != 3 or value.night != cycle or cycle < 0 or not Save.point(lamp.get("position"), data.region): return false
		if not Save.integer(lamp.get("hp"), 1, SPIRIT_HP) or not Save.number(lamp.get("left"), 0, 18) or lamp.left <= 0: return false
	var foe: Dictionary = value.elite
	if foe.is_empty(): return true
	if foe.size() != 6 or value.progress != 0 or foe.get("affix") not in AFFIXES or foe.get("region") not in Maps.IDS: return false
	if foe.region not in Maps.INNER_RING and foe.region != data.region and not data.get("explored", {}).has(foe.region): return false
	if not Save.point(foe.get("position"), foe.region) or not Save.integer(foe.get("hp"), 1, ELITE_HP): return false
	if not Save.integer(foe.get("shield"), 0, SHIELD if foe.affix == "iron" else 0): return false
	return Save.number(foe.get("cooldown"), 0, {"swift": 0, "thunder": 5, "iron": 8}[foe.affix])

func restore(value: Dictionary) -> void:
	progress = value.get("progress", 0.0)
	night = value.get("night", -1)
	elite = {}
	spirit = {}
	warning = 0
	if value.is_empty(): return
	if not value.spirit.is_empty() and not Maps.safe(game.region, value.spirit.position):
		_new_spirit(value.spirit.position)
		spirit.hp = value.spirit.hp
		spirit.left = float(value.spirit.left)
	if not value.elite.is_empty():
		var region: String = value.elite.region
		var foot: Vector2 = value.elite.position
		if Maps.safe(region, foot, 22):
			if region in Maps.TOWNS: region = "quarry"
			foot = game._free_point(region, game.loot_rng, game.states[region].enemies + game.get_node("Chests").regions[region], 90.0)
		_new_elite(region, foot, value.elite.affix)
		elite.hp = value.elite.hp
		elite.cooldown = float(value.elite.cooldown)
		elite.shield = value.elite.shield
