extends Control
signal sound_requested(kind: String)
## Self-contained action prototype; never writes the spirit game's save.
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Tools = preload("res://scripts/scenes/exploration_tools.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const HeroShadow = preload("res://scripts/scenes/fudi_hero_shadow.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Harvest = preload("res://scripts/scenes/fudi_harvest.gd")
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")
const Minimap = preload("res://scripts/scenes/fudi_minimap.gd")
const Lighting = preload("res://scripts/scenes/fudi_lighting.gd")
const Bosses = preload("res://scripts/scenes/fudi_bosses.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const MaterialArt = preload("res://scripts/scenes/fudi_material_art.gd")
const Equipment = preload("res://scripts/scenes/fudi_equipment.gd")
const Buildings = preload("res://scripts/scenes/fudi_buildings.gd")
const Chests = preload("res://scripts/scenes/fudi_chests.gd")
const CampGames = preload("res://scripts/scenes/fudi_camp_games.gd")
const Pots = preload("res://scripts/scenes/fudi_pots.gd")
const Rewards = preload("res://scripts/scenes/fudi_rewards.gd")
const GMTools = preload("res://scripts/scenes/fudi_gm.gd")
const NPCs = preload("res://scripts/scenes/fudi_npcs.gd")
const NpcExchange = preload("res://scripts/scenes/fudi_npc_exchange.gd")
const PixelVFX = preload("res://scripts/scenes/pixel_vfx.gd")
const GateVFX = preload("res://scripts/scenes/fudi_gate_vfx.gd")
const Mailbox = preload("res://scripts/scenes/fudi_mailbox.gd")
const Save = preload("res://scripts/scenes/fudi_save.gd")
const Story = preload("res://scripts/scenes/fudi_story.gd")
const MainQuest = preload("res://scripts/scenes/fudi_main_quest.gd")
const MartialArts = preload("res://scripts/scenes/fudi_martial_arts.gd")
const PlayerVFX = preload("res://scripts/scenes/fudi_player_vfx.gd")
const Guards = preload("res://scripts/scenes/fudi_guards.gd")
const Routes = preload("res://scripts/scenes/fudi_routes.gd")
const Interiors = preload("res://scripts/scenes/fudi_interiors.gd")
const FieldEvents = preload("res://scripts/scenes/fudi_field_events.gd")
const Journal = preload("res://scripts/scenes/fudi_journal.gd")
const Supplies = preload("res://scripts/scenes/fudi_supplies.gd")
const EnemyFeedback := preload("res://scripts/scenes/fudi_enemy_feedback.gd")
const Hotbar := preload("res://scripts/scenes/fudi_hotbar.gd")
const ARENA := Rect2(0, 0, 1280, 720)
const WORLD_ZOOM := 0.8
const VIEW_SIZE := ARENA.size / WORLD_ZOOM
const SPEED := 260.0
const RUN_SCALE := 1.55
const MOVE_STEP := 12.0
const MAX_MANA := 100.0
const MANA_RECOVERY := 4.0
const PROJECTILE_LIFETIME := 1.08
const PLAYER_HIT_DURATION := 0.24
const UNARMED_SLASHES := ["attack-slash", "attack-slash-rise", "attack-slash-cross"]
const SLASH_CHAIN_WINDOW := 0.90
const SLASH_BUFFER := 0.14
const DODGE_DISTANCE := 156.0
const COUNTER_MANA := 15.0
const COUNTER_WINDOW := 1.2
const COUNTER_SCALE := 1.4
enum Hint { STOVE = 1, EQUIPMENT = 2, ARTS = 4, EVADE = 8 }
const DODGE_SAFE := 0.14
const DODGE_COOLDOWN := 0.90
const ATTACKS := {
	"j": {"damage": 26, "cooldown": 0.32, "radius": 140.0, "name": "斩击", "mana": 0, "force": 3.5, "sound": "slash"},
	"k": {"damage": 20, "cooldown": 0.85, "radius": 0.0, "reach": 640.0, "speed": 620.0, "name": "灵弹", "mana": 8, "force": 2.0, "sound": "cast"},
	"l": {"damage": 42, "cooldown": 3.5, "radius": 225.0, "name": "震荡", "mana": 16, "force": 5.0, "sound": "slam"},
	"u": {"damage": 32, "cooldown": 1.8, "radius": 180.0, "name": "回旋斩", "mana": 10, "force": 4.0, "sound": "slash"},
	"i": {"damage": 36, "cooldown": 2.4, "radius": 0.0, "reach": 896.0, "speed": 920.0, "name": "穿云箭", "mana": 12, "force": 3.0, "sound": "cast"},
	"o": {"damage": 56, "cooldown": 5.0, "radius": 165.0, "reach": 640.0, "empty_range": 304.0, "name": "引雷诀", "mana": 24, "force": 5.5, "sound": "slam"},
	"p": {"damage": 108, "cooldown": 8.0, "radius": 190.0, "reach": 660.0, "empty_range": 400.0, "name": "万影化龙", "mana": 32, "force": 7.5, "sound": "slam"},
}
const ATTACK_KEYS := {KEY_J: 0, KEY_K: 1, KEY_L: 2, KEY_U: 3, KEY_I: 4, KEY_O: 5, KEY_P: 6}
var boss_room := preload("res://scripts/scenes/fudi_boss_room.gd").new(self)
var combat := preload("res://scripts/scenes/fudi_combat.gd").new(self)
var hud := preload("res://scripts/scenes/fudi_hud.gd").new(self)
var region := "grove"
var states: Dictionary = {}
var inventory: Dictionary = {"wood": 0, "herb": 0, "ore": 0, "crystal": 0}
var player_foot := Vector2(640, 460)
var facing := Vector2.RIGHT
var health := 100
var mana := MAX_MANA
var hurt_timer := 0.0
var status_canvas: Node2D
var player_ailments: Dictionary = {}
var player_hit_left := 0.0
var player_hit_angle := 0.0
var loot_glint_time := 0.0
var cooldowns: Dictionary = {"j": 0.0, "k": 0.0, "l": 0.0}
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var slash_step := 0
var slash_chain_left := 0.0
var perfect_flash := Node2D.new()
var queued_skill := ""
var queued_aim := Vector2.ZERO
var dodge_age := DODGE_COOLDOWN
var dodge_trail: Array[Dictionary] = []
var dodge_success := false
var counter_left := 0.0
var gate_boost_left := 0.0
var hard_mode := false
var injuries := 0
var consumed_gear := 0
var enemy_feedback := EnemyFeedback.new()
var pots := Pots.new()
var harvest := Harvest.new()
var rewards := Rewards.new()
var gate_vfx := GateVFX.new()
var mailbox := Mailbox.new()
var model: Hero
var tools: Tools
var status: Label
var bag: Label
var skills: Hotbar
var focus: Dictionary = {}
var hint: Label
var hints_seen := 0
var hint_age := 0.0
var stove_wait := 0.0
var evade_hint_left := 0.0
var gear_hint := false
var tip := UI.label("", 17, Color("#ffe7aa"))
var outcome: PanelContainer
var result: Label
var finished := false
var round_cleared := false
var world_view: Control
var world_canvas: Control
var ground := Landscape.create_ground()
var boss_floor := TextureRect.new()
var camera_origin := Vector2.ZERO
var camera_offset := Vector2.ZERO
var intro_pan := Vector2.ZERO
var minimap := Minimap.new()
var fog := preload("res://scripts/scenes/fudi_fog.gd").new()
var camera_pixels := Vector2.ONE
var dialogue: PanelContainer
var dialogue_text: Label
var camp_games := CampGames.new()
var charms := preload("res://scripts/scenes/fudi_charms.gd").new()
var arena := preload("res://scripts/scenes/fudi_arena.gd").new()
var companion := preload("res://scripts/scenes/fudi_companion.gd").new()
var world_events := preload("res://scripts/scenes/fudi_world_events.gd").new()
var play_button: Button
var journal: PanelContainer
var journal_text: RichTextLabel
var continue_button: Button
var recover_button: Button
var loot_rng := RandomNumberGenerator.new()
var equipment: Equipment
var buildings: Buildings
var gm: CanvasLayer
var health_bar: ProgressBar
var health_label: Label
var mana_bar: ProgressBar
var mana_label: Label
var potion_buttons: Dictionary = {}
var hud_actions: HBoxContainer
var menu_button: Button
var menu: Control
var menu_actions: VBoxContainer
var menu_exit: Button
var menu_info: Label
var smooth_graphics := false
var mouse_combat := false
var graphics_button: Button
var mouse_button: Button
var npcs: Node
var npc_exchange: Node
var passers: Node
var boss_cards: Control
var jeweler: Sprite2D
var gem_cut: Node
var persistence: Node
var story: Node
var main_quest: Node
var martial_arts: MartialArts
var restart_confirm: UI.Confirm
var hard_mode_check: CheckBox
var unsaved_confirm: UI.Confirm
var unsaved_action := ""
var guards: Node
var routes := Routes.new()
var interiors := Interiors.new()
var field_events := FieldEvents.new()
var book: Node
var supplies: Node

## Fixed observation provider: only painted targets intersecting the clipped world view.
func play_visible() -> Dictionary:
	if arena.match_game != null: return arena.match_game.play_visible()
	if interiors.active: return interiors.play_visible()
	if not states.has(region) or world_view == null: return {}
	var result := {"location":Catalog.REGIONS[region].name,"controls":"WASD移动，Shift奔跑，E附近交互，M地图，B行囊，V学武，" + skills.text,"world_view":{"x":ARENA.position.x,"y":ARENA.position.y,"width":ARENA.size.x,"height":ARENA.size.y}}
	if _paused() or finished:
		result["world_occluded"] = true
		return result
	if boss_cards.visible:
		result.boss_card = {"name": boss_cards.Ultimate.NAMES[boss_cards.selected], "cooldown": boss_cards.cooldown, "controls": "G 施放，X 切换"}
	var targets: Array = []
	if boss_room.active:
		result.location = Bosses.Catalog.EPITHETS[boss_room.id] + " · 首领战"
		result.controls = "WASD移动，Shift奔跑，南侧传送门按 E 返回，" + skills.text
		result.boss_view = get_node("Bosses").play_visible()
		var player := world_to_screen(player_foot)
		result.player_screen = {"x":player.x,"y":player.y}
		_visible_target(targets, boss_room.EXIT, "返回" + str(Catalog.REGIONS[region].name), "exit", 115)
		for item: Dictionary in boss_room.pickups:
			_visible_target(targets, item.position, Catalog.ITEMS[item.item].name, "pickup", 30)
		result.objects = targets
		return result
	var gate := boss_room.entrance()
	if not gate.is_empty(): _visible_target(targets, gate.position, "挑战" + gate.name, "boss_enter", 125)
	if region == "grove": _visible_target(targets, arena.MONUMENT, "演武碑", "arena", 48)
	if charms.mirror_left > 0: _visible_target(targets, charms.mirror_foot, "镜影", "mirror", 32)
	companion.describe(targets)
	passers.describe(targets)
	if jeweler.is_visible_in_tree(): _visible_target(targets, jeweler.FOOT, jeweler.TITLE, "jeweler", 48)
	result["visible_world_events"] = world_events.play_visible()
	var data: Dictionary = Maps.MAPS[region]
	for i in range(data.sites.size()):
		var site: Array = data.sites[i]
		_visible_target(targets,site[1]*data.size,str(site[0]),"investigation",80)
	_visible_target(targets, data.spawn * data.size, "休息点 · 已用" if states[region].rested else "休息点", "rest", 60)
	for exit: Array in data.exits:
		_visible_target(targets, exit[1] * data.size, Catalog.REGIONS[exit[0]].name, "exit", 80)
	for pot: Dictionary in pots.targets:
		_visible_target(targets, pot.position - Pots.CENTER, "陶罐", "pot", 23)
	for enemy: Dictionary in current_guards():
		if enemy.has("affix"): continue
		if not fog.in_sight(enemy.position): continue
		if not _visible_target(targets,enemy.position-Vector2(0,38),Guards.NAMES[enemy.behavior],"enemy",46): continue
		if not Guards.show_health(enemy, player_foot): continue
		var top: Vector2 = enemy.position - Guards.BAR_OFFSET - Vector2(0, Guards.lift(enemy))
		var bar := Rect2(world_to_screen(top), Vector2(56,5)*WORLD_ZOOM)
		if ARENA.encloses(bar) and fog.in_sight(top) and fog.in_sight(top + Vector2(56,5)):
			targets[-1]["visible_health_bar"] = {"fill_ratio":clampf(float(enemy.hp)/float(enemy.get("max_hp",60)),0.0,1.0),"x":bar.position.x,"y":bar.position.y,"width":bar.size.x,"height":bar.size.y}
	for pickup: Dictionary in states[region].pickups:
		if pickup.get("weather_growth", false): continue
		if pickup.get("hp", 0) > 0:
			if pickup.item == "wood":
				_visible_target(targets, pickup.position - Vector2(0, 65), "可砍伐的树木", "tree", 65)
			else:
				_visible_target(targets, pickup.position - Vector2(0, 30), Catalog.ITEMS[pickup.item].name + "矿脉", "mineral", 38)
			continue
		var named := player_foot.distance_to(pickup.position) < 140
		_visible_target(targets, pickup.position, Catalog.ITEMS[pickup.item].name if named else "采集物", "pickup", 30)
	var point := world_to_screen(player_foot)
	result["player_screen"] = {"x":point.x,"y":point.y}
	result["objects"] = targets
	var terrain: Array = []
	for rect: Rect2 in Maps.obstacles(region):
		if not fog.in_sight(rect.get_center()): continue
		var painted := Rect2(world_to_screen(rect.position),rect.size*WORLD_ZOOM)
		var clipped := ARENA.intersection(painted)
		if clipped.has_area():
			terrain.append({"appearance":"地形或建筑的已绘主体，不代表完整碰撞轮廓","visible_bounds":{"x":clipped.position.x,"y":clipped.position.y,"width":clipped.size.x,"height":clipped.size.y}})
	result["visible_terrain"] = terrain
	var bosses := get_node_or_null("Bosses")
	if bosses != null: result["boss_view"] = bosses.play_visible()
	if buildings != null: result["building_view"] = buildings.play_visible()
	var traps := get_node_or_null("Traps")
	if traps != null: result["visible_hazards"] = traps.play_visible()
	var chests := get_node_or_null("Chests")
	if chests != null:
		result["visible_chests"] = chests.play_visible()
		result["chest_encounter_view"] = chests.play_visible_encounters()
	var weather := get_node_or_null("Weather")
	if weather != null: result["visible_gardens"] = weather.play_visible()
	if guards != null: result["visible_guard_warnings"] = guards.play_visible()
	if npcs != null: result["visible_npcs"] = npcs.play_visible()
	return result

func _visible_target(targets: Array, point: Vector2, title: String, kind: String, _radius: float) -> bool:
	var screen := world_to_screen(point)
	# Conservative until exact per-art bounds are available: omit edge fragments.
	if not ARENA.has_point(screen) or not fog.in_sight(point): return false
	targets.append({"title":title,"kind":kind,"x":screen.x,"y":screen.y})
	return true

func _camera_scroll() -> Vector2:
	# Keep subpixel movement in camera_origin, snap only the final view including hit recoil.
	return ((camera_origin + camera_offset) * WORLD_ZOOM * camera_pixels).round() / camera_pixels

func world_to_screen(point: Vector2) -> Vector2:
	return ARENA.position + point * WORLD_ZOOM - _camera_scroll()

func visible_world() -> Rect2:
	return Rect2(_camera_scroll() / WORLD_ZOOM, VIEW_SIZE)

func field_sun() -> float:
	return 0.0 if smooth_graphics or arena.active else MaterialArt.sun_height(get_node("Weather").hour())

func _enter_tree() -> void:
	if GameManager.has_meta("fudi_hard_mode"):
		hard_mode = GameManager.get_meta("fudi_hard_mode")
		GameManager.remove_meta("fudi_hard_mode")

func _ready() -> void:
	add_to_group("cun_play_visible")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	DisplayServer.window_set_title("福地")
	loot_rng.randomize()
	for slash: String in UNARMED_SLASHES:
		PixelVFX.texture(slash)
	PixelVFX.texture("impact-enemy")
	for id: String in Maps.Art.opened: Maps.Art.opened[id] = false
	for item: String in Catalog.ITEMS:
		inventory[item] = 0
	for id: String in Maps.IDS:
		states[id] = _create_region(id)
	_build_world_view()
	_build_hud()
	tools = Tools.new()
	tools.region = region
	add_child(tools)
	tools.atlas.can_travel = true
	tools.atlas.resource_provider = remaining_resources
	tools.atlas.set_meta("loot_provider", Loot.summary)
	tools.atlas.set_meta("travel_provider", can_fast_travel)
	tools.atlas.travel_requested.connect(func(id: String) -> void:
		if can_fast_travel(id): enter_region(id))
	tools.modal_blocker = func() -> bool: return boss_room.active or arena.busy() or interiors.active or camp_games.visible or menu.visible or get_meta("audio_settings_open", false) or get_meta("fudi_gm_open", false) or dialogue.visible or journal.visible or outcome.visible or (equipment != null and equipment.is_open())
	enter_region(region)
	var bosses := Bosses.new()
	bosses.name = "Bosses"
	add_child(bosses)
	equipment = Equipment.new()
	equipment.name = "Equipment"
	add_child(equipment)
	equipment.entry_button.draw.connect(_draw_gear_hint)
	equipment.modal.visibility_changed.connect(func() -> void:
		if equipment.is_open():
			gear_hint = false
			equipment.entry_button.queue_redraw()
			_finish_hint(Hint.EQUIPMENT))
	buildings = Buildings.new()
	buildings.name = "Buildings"
	add_child(buildings)
	var chests := Chests.new()
	chests.name = "Chests"
	add_child(chests)
	gm = GMTools.new()
	gm.name = "GMTools"
	add_child(gm)
	npcs = NPCs.new()
	npcs.name = "NPCs"
	add_child(npcs)
	npc_exchange = NpcExchange.new()
	npc_exchange.name = "NpcExchange"
	add_child(npc_exchange)
	story = Story.new()
	story.name = "Story"
	add_child(story)
	main_quest = MainQuest.new()
	main_quest.name = "MainQuest"
	add_child(main_quest)
	guards = Guards.new()
	guards.name = "Guards"
	add_child(guards)
	supplies = Supplies.new()
	supplies.name = "Supplies"
	add_child(supplies)
	book = Journal.new()
	book.name = "Journal"
	add_child(book)
	martial_arts = MartialArts.new()
	book.tabs.add_child(martial_arts)
	martial_arts.setup(self)
	book.add_codex()
	martial_arts.visibility_changed.connect(func() -> void:
		if martial_arts.is_visible_in_tree(): _finish_hint(Hint.ARTS))
	var indoor_layer := CanvasLayer.new()
	indoor_layer.layer = 120
	add_child(indoor_layer)
	interiors.game = self
	indoor_layer.add_child(interiors)
	add_child(field_events)
	add_child(routes)
	add_child(camp_games)
	add_child(companion)
	add_child(world_events)
	add_child(arena)
	jeweler = preload("res://scripts/scenes/fudi_jeweler.gd").new(self)
	jeweler.name = "Jeweler"
	world_canvas.add_child(jeweler)
	gem_cut = preload("res://scripts/scenes/fudi_gem_cut.gd").new()
	gem_cut.name = "GemCut"
	add_child(gem_cut)
	passers = preload("res://scripts/scenes/fudi_passers.gd").new()
	passers.name = "Passers"
	add_child(passers)
	boss_cards = preload("res://scripts/scenes/fudi_boss_cards.gd").new()
	boss_cards.name = "BossCards"
	add_child(boss_cards)
	persistence = Save.new()
	persistence.name = "ExpeditionSave"
	add_child(persistence)
	world_canvas.draw.connect(equipment.effects.draw_ailments)
	world_canvas.draw.connect(enemy_feedback.draw.bind(world_canvas))

func in_safe_zone() -> bool:
	return not boss_room.active and not arena.active and Maps.safe(region, player_foot)

func disengage_on_town_entry(previous: Vector2) -> void:
	if not in_safe_zone() or Maps.safe(region, previous): return
	boss_cards.clear_world()
	guards.enter_region()
	get_node("Chests").enter_region()
	get_node("Traps").enter_region(region)
	world_events.enter_region()
	equipment.effects.clear_transients()
	projectiles.clear()
	effects.clear()
	_clear_combo()
	model.reset_strike()
	player_ailments.clear()
	status_canvas.queue_redraw()
	supplies.refresh_status()

func current_guards() -> Array:
	if boss_room.active: return []
	var enemies: Array = states[region].enemies
	if world_events.elite_here(): enemies = enemies + [world_events.elite]
	return enemies if routes.ambushers.is_empty() else enemies + routes.ambushers

func combat_targets() -> Array[Dictionary]:
	if boss_room.active: return get_node("Bosses").targets(region)
	var targets: Array[Dictionary] = []
	if in_safe_zone(): return targets
	targets.assign(current_guards())
	targets.append_array(field_events.targets())
	if not world_events.spirit.is_empty(): targets.append(world_events.spirit)
	var bosses := get_node_or_null("Bosses")
	if bosses != null:
		targets.append_array(bosses.targets(region))
	var chests := get_node_or_null("Chests")
	if chests != null:
		targets.append_array(chests.targets(region))
	return targets

# Breakable objects never enter auto-aim, enemy counts or kill rewards.
func _attack_targets() -> Array[Dictionary]:
	var targets := combat_targets()
	targets.append_array(pots.targets)
	if not boss_room.active and not arena.active:
		for pickup: Dictionary in states[region].pickups:
			if pickup.get("hp", 0) > 0: targets.append(pickup)
	return targets

func _create_region(id: String) -> Dictionary:
	var pickups: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + Maps.IDS.find(id) * 79
	var extent: Vector2 = Maps.MAPS[id].size
	for item: String in Catalog.REGIONS[id].resources:
		for n in range(int(Catalog.REGIONS[id].resources[item])):
			var pickup := {"item": item, "position": Harvest.SITES[id][item][n]}
			if Harvest.breakable(id, item): pickup["hp"] = Harvest.HARDNESS
			pickups.append(pickup)
	var enemies: Array[Dictionary] = []
	for n in range(0 if id in Maps.TOWNS else int(Catalog.REGIONS[id].enemies)):
		var point := _free_point(id, rng, enemies, 90.0)
		var kind: String = Guards.STONES[n] if n < 3 else Guards.LOCAL[id][n - 3]
		enemies.append(Guards.create(point, kind))
	return {"pickups": pickups, "enemies": enemies, "visited": [false, false, false], "rested": false, "broken_pots": 0, "foot": Maps.MAPS[id].spawn * extent}

func _free_point(id: String, rng: RandomNumberGenerator, occupied: Array, safety_margin := 0.0) -> Vector2:
	var extent: Vector2 = Maps.MAPS[id].size
	for attempt in range(3000):
		var point := Vector2(rng.randf_range(130, extent.x - 130), rng.randf_range(160, extent.y - 130))
		if safety_margin > 0 and Maps.safe(id, point, safety_margin): continue
		if not Maps.walkable(id, point, 55) or point.distance_to(Maps.MAPS[id].spawn * extent) < 400 or NPCs.reserved(id, point) or FieldEvents.reserved(id, point) or Routes.reserved(id, point) or Pots.reserved(id, point):
			continue
		var clear := true
		for site: Array in Maps.MAPS[id].sites:
			if point.distance_to(site[1] * extent) < 150:
				clear = false
		for exit: Array in Maps.MAPS[id].exits:
			if point.distance_to(exit[1] * extent) < 160:
				clear = false
		for other: Dictionary in occupied:
			if point.distance_to(other.position) < 76:
				clear = false
		if clear:
			return point
	assert(safety_margin == 0, "找不到野外落点 " + id)
	# A deterministic safe road point; normal configured densities never exhaust the attempts.
	return Maps.MAPS[id].spawn * extent

func _build_world_view() -> void:
	world_view = Control.new()
	world_view.position = ARENA.position
	world_view.size = ARENA.size
	world_view.clip_contents = true
	world_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world_view)
	world_canvas = Control.new()
	world_canvas.scale = Vector2.ONE * WORLD_ZOOM
	world_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_canvas.draw.connect(_draw_world)
	world_view.add_child(world_canvas)
	world_canvas.add_child(ground)
	boss_floor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_floor.show_behind_parent = true
	boss_floor.size = boss_room.SIZE
	world_canvas.add_child(boss_floor)
	fog.z_index = 4
	world_canvas.add_child(fog)
	if not arena.active: world_canvas.add_child(Lighting.new(self))
	model = Hero.new()
	world_canvas.add_child(model)
	status_canvas = Node2D.new()
	status_canvas.z_index = 2 # Draw contact sparks over the hero on the same layer.
	status_canvas.draw.connect(_draw_player_feedback)
	world_canvas.draw.connect(status_canvas.queue_redraw)
	world_canvas.add_child(status_canvas)
	rewards.z_index = 3
	world_view.add_child(rewards)
	perfect_flash.z_index = 5
	perfect_flash.draw.connect(_draw_perfect_flash)
	world_view.add_child(perfect_flash)

func _build_hud() -> void:
	hud.build_hud()

func style_hud_button(button: Button) -> void:
	hud.style_hud_button(button)

func register_hud_action(button: Button) -> void:
	hud.register_hud_action(button)

func configure_exploration_actions(bar: HBoxContainer) -> void:
	hud.configure_exploration_actions(bar)

func register_menu_action(button: Button) -> void:
	hud.register_menu_action(button)

func set_smooth_graphics(enabled: bool) -> void:
	hud.set_smooth_graphics(enabled)

func toggle_menu() -> void:
	hud.toggle_menu()

func close_menu() -> void:
	hud.close_menu()

func remaining_resources(id: String) -> Dictionary:
	var counts: Dictionary = {}
	if not states.has(id):
		return counts
	for item: String in Catalog.REGIONS[id].resources:
		counts[item] = 0
	for pickup: Dictionary in states[id].pickups:
		counts[pickup.item] = int(counts.get(pickup.item, 0)) + 1
	return counts

func can_fast_travel(id: String) -> bool:
	return not boss_room.active and (id in Maps.INNER_RING or id == region or fog.memory.has(id))

func set_boss_ground() -> void:
	boss_floor.texture = load("res://assets/backgrounds/fudi/arenas/%s.webp" % boss_room.id)
	boss_floor.show()
	ground.hide()
	minimap.hide()
	fog.hide()
	book.track_label.hide()

func enter_region(id: String, via_gate: bool = false) -> void:
	if not states.has(id) or finished:
		return
	if boss_room.active: boss_room.close()
	if equipment != null:
		equipment.effects.clear_transients()
	var previous := region
	if world_canvas.size != Vector2.ZERO:
		states[region].foot = player_foot
	region = id
	for enemy: Dictionary in states[id].enemies:
		enemy.flash = 0.0
	if guards != null: guards.enter_region()
	tools.region = id
	var chests := get_node_or_null("Chests")
	if chests != null:
		chests.enter_region()
	var bosses := get_node_or_null("Bosses")
	if bosses != null:
		bosses.enter_region()
	var traps := get_node_or_null("Traps")
	if traps != null and traps.initialized:
		traps.enter_region(id)
	player_foot = states[id].foot
	if via_gate:
		player_foot = Maps.arrival_point(id, previous)
		gate_boost_left = 24.0 if charms.has("post") else 12.0
	if routes.is_inside_tree():
		routes.enter_region()
		field_events.enter_region()
		main_quest.site_echoes.clear()
		companion.enter_region()
		world_events.enter_region()
	world_canvas.size = Maps.MAPS[id].size
	boss_floor.hide()
	boss_floor.texture = null
	ground.show()
	fog.show()
	minimap.show()
	Landscape.set_ground(ground, id)
	get_node("Weather").reset_tracks()
	fog.outside(self)
	minimap.set_region()
	pots.enter_region(id, states[id].broken_pots, chests.regions[id] if chests != null else [])
	mailbox.wave_time = 0.0
	_reset_arrival()

func _reset_arrival() -> void:
	if passers != null:
		jeweler.refresh()
		passers.refresh()
		boss_cards.clear_world()
	model.position = player_foot
	harvest.impacts.clear()
	model.reset_strike()
	model.update_movement(Vector2.ZERO, 0)
	rewards.clear(model)
	projectiles.clear()
	effects.clear()
	_clear_combo()
	enemy_feedback.clear()
	gate_vfx.reset()
	player_ailments.clear()
	player_hit_left = 0.0
	model.modulate = Color.WHITE
	status_canvas.queue_redraw()
	hurt_timer = maxf(hurt_timer, 1.0)
	_update_camera()
	_refresh_ui()
	world_canvas.queue_redraw()
	queue_redraw()
	if persistence != null: persistence.request_save()

func request_restart() -> void:
	hard_mode_check.button_pressed = false
	restart_confirm.popup_centered(Vector2i(620, 200))

func restart() -> void:
	GameManager.set_meta("fudi_new_expedition", true)
	GameManager.set_meta("fudi_hard_mode", hard_mode_check.button_pressed)
	GameManager.goto_scene("fudi")

func leave_expedition(action: String = "menu") -> void:
	if process_mode == Node.PROCESS_MODE_DISABLED or unsaved_confirm.visible or restart_confirm.visible:
		return
	if persistence == null or persistence.blocked or persistence.save_now():
		finish_leaving(action)
		return
	tools.confirm.hide()
	menu_info.text = persistence.status
	menu.show()
	unsaved_action = action
	var verb := "退出游戏" if action == "quit" else "返回游戏选择"
	unsaved_confirm.dialog_text = persistence.status + "\n可留在福地重试。确认离开将丢失本次未保存的进度，不清空已有存档。"
	unsaved_confirm.ok_button_text = "不保存，" + verb
	unsaved_confirm.popup_centered(Vector2i(550, 195))
	unsaved_confirm.get_cancel_button().grab_focus()

func finish_leaving(action: String) -> void:
	if action == "quit":
		get_node("Audio").queue_free()
		process_mode = Node.PROCESS_MODE_DISABLED
		var tree := get_tree()
		await tree.process_frame
		# The mixer runs on wall time. A long travel frame can consume a game timer immediately.
		var until := Time.get_ticks_msec() + 200
		while Time.get_ticks_msec() < until:
			await tree.process_frame
		tree.quit()
	else:
		GameManager.goto_scene("menu")

func resume_exploration() -> void:
	finished = false
	outcome.hide()
	hurt_timer = maxf(hurt_timer, 1.0)

func recover_from_defeat() -> void:
	if not finished or health > 0: return
	inventory.crystal -= mini(2, inventory.crystal)
	get_node("Bosses").reset_region_alive(region)
	if boss_room.active: boss_room.close()
	else: get_node("Chests").reset_region_active(region)
	health = 60
	mana = MAX_MANA
	hurt_timer = 2.0
	finished = false
	outcome.hide()
	player_foot = Maps.MAPS[region].spawn * Maps.MAPS[region].size
	enter_region(region)

func _unhandled_input(event: InputEvent) -> void:
	if mouse_combat and event is InputEventMouseButton and event.pressed:
		combat.mouse_attack(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if not _paused(): get_node("Bosses").skip_intro()
		if menu.visible:
			if key == KEY_ESCAPE:
				close_menu()
			get_viewport().set_input_as_handled()
			return
		if dialogue.visible:
			if key == KEY_F and play_button.visible:
				camp_games.open()
			elif key == KEY_ESCAPE or (key == KEY_E and not main_quest.advance()):
				dialogue.hide()
			get_viewport().set_input_as_handled()
			return
		if journal.visible:
			if key == KEY_V and not martial_arts.visible:
				book.select_page(martial_arts.get_index())
			elif key in [KEY_B, KEY_V, KEY_ESCAPE]:
				journal.hide()
			get_viewport().set_input_as_handled()
			return
		if tools.is_open() or finished:
			return
		if key == KEY_ESCAPE and not _paused():
			toggle_menu()
			get_viewport().set_input_as_handled()
		elif key in [KEY_B, KEY_V] and not _paused():
			open_journal(key == KEY_V)
			get_viewport().set_input_as_handled()
		elif key == KEY_F and not mouse_combat and not boss_room.active and not _paused() and player_foot.distance_to(Maps.MAPS[region].spawn * Maps.MAPS[region].size) < 95:
			camp_games.open()
			get_viewport().set_input_as_handled()
		elif key in [KEY_E, KEY_T]:
			interact(key == KEY_T)
			get_viewport().set_input_as_handled()
		elif key == KEY_SPACE and not _paused():
			_dodge()
			get_viewport().set_input_as_handled()
		elif key in [KEY_X, KEY_G] and not arena.active and not _paused():
			if key == KEY_X: boss_cards.cycle()
			else: boss_cards.cast()
			get_viewport().set_input_as_handled()
		elif key in [KEY_1, KEY_2] and not _paused():
			supplies.use_quick("health" if key == KEY_1 else "mana")
			get_viewport().set_input_as_handled()
		elif not _paused() and (ATTACK_KEYS.has(key) or (mouse_combat and combat.MOUSE_KEYS.has(key))):
			combat.skill_key(key)
			get_viewport().set_input_as_handled()

func _request_attack(kind: String, aim := Vector2.ZERO) -> void:
	combat.request_attack(kind, aim)

func _clear_combo() -> void:
	combat.clear_combo()

func _casting() -> bool:
	return combat.casting()

func _movement_direction() -> Vector2:
	return combat.movement_direction()

func dodge_cooldown() -> float:
	return combat.dodge_cooldown()

func _dodge() -> void:
	combat.dodge()

func _aim_direction(max_range: float, half_angle_deg: float) -> Vector2:
	return combat.aim_direction(max_range, half_angle_deg)

func attack(kind: String) -> bool:
	return combat.attack(kind)

func _slash_art(weapon: String) -> String:
	return combat.slash_art(weapon)

func _launch_dragon(effect: Dictionary) -> void:
	combat.launch_dragon(effect)

func _release_spell(effect: Dictionary) -> void:
	combat.release_spell(effect)

func _damage(enemy: Dictionary, amount: int, kind: String = "", direction: Vector2 = Vector2.ZERO, impact: String = "impact-enemy") -> void:
	combat.damage(enemy, amount, kind, direction, impact)

func _apply_enemy_damage(enemy: Dictionary, amount: int, ailment: String = "", direction: Vector2 = Vector2.ZERO, impact: String = "impact-enemy") -> void:
	combat.apply_enemy_damage(enemy, amount, ailment, direction, impact)

func take_enemy_hit(amount: int, ailment: String = "", direction: Vector2 = Vector2.ZERO) -> int:
	return combat.take_enemy_hit(amount, ailment, direction)

func lose_health(damage: int) -> void:
	combat.lose_health(damage)

func show_player_ailment(key: String, duration: float) -> void:
	if key == "status-burn" and charms.has("kilnwood"): return
	if player_ailments.has(key):
		var current: Dictionary = player_ailments[key]
		duration = maxf(duration, current.duration - current.age)
	player_ailments[key] = {"age": 0.0, "duration": duration}
	status_canvas.queue_redraw()

func _draw_perfect_flash() -> void:
	var light := combat.perfect_left / combat.PERFECT_TIME
	for i in 8:
		perfect_flash.draw_rect(Rect2(Vector2.ZERO, ARENA.size).grow(-2 - 4 * i), Color("#ffd585", light * (8 - i) * 0.07), false, 4.0)

func _draw_player_feedback() -> void:
	if counter_left > 0:
		status_canvas.draw_set_transform(player_foot, 0.0, Vector2(1, 0.38))
		var light := combat.perfect_left / combat.PERFECT_TIME
		status_canvas.draw_arc(Vector2.ZERO, 37 + 12 * light, 0, TAU, 40, Color("#ffe394"), 3.0 + 6.0 * light)
		status_canvas.draw_set_transform(Vector2.ZERO)
	if dodge_success and dodge_age < 0.55:
		PlayerVFX.draw_evade(status_canvas, player_foot, dodge_age)
	for effect: Dictionary in effects:
		PlayerVFX.draw_front(status_canvas, effect, player_foot)
	enemy_feedback.draw_finisher(status_canvas)
	for key: String in player_ailments:
		var effect: Dictionary = player_ailments[key]
		var alpha := 0.85 * minf(1.0, (effect.duration - effect.age) / 0.24)
		PixelVFX.draw(status_canvas, key, player_foot - Vector2(0, 59), effect.age, Vector2.ONE * 2.0, 0.0, Color(1, 1, 1, alpha), true)
	if player_hit_left > 0.0:
		var progress := 1.0 - player_hit_left / PLAYER_HIT_DURATION
		PixelVFX.draw(status_canvas, "impact-player", player_foot - Vector2(0, 53), progress * PixelVFX.LIFETIME, Vector2.ONE * 2, player_hit_angle)
	enemy_feedback.draw_spray(status_canvas)
	pots.draw_breaks(status_canvas)
	harvest.draw_impacts(status_canvas)
	rewards.draw_meteors(status_canvas, player_foot)
	enemy_feedback.draw_numbers(status_canvas, visible_world(), fog)

func incoming_damage(amount: int) -> int:
	return combat.incoming_damage(amount)

func _remove_dead() -> void:
	world_events.collect_defeated()
	routes.collect_defeated()
	field_events.collect_defeated()
	var enemies: Array = states[region].enemies
	for i in range(enemies.size() - 1, -1, -1):
		if int(enemies[i].hp) <= 0:
			world_events.summer_drop(enemies[i].position)
			var item := Loot.roll_monster(region, loot_rng)
			if not item.is_empty():
				_spawn_equipment(region, item, enemies[i].position, "monster_drop")
				if enemies[i].has("drop"):
					states[region].pickups.append({"item": enemies[i].drop, "position": enemies[i].position, "monster_drop": true})
			enemies.remove_at(i)
	var remaining := 0
	for id: String in states:
		remaining += states[id].enemies.size()
	var bosses := get_node_or_null("Bosses")
	if bosses != null:
		bosses.collect_defeated()
		for id: String in bosses.bosses:
			var boss: Dictionary = bosses.bosses[id]
			if int(boss.hp) <= 0 and not boss.get("equipment_paid", false):
				var item := Loot.roll_boss(id, loot_rng)
				if not item.is_empty():
					var destination: String = bosses.Catalog.DEFINITIONS[id].region
					_spawn_equipment(destination, item, boss.position, "boss_drop")
				boss["equipment_paid"] = true
		remaining += bosses.remaining()
	var chests := get_node_or_null("Chests")
	if chests != null:
		chests.collect_defeated()
		remaining += chests.remaining()
	if remaining == 0 and not round_cleared:
		round_cleared = true
		_end_round(true)

func _spawn_equipment(id: String, item: String, origin: Vector2, source: String) -> void:
	if boss_room.active and source == "boss_drop":
		boss_room.pickups.append({"item": item, "position": move_world(origin, Vector2(-64, 0)), "boss_drop": true})
		return
	var point := origin
	for offset: Vector2 in [Vector2(-64, 0), Vector2(64, 0), Vector2(0, 64), Vector2(0, -64)]:
		if Maps.walkable(id, origin + offset, 28):
			point = origin + offset
			break
	var pickup := {"item": item, "position": point}
	pickup[source] = true
	states[id].pickups.append(pickup)

func _collect_nearby() -> void:
	var pickups: Array = boss_room.pickups if boss_room.active else states[region].pickups
	var rare := PackedStringArray()
	for i in range(pickups.size() - 1, -1, -1):
		if pickups[i].get("hp", 0) > 0: continue
		if player_foot.distance_to(pickups[i].position) <= (96 if companion.active == "cat" else 32):
			var item: String = pickups[i].item
			inventory[item] += 1
			if not hints_seen & Hint.EQUIPMENT and Loot.ITEMS.has(item): gear_hint = true
			if Loot.ITEMS.has(item) and (pickups[i].get("boss_drop", false) or item.contains("@mutated") or item.begins_with("w")):
				if rare.is_empty():
					rewards.launch_star(pickups[i].position, player_foot)
				rare.append(Loot.ITEMS[item].name)
			sound_requested.emit("pickup")
			pickups.remove_at(i)
			if persistence != null: persistence.request_save()
	if not rare.is_empty():
		rewards.announce("珍品入袋", rare[0] if rare.size() == 1 else "%s等 %d 件" % [rare[0], rare.size()])

func _finish_hint(flag: int) -> void:
	hud.finish_hint(flag)

func _draw_gear_hint() -> void:
	hud.draw_gear_hint()

func _tick_hints(delta: float) -> void:
	hud.tick_hints(delta)

func _process(delta: float) -> void:
	if _paused():
		tip.hide()
		queued_skill = ""
		model.update_movement(Vector2.ZERO, 0)
		return
	combat.tick_slow(delta)
	get_node("Bosses").tick_effects(delta)
	var visual_delta := delta
	if enemy_feedback.kick_left > 0.0 or not enemy_feedback.bursts.is_empty() or not enemy_feedback.splatters.is_empty() or not enemy_feedback.numbers.is_empty() or not pots.breaks.is_empty() or not harvest.impacts.is_empty():
		visual_delta = enemy_feedback.tick(delta)
		pots.tick(visual_delta)
		harvest.tick(visual_delta)
		if finished:
			_apply_kick()
			world_canvas.queue_redraw()
	if player_hit_left > 0.0:
		player_hit_left = maxf(0.0, player_hit_left - visual_delta)
		model.modulate = Color.WHITE.lerp(Color("#ff9c8c"), player_hit_left / PLAYER_HIT_DURATION)
		status_canvas.queue_redraw()
	if not player_ailments.is_empty():
		for key: String in player_ailments.keys():
			player_ailments[key].age += delta
			if player_ailments[key].age >= player_ailments[key].duration:
				player_ailments.erase(key)
		status_canvas.queue_redraw()
	if finished:
		model.update_movement(Vector2.ZERO, 0)
		return
	counter_left = maxf(0, counter_left - delta)
	loot_glint_time = fmod(loot_glint_time + delta, 1.25)
	slash_chain_left = maxf(0.0, slash_chain_left - delta)
	charms.tick(self, delta)
	var recovery := MANA_RECOVERY * (1.0 if arena.active else buildings.multiplier("mana")) + (2.5 if charms.has("ruins") else 0.0)
	mana = minf(MAX_MANA, mana + delta * recovery + supplies.mana_bonus(delta) + 4.0 * minf(delta, gate_boost_left))
	supplies.tick(delta)
	if equipment != null:
		equipment.effects.tick(delta)
		if finished:
			return
	var direction := _movement_direction()
	var previous := player_foot
	var traps := get_node_or_null("Traps")
	var movement_scale: float = traps.movement_scale() if traps != null and traps.initialized else 1.0
	var move_speed := SPEED + (float(equipment.bonuses().speed) if equipment != null else 0.0)
	if buildings != null:
		move_speed *= buildings.multiplier("speed")
	move_speed *= gm.speed_multiplier() if gm != null else 1.0
	if charms.has("wetland") and (region == "wetland" or get_node("Weather").current_weather(region) in ["rain", "storm"]):
		move_speed *= 1.1
	if gate_boost_left > 0:
		move_speed *= 1.15
		gate_boost_left = maxf(0.0, gate_boost_left - delta)
	var dodging := dodge_age < Hero.DODGE_DURATION
	var run: bool = (hud.run_button.button_pressed or Input.is_key_pressed(KEY_SHIFT)) and not dodging and not _casting()
	if run: move_speed *= RUN_SCALE
	if direction != Vector2.ZERO or dodging: get_node("Bosses").skip_intro()
	if dodging:
		# Integrate an ease-out over the exact portion of the dash in this frame.
		var start := 1.0 - dodge_age / Hero.DODGE_DURATION
		var end := maxf(0, start - delta / Hero.DODGE_DURATION)
		player_foot = move_world(player_foot, facing * DODGE_DISTANCE * (1.24 if charms.has("causeway") else 1.0) * (start * start - end * end))
		charms.dash(self, previous)
	else:
		var single_axis := absf(direction.x) == 1.0 or absf(direction.y) == 1.0
		player_foot = move_world(player_foot, direction * move_speed * movement_scale * minf(delta, 0.1), single_axis)
		if previous != player_foot:
			get_node("Weather").walk(previous, player_foot)
	disengage_on_town_entry(previous)
	dodge_age = minf(DODGE_COOLDOWN, dodge_age + delta)
	if direction != Vector2.ZERO and dodge_age >= Hero.DODGE_DURATION:
		facing = direction
	var map: Dictionary = Maps.MAPS[region]
	if not boss_room.active: gate_vfx.tick(delta, map.exits, map.size, player_foot)
	model.position = player_foot
	model.running = run and previous != player_foot
	if dodging:
		model.update_movement(player_foot - previous, delta)
		if dodge_age < Hero.DODGE_DURATION and player_foot.distance_to(dodge_trail[-1].point) >= 34:
			dodge_trail.append({"point": player_foot, "frame": model.frame, "age": dodge_age})
	elif enemy_feedback.hitstop == 0.0:
		model.update_movement(player_foot - previous, visual_delta)
	hurt_timer = maxf(0, hurt_timer - delta)
	for key: String in cooldowns:
		cooldowns[key] = maxf(0, float(cooldowns[key]) - delta)
	if boss_room.active:
		if region == "snowridge":
			field_events.tick(delta)
			if finished: return
		companion.tick(delta)
	elif not arena.active:
		routes.tick(delta)
		field_events.tick(delta)
		main_quest.tick(delta)
		if finished: return
		guards.tick(combat.enemy_step)
		if finished: return
		world_events.tick(delta)
		if health <= 0:
			_end_round(false)
			return
		companion.tick(delta)
	combat.tick_attacks(delta, visual_delta)
	if not arena.active:
		boss_cards.tick(delta)
		_collect_nearby()
		if not boss_room.active: mailbox.tick(self, delta)
	if health <= 0:
		_end_round(false)
	if queued_skill != "" and cooldowns[queued_skill] == 0 and dodge_age >= Hero.DODGE_DURATION and not _casting():
		var next := queued_skill
		queued_skill = ""
		if queued_aim != Vector2.ZERO: facing = queued_aim
		attack(next)
	_refresh_ui()
	_update_camera(delta)
	if not finished: _tick_hints(delta)
	rewards.tick(model, world_to_screen(player_foot) - ARENA.position, visual_delta)
	world_canvas.queue_redraw()

func _tick_projectiles(delta: float) -> void:
	combat.tick_projectiles(delta)

func _end_round(won: bool, restoring: bool = false) -> void:
	hud.end_round(won, restoring)

func _victory_report() -> String:
	return hud.victory_report()

func _inventory_total() -> int:
	return hud.inventory_total()

func _refresh_ui() -> void:
	hud.refresh_ui()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d1c26"))

func draw_field_label(point: Vector2, title: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := point - Vector2(width * 0.5, 0)
	world_canvas.draw_string_outline(font, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color("#122a3b"))
	world_canvas.draw_string(font, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func draw_interaction(point: Vector2, title: String, can_interact: bool) -> void:
	var distance := player_foot.distance_to(point)
	if distance >= 140.0 or (not can_interact and not focus.is_empty()): return
	var alpha := 1.0 - smoothstep(110.0, 140.0, distance)
	var text := "[E] " + title if can_interact else title
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24
	var box := Rect2((point + Vector2(-width * 0.5, 18)).round(), Vector2(width, 33))
	world_canvas.draw_rect(box, Color("#0e2529", 0.91 * alpha))
	world_canvas.draw_rect(box, Color("#c9a66b", 0.82 * alpha), false, 1.5)
	world_canvas.draw_string(font, box.position + Vector2(12, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ffe5a8" if can_interact else "#c6e2dc", alpha))

func _draw_world() -> void:
	if not states.has(region):
		return
	var canvas := world_canvas
	if boss_room.active:
		gate_vfx.draw_portal(canvas, boss_room.EXIT, loot_glint_time)
		draw_interaction(boss_room.EXIT, "返回" + str(Catalog.REGIONS[region].name), focus.get("kind") == "boss_leave")
	else:
		_draw_outdoors()
	charms.draw_mirror(self)
	companion.draw()
	enemy_feedback.draw_stains(canvas)
	HeroShadow.draw(self)
	_draw_loot(boss_room.pickups if boss_room.active else states[region].pickups)
	_draw_combat()

func _draw_outdoors() -> void:
	var canvas := world_canvas
	var data: Dictionary = Maps.MAPS[region]
	routes.draw_world()
	if region in Maps.MIXED:
		var border: float = Maps.TOWN_FRACTION * data.size.x
		var visible_area := visible_world()
		if absf(player_foot.x - border) < 900:
			for y in range(ceili(visible_area.position.y / 28) * 28, int(visible_area.end.y), 28):
				var mark := Vector2(border, y)
				if Maps.walkable(region, mark, 0):
					canvas.draw_rect(Rect2(mark - Vector2(4, 0), Vector2(8, 17)), Color("#173630ab"))
					canvas.draw_rect(Rect2(mark - Vector2(2, 0), Vector2(4, 13)), Color("#82ffda"))
			if absf(player_foot.x - border) < 240:
				draw_field_label(Vector2(border, player_foot.y - 170), "← 安全区    野外 →", 17, Color("#d6fff1"))
	var gate := boss_room.entrance()
	if not gate.is_empty():
		var foot: Vector2 = gate.position
		gate_vfx.draw_portal(canvas, foot, loot_glint_time, Color("#ff9868"))
		Bosses.Skills.draw_sigil(canvas, gate.id, Rect2(foot - Vector2(37, 126), Vector2(74, 74)))
		draw_field_label(foot - Vector2(0, 178), gate.name, 19, Color("#ffe8af"))
		draw_interaction(foot, "挑战" + gate.name, focus.get("kind") == "boss_enter")
	for pot: Dictionary in pots.targets:
		Pots.draw_pot(canvas, pot.position, false)
	for i in data.sites.size():
		var point := Maps.site_position(region, i)
		var title: String = data.sites[i][0]
		if region == "post" and i == 0:
			var stage := Mailbox.stage(states.post.visited)
			mailbox.draw(canvas, point, stage, loot_glint_time)
			if stage == Mailbox.Stage.BURNING: title = "信火正旺 · 安全"
		elif region == "grove" and i == 0 and story.state.stage == 3:
			title = "祝婶的热汤"
		elif states[region].visited[i]:
			title += " · 已记录"
		draw_interaction(point, title, focus.get("kind") == "site" and focus.index == i)
	var rest: Vector2 = data.spawn * data.size
	draw_interaction(rest, "休息点 · 已用" if states[region].rested else "休息点", focus.get("kind") == "rest")
	for exit: Array in data.exits:
		var point: Vector2 = exit[1] * data.size
		gate_vfx.draw(canvas, point, exit[0])
		draw_interaction(point, "前往" + str(Catalog.REGIONS[exit[0]].name), focus.get("kind") == "exit" and focus.destination == exit[0])
	var sun := field_sun()
	for enemy: Dictionary in current_guards():
		EnemyFeedback.draw_guard(canvas, enemy, player_foot, loot_glint_time, sun)
		if Guards.show_health(enemy, player_foot):
			var top: Vector2 = enemy.position - Guards.BAR_OFFSET - Vector2(0, Guards.lift(enemy))
			canvas.draw_rect(Rect2(top, Vector2(56, 5)), Color("#18212b"))
			canvas.draw_rect(Rect2(top, Vector2(56.0 * enemy.hp / enemy.max_hp, 5)), Color("#dc947e"))

func _draw_loot(pickups: Array) -> void:
	var canvas := world_canvas
	for pickup: Dictionary in pickups:
		if pickup.get("weather_growth", false): continue
		var info: Dictionary = Catalog.ITEMS[pickup.item]
		var item: Vector2 = pickup.position
		if pickup.get("hp", 0) > 0:
			if focus.get("node") == pickup: draw_interaction(item, focus.name, true)
		elif Loot.ITEMS.has(pickup.item):
			var mutated: bool = str(pickup.item).contains("@mutated")
			if mutated or pickup.get("boss_drop", false):
				var tint := Color("#dea1ff") if mutated else Color("#ffce7c")
				PixelVFX.draw_rare_drop(canvas, item, loot_glint_time, tint)
			canvas.draw_texture_rect(info.icon, Rect2(item - Vector2(24, 26), Vector2(48, 48)), false)
			if player_foot.distance_to(item) < 140:
				draw_field_label(item + Vector2(0, 40), info.name, 16, Color(info.color))
		elif not pickup.get("chest_drop", false):
			if boss_room.active: MaterialArt.draw_prop(canvas, MaterialArt.RESOURCES.find(pickup.item), item)
			if player_foot.distance_to(item) < 140:
				draw_field_label(item + Vector2(0, 27), info.name, 16, Color("#d3f4cf"))

func _draw_combat() -> void:
	var canvas := world_canvas
	var origin := player_foot - Vector2(0, 30)
	if dodge_age < 0.36:
		PlayerVFX.draw_dash(canvas, player_foot, dodge_trail, dodge_age, dodge_success)
	elif model.running and model.walking:
		PlayerVFX.draw_run(canvas, player_foot, facing, model.walk_phase)
	if facing != Vector2.ZERO:
		PixelVFX.cue_segment(canvas, origin + facing * 26, origin + facing * 48, 3.0, Color("#f5d69b"))
	for shot: Dictionary in projectiles:
		PlayerVFX.draw_shot(canvas, shot, PROJECTILE_LIFETIME - float(shot.life))
	for effect: Dictionary in effects:
		PlayerVFX.draw_ground(canvas, effect, player_foot)

func _paused() -> bool:
	return arena.busy() or interiors.active or camp_games.visible or (unsaved_confirm != null and unsaved_confirm.visible) or (restart_confirm != null and restart_confirm.visible) or (persistence != null and persistence.blocked) or menu.visible or get_meta("audio_settings_open", false) or get_meta("fudi_gm_open", false) or tools.is_open() or dialogue.visible or journal.visible or (equipment != null and equipment.is_open())

func move_world(origin: Vector2, displacement: Vector2, slide: bool = false) -> Vector2:
	if boss_room.active:
		var bounds := boss_room.BOUNDS.grow(-22.0)
		return (origin + displacement).clamp(bounds.position, bounds.end)
	var point := origin
	var steps := maxi(1, ceili(displacement.length() / MOVE_STEP))
	var step := displacement / steps
	for i in range(steps):
		var before := point
		var horizontal := point + Vector2(step.x, 0)
		if Maps.walkable(region, horizontal):
			point.x = horizontal.x
		var vertical := point + Vector2(0, step.y)
		if Maps.walkable(region, vertical):
			point.y = vertical.y
		if slide and before == point:
			point = _slide_along_edge(point, step)
	return point

func move_enemy(origin: Vector2, displacement: Vector2, slide := false) -> Vector2:
	var point := move_world(origin, displacement, slide)
	return origin if not boss_room.active and not arena.active and Maps.safe(region, point, 22) else point

func _slide_along_edge(point: Vector2, step: Vector2) -> Vector2:
	# Only steer when the road leaves exactly one forward diagonal open.
	var left := point + step.rotated(-PI / 4)
	var right := point + step.rotated(PI / 4)
	var can_left := Maps.walkable(region, left)
	var can_right := Maps.walkable(region, right)
	if can_left != can_right:
		return left if can_left else right
	# A short step can miss the corner on both sides. Probe ahead without jumping to it.
	var ahead := step.normalized() * MOVE_STEP
	var side := ahead.orthogonal()
	can_left = Maps.walkable(region, point + ahead + side)
	can_right = Maps.walkable(region, point + ahead - side)
	if can_left == can_right: return point
	var along := point + (step.orthogonal() if can_left else -step.orthogonal())
	return along if Maps.walkable(region, along) else point

func _update_camera(delta: float = 0.0) -> void:
	# Leave headroom for tall boss silhouettes and their health bars.
	var headroom := buildings.camera_height() if buildings != null and not boss_room.active else 0.65
	var limit: Vector2 = (boss_room.SIZE if boss_room.active else Maps.MAPS[region].size) - VIEW_SIZE
	var target := (player_foot - VIEW_SIZE * Vector2(0.5, headroom)).clamp(Vector2.ZERO, limit)
	camera_origin = camera_origin.lerp(target, 1.0 - exp(-12.0 * delta)) if delta > 0.0 else target
	intro_pan = get_node("Bosses").intro_offset() if delta > 0.0 else Vector2.ZERO
	if not boss_room.active: fog.explore(player_foot, companion.active == "cen-chi")
	_apply_kick()
	minimap.queue_redraw()

func _apply_kick() -> void:
	var limit: Vector2 = (boss_room.SIZE if boss_room.active else Maps.MAPS[region].size) - VIEW_SIZE
	camera_offset = (intro_pan + enemy_feedback.camera_kick()).clamp(-camera_origin, limit - camera_origin)
	camera_pixels = world_view.get_screen_transform().get_scale()
	world_canvas.position = -_camera_scroll()
	var recoil := EnemyFeedback.rebound(minf(1.0, enemy_feedback.kick_left / 0.09))
	model.rotation = model.lean() + enemy_feedback.impulse.x * 0.018 * recoil
	model.scale = model.pose_scale * Vector2(1.0 + recoil * 0.08, 1.0 - recoil * 0.09)

func interaction_target() -> Dictionary:
	if boss_room.active: return boss_room.target()
	var data: Dictionary = Maps.MAPS[region]
	var nearest := INF
	var target := {}
	for i in range(data.sites.size()):
		var distance := player_foot.distance_to(Maps.site_position(region, i))
		if distance <= 100 and distance < nearest:
			nearest = distance
			target = {"kind": "site", "index": i, "name": str(data.sites[i][0]) + " · " + str(data.npc)}
	var rest := player_foot.distance_to(data.spawn * data.size)
	if rest < 95 and rest < nearest:
		nearest = rest
		target = {"kind": "rest", "name": "休息点 · E 后按 F 游玩" if mouse_combat else "休息点 · F 小游戏 · B 修补"}
	for exit: Array in data.exits:
		var distance := player_foot.distance_to(exit[1] * data.size)
		if distance <= 120 and distance < nearest:
			nearest = distance
			target = {"kind": "exit", "destination": exit[0], "name": "前往" + str(Catalog.REGIONS[exit[0]].name)}
	if not routes.is_inside_tree(): return target
	for candidate: Dictionary in [npcs.interaction_target(), jeweler.target(), get_node("Chests").interaction_target(), interiors.target(), buildings.target(), field_events.target(), routes.target(), arena.target(), boss_room.target()]:
		if not candidate.is_empty() and candidate.distance < nearest:
			nearest = candidate.distance
			target = candidate
	for node: Dictionary in states[region].pickups:
		if node.get("hp", 0) <= 0: continue
		var distance := player_foot.distance_to(node.position)
		if distance <= Harvest.REACH and distance < nearest and get_node("Bosses").visible_path(player_foot, node.position):
			nearest = distance
			var tree: bool = node.item == "wood"
			var action := "伐木" if tree else "开采%s" % Catalog.ITEMS[node.item].name
			target = {"kind": "chop" if tree else "mine", "node": node, "name": action + " · 也可攻击"}
	return passers.target() if target.is_empty() else target

func interact(fill_missing := false) -> void:
	if finished or _paused():
		return
	var target := interaction_target()
	if target.is_empty() or (fill_missing and target.kind != "chest"):
		return
	if target.kind in ["site", "rest"]:
		sound_requested.emit("discovery")
	var data: Dictionary = Maps.MAPS[region]
	match target.kind:
		"mine", "chop":
			harvest.hit(self, target.node, target.node.hp, Vector2.ZERO)
			_collect_nearby()
			_refresh_ui()
			world_canvas.queue_redraw()
			return
		"boss_enter":
			boss_room.enter(target.id)
			return
		"boss_leave":
			boss_room.leave()
			return
		"arena":
			arena.open()
			return
		"contract":
			buildings.interact()
			return
		"interior":
			interiors.enter()
			return
		"event":
			field_events.interact()
			return
		"route":
			routes.interact()
			return
		"jeweler":
			gem_cut.open()
			return
		"passer":
			passers.talk(target.passer)
			return
		"npc":
			npcs.talk(target.npc_id)
			npc_exchange.present(target.npc_id)
			return
		"chest":
			get_node("Chests").interact(target.chest, fill_missing)
			return
		"exit":
			enter_region(target.destination, true)
			return
		"rest":
			player_ailments.clear()
			status_canvas.queue_redraw()
			play_button.get_parent().show()
			play_button.show()
			companion.refresh()
			if states[region].rested:
				dialogue_text.text = "这里的恢复物资已经用过。在附近打开B物品页，可消耗木料3和松脂1修补，再休息一次。"
			elif health >= 100:
				dialogue_text.text = "生命充足，恢复物资留在这里。需要时再回来休息。"
			else:
				health = 100
				states[region].rested = true
				dialogue_text.text = "周围很安全。生命恢复至 100。用过的休息点可在B物品页消耗木料3和松脂1修补。"
		"site":
			var index: int = target.index
			if index > 0 and not states[region].visited[index - 1]:
				dialogue_text.text = "线索尚缺一段。先前往“%s”调查，再回来看这里的记录。" % data.sites[index - 1][0]
			else:
				states[region].visited[index] = true
				dialogue_text.text = "%s · %s\n%s\n\n%s" % [data.npc, data.chapter, data.sites[index][2], "十域人物见闻已收齐。B 可回看。" if _visited_total() == Maps.site_total() else "已记入见闻。B 可回看。"]
				if region == "post":
					if index == 0 and Mailbox.stage(states.post.visited) == Mailbox.Stage.BURNING:
						dialogue_text.text += "\n邮箱上的信火照亮了邮路，不会伤人。"
					elif index == 2:
						dialogue_text.text += "\n未寄出的邮局 · 邮箱上的火焰熄灭了。"
			if region == "grove" and index == 0 and story != null:
				_finish_hint(Hint.STOVE)
				story.present()
			main_quest.present(index)
	if persistence != null: persistence.request_save()
	dialogue.show()
	model.update_movement(Vector2.ZERO, 0)
	_refresh_ui()
	world_canvas.queue_redraw()

func _visited_total() -> int:
	var count := 0
	for state: Dictionary in states.values():
		for visited: bool in state.visited:
			if visited:
				count += 1
	return count

func open_journal(martial := false) -> void:
	book.open(martial)

func journal_help() -> String:
	var lines: Array[String] = ["帮助 · WASD移动，Shift奔跑，E交互，M地图，B行囊，C装备，V学武。\n" + skills.text + "。\n斩击免费，灵弹8法力，震荡16法力。法力每秒恢复4点。\n蓄力守卫：走出黄圈；投石守卫：横移躲开锁定射线；冲锋守卫：避开预警直道，等出招后反击。\n攻击系红绳的树木或发亮的矿脉，靠近拾取材料。也可在旁边按E伐木、开采。\nB物品页用植物制作回血与回蓝补给，顶部按钮可在战斗中快速使用。木料3与松脂1可修补已用过的休息点。\nEsc保存或确认重新开始；进度独立保存，离线不推进。"]
	lines.append("旧灶台找祝婶接取《第十一双筷子》，B 委托页追踪和回看。\nV 打开武学，开局可学一招，调查 3、6、9 处地标各解锁一次学习机会。拖动已学招式到技能栏，或在栏内拖动换位。")
	lines.append("重伤后可消耗至多 2 灵晶回本区休息点重整，保留装备与探索进度。携带凝灵替身符会自动抵挡一次致命伤。\n秘药在物品页制作和使用，同种效果刷新。找商人回收材料或拆解未穿戴、未融合的装备可得到灵晶。")
	lines.append("花妖锁定脚下，妖蛾齐射三弹。绕到岩蟹身后，贴近水母避开电环。霜牙狼落地时才判伤，炭火蜥吐火时横移。\n伤害飘字按实际扣血显示。白色为普通命中，金色为重击或击败，橙色为灼烧，红色为自己受伤。")
	lines.append("M 地图查看各域玩法。外环先通过光门抵达，之后可快传。过门获得 12 秒轻身，移速提高 15%，每秒额外回蓝 4。\n小地图青色菱形标出机关与摊位。食堂、邮驿、铸造大殿和档案馆可在门口按 E 进入，Esc 离开。")
	lines.append("1 回血，2 回蓝。闪身避开攻击回蓝 15，金环亮起的 1.2 秒内，斩击或回旋斩首次命中伤害提高 40%，立即刷新斩击。灵弹和穿云箭能瞄准前方小角度内的敌人。")
	lines.append("连按 " + skills.binding("j") + " 可提前接下一斩。按" + skills.cap(7) + "闪身，配合 WASD 选方向。\n野外随脚步驱散迷雾，城镇安全区常亮。归航救援营东南方有只橘猫，跟它上台阶，转动灯镜引光。")
	var chests := get_node_or_null("Chests")
	if chests != null:
		lines.append("\n宝箱 · 金色方块为普通箱，紫色方块为异变箱；靠近按E开启。")
		for id: String in Maps.IDS:
			lines.append("%s：%s" % [Catalog.REGIONS[id].name, chests.summary(id)])
	lines.append("首领技能卡 · 击败独立战场首领，自动获得并选中其绝技卡。X 切换，G 施放，所有卡共享 18 秒冷却。\n锁定前方敌人，0.8 秒后命中青色圈内的敌人，半径 230，基础伤害 140。安全区与演武中无法施放。")
	lines.append("\n掉落规则 · 小怪35%掉落装备，Boss必掉1件；靠近光圈自动拾取。")
	for id: String in Maps.IDS:
		lines.append("%s：%s" % [Catalog.REGIONS[id].name, Loot.REGIONS[id].name])
	for id: String in Loot.BOSSES:
		var config: Dictionary = Loot.BOSSES[id]
		var choices: Array[String] = []
		for item: String in Loot.pool(config):
			choices.append(Loot.ITEMS[item].name)
		lines.append("%s必掉1件：%s" % [Bosses.Catalog.DEFINITIONS[id].name, "、".join(choices)])
	var traps := get_node_or_null("Traps")
	if hard_mode and traps != null and traps.initialized:
		lines.append("\n环境陷阱 · 黄圈预警后爆发，可用WASD闪避；地图、对话、行囊与结算时暂停。")
		for id: String in Maps.IDS:
			lines.append("\n%s：%s" % [Catalog.REGIONS[id].name, traps.summary(id)])
	var weather := get_node_or_null("Weather")
	if weather != null and weather.initialized:
		lines.append("\n天气与生态 · 每75秒轮换；适生药圃18–28秒成熟，可反复采集。")
		for id: String in Maps.IDS:
			lines.append("\n%s：%s" % [Catalog.REGIONS[id].name, weather.summary(id)])
			for item: String in weather.Ecology.CLIMATES[id].plants:
				lines.append("%s · 适生%s · %.0f秒成熟" % [Catalog.ITEMS[item].name, weather.Ecology.weather_names(weather.Ecology.PLANTS[item].weather), weather.Ecology.PLANTS[item].time])
	var bosses := get_node_or_null("Bosses")
	if bosses != null:
		lines.append("\n首领 · 小地图红菱形；预警圈锁定后可走出躲避。")
		for id: String in Maps.IDS:
			lines.append("%s：%s" % [Catalog.REGIONS[id].name, bosses.summary(id)])
	if buildings != null:
		lines.append("\n\n大型建筑 · 绿光入口自动增益，紫光石碑按 E 缔结风险契约。各持续60秒，同类替换。\n" + buildings.status_text())
		for id: String in Maps.IDS:
			lines.append("\n" + Catalog.REGIONS[id].name + "：" + buildings.summary(id))
	return "\n".join(lines)
