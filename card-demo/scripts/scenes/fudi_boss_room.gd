extends RefCounted
## A boss fight shares expedition stats and progress, but has its own coordinates and loot.
const Catalog := preload("res://scripts/scenes/boss_catalog.gd")
const SIZE := Vector2(2400, 1600)
const BOUNDS := Rect2(165, 165, 2070, 1270)
const EXIT := Vector2(1200, 1370)
const SPAWN := Vector2(1200, 1120)
const HOME := Vector2(1200, 650)

var game
var id := ""
var active: bool:
	get: return not id.is_empty()
var pickups: Array[Dictionary] = []

func _init(scene) -> void:
	game = scene

func entrance() -> Dictionary:
	if active or not game.has_node("Bosses"): return {}
	for key: String in Catalog.DEFINITIONS:
		var config: Dictionary = Catalog.DEFINITIONS[key]
		if config.region != game.region: continue
		var boss: Dictionary = game.get_node("Bosses").bosses[key]
		if boss.hp > 0:
			return {"id": key, "position": boss.home, "name": config.name}
	return {}

func target() -> Dictionary:
	if active:
		if game.player_foot.distance_to(EXIT) <= 115:
			return {"kind": "boss_leave", "name": "返回" + str(game.Catalog.REGIONS[game.region].name)}
		return {}
	var gate := entrance()
	if gate.is_empty(): return {}
	var distance: float = game.player_foot.distance_to(gate.position)
	if distance > 125: return {}
	return {"kind": "boss_enter", "id": gate.id, "distance": distance, "name": "挑战" + str(gate.name)}

func enter(key: String, saved: Dictionary = {}) -> void:
	var bosses = game.get_node("Bosses")
	var boss: Dictionary = bosses.bosses[key]
	id = key
	game.states[game.region].foot = game.player_foot
	game.player_foot = SPAWN if saved.is_empty() else saved.foot
	if saved.is_empty():
		game.facing = Vector2.UP
		boss.position = HOME
	else:
		pickups.assign(saved.pickups.duplicate(true))
		game.field_events.warmth = saved.warmth
	boss.home = HOME
	boss.target = boss.position
	game.world_canvas.size = SIZE
	game.set_boss_ground()
	game.equipment.effects.clear_transients()
	game.guards.enter_region()
	game.get_node("Traps").enter_region(game.region)
	game.get_node("Chests").enter_region()
	game.get_node("Weather").reset_tracks()
	game.routes.notice.text = ""
	game.main_quest.site_echoes.clear()
	game.world_events.spirit = {}
	game.field_events.message_left = 0.0
	game.field_events.hint.get_parent().hide()
	game.field_events.storm_left = 0.0
	game.field_events.storm_cooldown = 0.0
	game.pots.targets.clear()
	game.pots.breaks.clear()
	game.companion.enter_region()
	game.npcs.refresh()
	bosses.enter_region()
	game._reset_arrival()
	game.model.heading = posmod(roundi(game.facing.angle() / (PI / 4)), 8)
	game.model.update_movement(Vector2.ZERO, 0.01)

func close() -> void:
	var boss: Dictionary = game.get_node("Bosses").bosses[id]
	var gate: Vector2 = Catalog.DEFINITIONS[id].point * game.Maps.MAPS[game.region].size
	boss.home = gate
	boss.position = gate
	boss.target = gate
	game.Bosses.reset_poise(boss, game.hard_mode)
	for drop: Dictionary in pickups:
		drop.position = gate
		game.states[game.region].pickups.append(drop)
	pickups.clear()
	game.player_foot = game.states[game.region].foot
	id = ""

func leave() -> void:
	game.enter_region(game.region)
