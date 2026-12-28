extends Node
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
var game
var buffs := {}
var craft_bonus_counter := 0
const Hotbar = preload("res://scripts/scenes/fudi_hotbar.gd")
const SYMBOLS := {"edge_balm": 14, "focus_incense": 15, "moss_powder": 16}
const STATUS_ICONS := preload("res://assets/fudi/status-icons.png")
enum Mark { BURN, POISON, FREEZE, STUN, SLOW, SHOCK }
const AILMENTS := {
	"status-burn": [Mark.BURN, "灼烧"], "status-poison": [Mark.POISON, "中毒"],
	"status-freeze": [Mark.FREEZE, "冰冻"], "status-stun": [Mark.STUN, "眩晕"],
}
var status: Label
var textures := {}
var previous_labels: Array[String] = []
var previous_symbols: Array[int] = []
var icons: Array[TextureRect] = []

func _ready() -> void:
	game = get_parent()
	status = UI.label("", 13, Color("#ffdf9f"))
	status.position = Vector2(16, 108)
	status.z_index = 5
	status.add_theme_constant_override("line_spacing", 6)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_stylebox_override("normal", UI.hud_panel(Color("#102a30df")))
	status.hide()
	game.world_view.add_child(status)
	for i in range(14, 20):
		textures[i] = Hotbar.icon(i)
	for mark: int in Mark.values():
		var texture := AtlasTexture.new()
		texture.atlas = STATUS_ICONS
		texture.region = Rect2(mark * 24, 0, 24, 24)
		textures[mark] = texture
	for i in 7 + AILMENTS.size():
		var badge := TextureRect.new()
		badge.texture_filter = Control.TEXTURE_FILTER_NEAREST
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.size = Vector2(20, 20)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status.add_child(badge)
		icons.append(badge)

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
			var healed: int = game.health + recipe.restore
			if game.charms.has("grove"):
				game.mana = minf(game.MAX_MANA, game.mana + 20)
				game.charms.overheal(healed - 100)
			game.health = mini(100, healed)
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
	damage = game.charms.absorb(damage)
	if not buffs.has("moss_powder"): return damage
	var shield: Dictionary = buffs.moss_powder
	var absorbed := mini(damage, shield.points)
	shield.points -= absorbed
	if shield.points == 0: buffs.erase("moss_powder")
	return damage - absorbed

func refresh_status() -> void:
	var symbols: Array[int] = []
	var labels: Array[String] = []
	if game.gate_boost_left > 0:
		symbols.append(17)
		labels.append("轻身 %ds" % ceili(game.gate_boost_left))
	if game.charms.shield > 0:
		symbols.append(16)
		labels.append("热汤盾%d" % ceili(game.charms.shield))
	for id: String in buffs:
		symbols.append(SYMBOLS[id])
		var title: String = Items.SUPPLIES[id].name.substr(2, 2)
		if id == "moss_powder": title = "盾%d" % buffs[id].points
		labels.append("%s %ds" % [title, ceili(buffs[id].left)])
	if game.buildings != null:
		for slot: String in game.buildings.active:
			symbols.append(18 if slot == "debuff" else 19)
			labels.append("%ds" % ceili(game.buildings.active[slot].left))
	var first_ailment := labels.size()
	for key: String in AILMENTS:
		if not game.player_ailments.has(key): continue
		var effect: Dictionary = game.player_ailments[key]
		var left := ceilf((effect.duration - effect.age) * 10) / 10.0
		symbols.append(AILMENTS[key][0])
		labels.append("%s %.1fs" % [AILMENTS[key][1], left])
	if labels == previous_labels and symbols == previous_symbols: return
	previous_labels = labels
	previous_symbols = symbols
	status.visible = not labels.is_empty()
	var font := status.get_theme_font("font")
	var lines := PackedStringArray([""])
	var width := 0.0
	for i in icons.size():
		var icon := icons[i]
		icon.visible = i < labels.size()
		if not icon.visible: continue
		var text := "      " + labels[i] + " "
		var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		if i > 0 and (i == first_ailment or width + size.x > 312):
			lines.append("")
			width = 0.0
		icon.texture = textures[symbols[i]]
		icon.position = Vector2(8 + width, 5 + (lines.size() - 1) * (size.y + 6))
		lines[-1] += text
		width += size.x
	status.text = "\n".join(lines)
	status.reset_size()

func can_repair() -> bool:
	return not game.boss_room.active and game.states[game.region].rested and game.player_foot.distance_to(game.Maps.MAPS[game.region].spawn * game.Maps.MAPS[game.region].size) <= 95 and game.inventory.wood >= 3 and game.inventory.resin >= 1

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
