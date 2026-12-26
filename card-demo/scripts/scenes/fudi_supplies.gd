extends Node
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
var game
var buffs := {}
var craft_bonus_counter := 0
var status: Label

func _ready() -> void:
	game = get_parent()
	status = UI.label("", 15, Color("#ffdf9f"))
	status.position = Vector2(12, 126)
	status.z_index = 5
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_stylebox_override("normal", UI.hud_panel(Color("#102a30df")))
	status.hide()
	game.world_view.add_child(status)

func can_craft(id: String) -> bool:
	for material: String in Items.SUPPLIES[id].cost:
		if game.inventory[material] < Items.SUPPLIES[id].cost[material]: return false
	return true

func counts_for_bonus(id: String) -> bool:
	return game.npcs.tasks["ye-ting"] == "complete" and Items.SUPPLIES[id].resource != "passive"

func craft(id: String) -> bool:
	if not game.journal.visible or game.finished or not can_craft(id): return false
	for material: String in Items.SUPPLIES[id].cost:
		game.inventory[material] -= Items.SUPPLIES[id].cost[material]
	game.inventory[id] = int(game.inventory.get(id, 0)) + 1
	if counts_for_bonus(id):
		game.inventory[id] += craft_bonus_counter
		craft_bonus_counter = 1 - craft_bonus_counter
	changed()
	return true

func use(id: String) -> bool:
	if not game.journal.visible or not can_use(id): return false
	consume(id)
	return true

func can_use(id: String) -> bool:
	if game.finished or game.inventory.get(id, 0) == 0: return false
	var resource: String = Items.SUPPLIES[id].resource
	return resource == "buff" or needs_recovery(resource)

func needs_recovery(resource: String) -> bool:
	return (resource == "health" and game.health < 100) or (resource == "mana" and game.mana < game.MAX_MANA)

func quick_count(resource: String) -> int:
	var total := 0
	for id: String in Items.SUPPLIES:
		if Items.SUPPLIES[id].resource == resource:
			total += int(game.inventory.get(id, 0))
	return total

func use_quick(resource: String) -> void:
	if game._paused() or game.finished or not needs_recovery(resource): return
	for id: String in Items.SUPPLIES:
		if Items.SUPPLIES[id].resource == resource and int(game.inventory.get(id, 0)) > 0:
			consume(id)
			return

func consume(id: String) -> void:
	var recipe: Dictionary = Items.SUPPLIES[id]
	game.inventory[id] -= 1
	match recipe.resource:
		"health":
			game.health = mini(100, game.health + recipe.restore)
			if game.charms.has("grove"): game.mana = minf(game.MAX_MANA, game.mana + 20)
		"mana": game.mana = minf(game.MAX_MANA, game.mana + recipe.restore)
		"buff":
			buffs[id] = {"left": recipe.duration}
			if id == "moss_powder": buffs[id].points = 24
	changed()

func tick(delta: float) -> void:
	for id: String in buffs.keys():
		buffs[id].left -= delta
		if buffs[id].left <= 0: buffs.erase(id)

func multiplier(stat: String) -> float:
	if stat == "attack" and buffs.has("edge_balm"): return 1.2
	if stat == "cooldown" and buffs.has("focus_incense"): return 0.85
	return 1.0

func mana_bonus(delta: float) -> float:
	return 4.0 * minf(delta, buffs.focus_incense.left) if buffs.has("focus_incense") else 0.0

func absorb(damage: int) -> int:
	if not buffs.has("moss_powder"): return damage
	var shield: Dictionary = buffs.moss_powder
	var absorbed := mini(damage, shield.points)
	shield.points -= absorbed
	if shield.points == 0: buffs.erase("moss_powder")
	return damage - absorbed

func refresh_status() -> void:
	status.visible = not buffs.is_empty() or game.gate_boost_left > 0
	if not status.visible: return
	var labels: Array[String] = []
	if game.gate_boost_left > 0:
		labels.append("轻身 %ds" % ceili(game.gate_boost_left))
	for id: String in buffs:
		var title: String = Items.SUPPLIES[id].name
		if id == "moss_powder": title = "护盾 %d" % buffs[id].points
		labels.append("%s %ds" % [title, ceili(buffs[id].left)])
	status.text = "  ·  ".join(labels)
	status.reset_size()

func can_repair() -> bool:
	return game.states[game.region].rested and game.player_foot.distance_to(game.Maps.MAPS[game.region].spawn * game.Maps.MAPS[game.region].size) <= 95 and game.inventory.wood >= 3 and game.inventory.resin >= 1

func repair() -> bool:
	if not game.journal.visible or game.finished or not can_repair(): return false
	game.inventory.wood -= 3
	game.inventory.resin -= 1
	game.states[game.region].rested = false
	changed()
	return true

func changed() -> void:
	game.sound_requested.emit("discovery")
	game.persistence.request_save()
	game._refresh_ui()
	game.book.refresh()
