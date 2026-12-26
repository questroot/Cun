extends Control
signal sound_requested(kind: String)
## Self-contained action prototype; never writes the spirit game's save.
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Tools = preload("res://scripts/scenes/exploration_tools.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const HeroShadow = preload("res://scripts/scenes/fudi_hero_shadow.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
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
const ARENA := Rect2(16, 88, 1248, 560)
const WORLD_ZOOM := 0.8
const VIEW_SIZE := ARENA.size / WORLD_ZOOM
const SPEED := 260.0
const MOVE_STEP := 12.0
const MAX_MANA := 100.0
const MANA_RECOVERY := 4.0
const PROJECTILE_LIFETIME := 0.85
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
	"j": {"damage": 26, "cooldown": 0.32, "radius": 112.0, "name": "斩击", "mana": 0, "force": 3.5, "sound": "slash"},
	"k": {"damage": 20, "cooldown": 0.85, "radius": 0.0, "name": "灵弹", "mana": 8, "force": 2.0, "sound": "cast"},
	"l": {"damage": 42, "cooldown": 3.5, "radius": 180.0, "name": "震荡", "mana": 16, "force": 5.0, "sound": "slam"},
	"u": {"damage": 32, "cooldown": 1.8, "radius": 144.0, "name": "回旋斩", "mana": 10, "force": 4.0, "sound": "slash"},
	"i": {"damage": 36, "cooldown": 2.4, "radius": 0.0, "name": "穿云箭", "mana": 12, "force": 3.0, "sound": "cast"},
	"o": {"damage": 56, "cooldown": 5.0, "radius": 130.0, "name": "引雷诀", "mana": 24, "force": 5.5, "sound": "slam"},
	"p": {"damage": 108, "cooldown": 8.0, "radius": 150.0, "name": "万影化龙", "mana": 32, "force": 7.5, "sound": "slam"},
}
const ATTACK_KEYS := {KEY_J: "j", KEY_K: "k", KEY_L: "l", KEY_U: "u", KEY_I: "i", KEY_O: "o", KEY_P: "p"}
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
var slash_queued := false
var queued_slash_aim := Vector2.ZERO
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
var rewards := Rewards.new()
var gate_vfx := GateVFX.new()
var mailbox := Mailbox.new()
var model: Hero
var tools: Tools
var status: Label
var bag: Label
var skills: Label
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
var camera_origin := Vector2.ZERO
var camera_offset := Vector2.ZERO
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
var persistence: Node
var story: Node
var main_quest: Node
var martial_arts: MartialArts
var restart_confirm: ConfirmationDialog
var hard_mode_check: CheckBox
var unsaved_confirm: ConfirmationDialog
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
	var result := {"location":Catalog.REGIONS[region].name,"controls":"WASD移动，E附近交互，M地图，B行囊，V学武，" + skills.text,"world_view":{"x":ARENA.position.x,"y":ARENA.position.y,"width":ARENA.size.x,"height":ARENA.size.y}}
	if _paused() or finished:
		result["world_occluded"] = true
		return result
	var targets: Array = []
	if region == "grove": _visible_target(targets, arena.MONUMENT, "演武碑", "arena", 48)
	if charms.mirror_left > 0: _visible_target(targets, charms.mirror_foot, "镜影", "mirror", 32)
	companion.describe(targets)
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
		var named := Loot.ITEMS.has(pickup.item) or player_foot.distance_to(pickup.position) < 145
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

func _enter_tree() -> void:
	if GameManager.has_meta("fudi_hard_mode"):
		hard_mode = GameManager.get_meta("fudi_hard_mode")
		GameManager.remove_meta("fudi_hard_mode")

func _ready() -> void:
	add_to_group("cun_play_visible")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	DisplayServer.window_set_title("福地")
	loot_rng.randomize()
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
	tools.modal_blocker = func() -> bool: return arena.busy() or interiors.active or camp_games.visible or menu.visible or get_meta("audio_settings_open", false) or get_meta("fudi_gm_open", false) or dialogue.visible or journal.visible or outcome.visible or (equipment != null and equipment.is_open())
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
	persistence = Save.new()
	persistence.name = "ExpeditionSave"
	add_child(persistence)
	world_canvas.draw.connect(equipment.effects.draw_ailments)
	world_canvas.draw.connect(enemy_feedback.draw.bind(world_canvas))

func current_guards() -> Array:
	var enemies: Array = states[region].enemies
	if world_events.elite_here(): enemies = enemies + [world_events.elite]
	return enemies if routes.ambushers.is_empty() else enemies + routes.ambushers

func combat_targets() -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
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

# Only direct attacks hit pottery. Auto-aim, enemy counts and loot still use combat_targets().
func _attack_targets() -> Array[Dictionary]:
	var targets := combat_targets()
	targets.append_array(pots.targets)
	return targets

func _create_region(id: String) -> Dictionary:
	var pickups: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + Maps.IDS.find(id) * 79
	var extent: Vector2 = Maps.MAPS[id].size
	for item: String in Catalog.REGIONS[id].resources:
		for n in range(int(Catalog.REGIONS[id].resources[item])):
			var point := _free_point(id, rng, pickups)
			pickups.append({"item": item, "position": point})
	var enemies: Array[Dictionary] = []
	for n in range(int(Catalog.REGIONS[id].enemies)):
		var point := _free_point(id, rng, enemies)
		var kind: String = Guards.STONES[n] if n < 3 else Guards.LOCAL[id][n - 3]
		enemies.append(Guards.create(point, kind))
	return {"pickups": pickups, "enemies": enemies, "visited": [false, false, false], "rested": false, "broken_pots": 0, "foot": Maps.MAPS[id].spawn * extent}

func _free_point(id: String, rng: RandomNumberGenerator, occupied: Array) -> Vector2:
	var extent: Vector2 = Maps.MAPS[id].size
	for attempt in range(3000):
		var point := Vector2(rng.randf_range(130, extent.x - 130), rng.randf_range(160, extent.y - 130))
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

func _build_hud() -> void:
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_stylebox_override("normal", UI.hud_panel(Color("#102129ef")))
	tip.hide()
	world_view.add_child(tip)
	var header := PanelContainer.new()
	header.position = Vector2(16, 12)
	header.size = Vector2(1248, 64)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := UI.panel(Color("#142d32"))
	skin.set_content_margin_all(0)
	header.add_theme_stylebox_override("panel", skin)
	add_child(header)
	status = UI.label("", 22, Color("#f4daa0"))
	status.position = Vector2(34, 18)
	add_child(status)
	bag = UI.label("", 13, Color("#9eb8b0"))
	bag.position = Vector2(34, 49)
	bag.size.x = 280
	bag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(bag)
	health_label = UI.label("", 16)
	health_label.position = Vector2(330, 22)
	add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(330, 51)
	health_bar.show_percentage = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#29423f")
	track.set_corner_radius_all(4)
	health_bar.add_theme_stylebox_override("background", track)
	health_bar.add_theme_stylebox_override("fill", track.duplicate())
	add_child(health_bar)
	health_bar.size = Vector2(116, 7)
	mana_label = UI.label("", 16, Color("#96cdef"))
	mana_label.position = Vector2(458, 22)
	add_child(mana_label)
	mana_bar = health_bar.duplicate()
	mana_bar.position.x = 458
	var mana_fill: StyleBoxFlat = track.duplicate()
	mana_fill.bg_color = Color("#72bcec")
	mana_bar.add_theme_stylebox_override("fill", mana_fill)
	add_child(mana_bar)
	mana_bar.size = health_bar.size
	var x := 584.0
	for resource: String in Catalog.SUPPLY_LABELS:
		var button := UI.button("", func() -> void: supplies.use_quick(resource))
		style_hud_button(button)
		button.custom_minimum_size.x = 98
		button.position = Vector2(x, 25)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = "使用一份%s补给（优先使用恢复量较少的）" % Catalog.SUPPLY_LABELS[resource]
		add_child(button)
		potion_buttons[resource] = button
		x += 104
	hud_actions = HBoxContainer.new()
	hud_actions.position = Vector2(800, 25)
	hud_actions.add_theme_constant_override("separation", 8)
	add_child(hud_actions)
	menu_button = UI.button("菜单 Esc", toggle_menu)
	style_hud_button(menu_button)
	hud_actions.add_child(menu_button)
	skills = UI.label("", 16, Color("#b5d9d1"))
	skills.position = Vector2(28, 674)
	add_child(skills)
	add_child(minimap)
	hint = UI.label("", 16, Color("#e5d49e"))
	hint.position = Vector2(830, 674)
	hint.size = Vector2(420, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(hint)
	if arena.active: return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var modal_shade := ColorRect.new()
	modal_shade.color = Color(0.01, 0.03, 0.04, 0.65)
	modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(modal_shade)
	outcome = PanelContainer.new()
	outcome.position = Vector2(360, 210)
	outcome.size = Vector2(560, 300)
	outcome.add_theme_stylebox_override("panel", UI.panel(Color("#142b38")))
	layer.add_child(outcome)
	var end_layout := VBoxContainer.new()
	end_layout.add_theme_constant_override("separation", 12)
	outcome.add_child(end_layout)
	result = UI.label("", 21, Color("#f4daa0"))
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_layout.add_child(result)
	continue_button = UI.button("继续自由探索", resume_exploration)
	end_layout.add_child(continue_button)
	recover_button = UI.button("重整再战 · 回到本区休息点", recover_from_defeat)
	end_layout.add_child(recover_button)
	end_layout.add_child(UI.button("重新开始一轮", request_restart))
	end_layout.add_child(UI.button("保存并返回游戏选择", leave_expedition))
	outcome.hide()
	dialogue = PanelContainer.new()
	dialogue.position = Vector2(210, 250)
	dialogue.size = Vector2(860, 280)
	dialogue.add_theme_stylebox_override("panel", UI.panel(Color("#142e35")))
	layer.add_child(dialogue)
	var talk_layout := VBoxContainer.new()
	talk_layout.add_theme_constant_override("separation", 18)
	dialogue.add_child(talk_layout)
	dialogue_text = UI.label("", 22, Color("#f0dfb5"))
	dialogue_text.custom_minimum_size = Vector2(810, 160)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talk_layout.add_child(dialogue_text)
	talk_layout.add_child(UI.button("收起记录  E / Esc", func() -> void: dialogue.hide()))
	play_button = UI.button("休息点小游戏   F", camp_games.open)
	var camp_row := HBoxContainer.new()
	talk_layout.add_child(camp_row)
	camp_row.add_child(play_button)
	companion.build(camp_row, dialogue_text)
	camp_row.hide()
	play_button.hide()
	dialogue.hidden.connect(camp_row.hide)
	dialogue.hidden.connect(companion.description.hide)
	dialogue.hidden.connect(play_button.hide)
	dialogue.hide()
	journal = PanelContainer.new()
	journal.position = Vector2(180, 100)
	journal.size = Vector2(920, 520)
	journal.add_theme_stylebox_override("panel", UI.panel())
	layer.add_child(journal)
	var book_layout := VBoxContainer.new()
	journal.add_child(book_layout)
	journal_text = RichTextLabel.new()
	journal_text.custom_minimum_size = Vector2(860, 420)
	journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_text.add_theme_font_size_override("normal_font_size", 20)
	book_layout.add_child(journal_text)
	book_layout.add_child(UI.button("继续探索  B / Esc", func() -> void: journal.hide()))
	journal.hide()
	menu = Control.new()
	menu.name = "ExplorationMenu"
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(menu)
	var menu_shade := ColorRect.new()
	menu_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_shade.color = Color(0.01, 0.03, 0.04, 0.65)
	menu.add_child(menu_shade)
	var menu_panel := PanelContainer.new()
	menu_panel.position = Vector2(850, 45)
	menu_panel.custom_minimum_size = Vector2(398, 460)
	menu_panel.add_theme_stylebox_override("panel", UI.panel())
	menu.add_child(menu_panel)
	var menu_layout := VBoxContainer.new()
	menu_layout.add_theme_constant_override("separation", 14)
	menu_panel.add_child(menu_layout)
	menu_layout.add_child(UI.label("探索菜单", 24, Color("#f4daa0")))
	menu_info = UI.label("", 16)
	menu_info.custom_minimum_size.x = 355
	menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_layout.add_child(menu_info)
	menu_actions = VBoxContainer.new()
	menu_actions.add_theme_constant_override("separation", 8)
	menu_layout.add_child(menu_actions)
	menu_actions.add_child(UI.button("继续探索  Esc", close_menu))
	menu_actions.add_child(UI.button("保存探索进度", func() -> void: persistence.save_now()))
	graphics_button = UI.button("画面性能：标准", func() -> void: set_smooth_graphics(not smooth_graphics))
	menu_actions.add_child(graphics_button)
	mouse_button = UI.button("鼠标辅助出招：关", func() -> void:
		mouse_combat = not mouse_combat
		mouse_button.text = "鼠标辅助出招：开 · 左键斩击 / 右键闪避" if mouse_combat else "鼠标辅助出招：关")
	menu_actions.add_child(mouse_button)
	menu_actions.add_child(UI.button("重新开始一轮…", request_restart))
	menu_layout.add_child(UI.label("WASD 移动 · 空格 闪避 · E 交互\nJ 连斩 · K 灵弹 · L 震荡\nV 学习武学 · U / I / O 施展新招\n1 / 2 快捷补给 · M 地图 · B 行囊 · C 装备", 15, Color("#9eb8b0")))
	menu.hide()
	restart_confirm = ConfirmationDialog.new()
	restart_confirm.title = "重新开始福地"
	restart_confirm.ok_button_text = "确认重新开始"
	restart_confirm.cancel_button_text = "保留进度"
	restart_confirm.confirmed.connect(restart)
	var restart_options := VBoxContainer.new()
	restart_options.alignment = BoxContainer.ALIGNMENT_CENTER
	restart_options.add_theme_constant_override("separation", 18)
	restart_confirm.add_child(restart_options)
	restart_options.add_child(UI.label("将清空当前福地的装备、武学、主线、委托和地图进度。\n确认重新开始？", 17))
	hard_mode_check = CheckBox.new()
	hard_mode_check.text = "开启险境试炼（天气陷阱 · 首领生命 ×1.25 · 异变箱与灵晶收益提升）"
	restart_options.add_child(hard_mode_check)
	add_child(restart_confirm)
	unsaved_confirm = ConfirmationDialog.new()
	unsaved_confirm.title = "福地进度未保存"
	unsaved_confirm.cancel_button_text = "留在福地"
	unsaved_confirm.canceled.connect(unsaved_confirm.hide)
	unsaved_confirm.confirmed.connect(func() -> void:
		unsaved_confirm.hide()
		finish_leaving(unsaved_action))
	add_child(unsaved_confirm)
	var update_shade := func() -> void: modal_shade.visible = outcome.visible or dialogue.visible or journal.visible
	for panel: Control in [outcome, dialogue, journal]:
		panel.visibility_changed.connect(update_shade)
	update_shade.call()

func style_hud_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(104, 36)
	button.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed"]:
		var skin: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
		skin.set_content_margin_all(8)
		button.add_theme_stylebox_override(state, skin)

func register_hud_action(button: Button) -> void:
	button.reparent(hud_actions, false)
	style_hud_button(button)
	button.custom_minimum_size.x = 104
	button.size = button.custom_minimum_size
	hud_actions.move_child(menu_button, -1)

func configure_exploration_actions(bar: HBoxContainer) -> void:
	var map_button := bar.get_child(0) as Button
	var exit_button := bar.get_child(1) as Button
	register_hud_action(map_button)
	register_menu_action(exit_button)
	menu_exit = exit_button
	bar.hide()
	var journal_button := UI.button("行囊 B", func() -> void:
		if not _paused() and not finished:
			open_journal())
	hud_actions.add_child(journal_button)
	style_hud_button(journal_button)
	hud_actions.move_child(menu_button, -1)

func register_menu_action(button: Button) -> void:
	var actions := button.pressed.get_connections()
	for action: Dictionary in actions:
		button.pressed.disconnect(action.callable)
	button.pressed.connect(func() -> void:
		if persistence != null and persistence.blocked and button == menu_exit:
			leave_expedition()
			return
		close_menu()
		for action: Dictionary in actions:
			action.callable.call())
	button.reparent(menu_actions, false)
	button.custom_minimum_size.x = 0
	button.size.x = 0
	if menu_exit != null:
		menu_actions.move_child(button, menu_exit.get_index())

func set_smooth_graphics(enabled: bool) -> void:
	smooth_graphics = enabled
	graphics_button.text = "画面性能：流畅" if enabled else "画面性能：标准"
	world_canvas.queue_redraw()

func toggle_menu() -> void:
	if menu.visible:
		close_menu()
	elif not _paused() and not finished:
		menu_info.text = "%s · %s\n守卫剩余 %d · 见闻 %d / %d\n行囊 %d 份 · 坐标 %d, %d" % [Maps.MAPS[region].npc, Maps.MAPS[region].chapter, states[region].enemies.size(), _visited_total(), Maps.site_total(), _inventory_total(), int(player_foot.x), int(player_foot.y)]
		menu.show()
		if persistence != null:
			persistence.save_now()
		model.update_movement(Vector2.ZERO, 0)

func close_menu() -> void:
	if persistence != null and persistence.blocked: return
	menu.hide()
	menu_button.release_focus()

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
	return id in Maps.INNER_RING or id == region or fog.memory.has(id)

func enter_region(id: String, via_gate: bool = false) -> void:
	if not states.has(id) or finished:
		return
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
	charms.mirror_left = 0
	if routes.is_inside_tree():
		routes.enter_region()
		field_events.enter_region()
		companion.enter_region()
		world_events.enter_region()
	world_canvas.size = Maps.MAPS[id].size
	Landscape.set_ground(ground, id)
	get_node("Weather").reset_tracks()
	fog.outside(self)
	minimap.set_region()
	model.position = player_foot
	model.reset_strike()
	model.update_movement(Vector2.ZERO, 0)
	rewards.clear(model)
	projectiles.clear()
	effects.clear()
	_clear_combo()
	enemy_feedback.clear()
	pots.enter_region(id, states[id].broken_pots, chests.regions[id] if chests != null else [])
	gate_vfx.reset()
	player_ailments.clear()
	mailbox.enter_region(self)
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
	get_node("Chests").reset_region_active(region)
	mailbox.burn_left = 0.0
	health = 60
	mana = MAX_MANA
	hurt_timer = 2.0
	finished = false
	outcome.hide()
	player_foot = Maps.MAPS[region].spawn * Maps.MAPS[region].size
	enter_region(region)

func _unhandled_input(event: InputEvent) -> void:
	if mouse_combat and event is InputEventMouseButton and event.pressed:
		if finished or _paused() or not world_view.get_global_rect().has_point(event.position): return
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				var aim: Vector2 = event.position - world_to_screen(player_foot)
				_request_attack("j", aim.normalized())
			MOUSE_BUTTON_RIGHT: _dodge()
			_: return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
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
			if key == KEY_V:
				book.select_page(martial_arts.get_index())
			open_journal()
			get_viewport().set_input_as_handled()
		elif key == KEY_F and not _paused() and player_foot.distance_to(Maps.MAPS[region].spawn * Maps.MAPS[region].size) < 95:
			camp_games.open()
			get_viewport().set_input_as_handled()
		elif key == KEY_E:
			interact()
			get_viewport().set_input_as_handled()
		elif key == KEY_SPACE and not _paused():
			_dodge()
			get_viewport().set_input_as_handled()
		elif key in [KEY_1, KEY_2] and not _paused():
			supplies.use_quick("health" if key == KEY_1 else "mana")
			get_viewport().set_input_as_handled()
		if ATTACK_KEYS.has(key):
			var kind: String = ATTACK_KEYS[key]
			if cooldowns.has(kind):
				_request_attack(kind)
			elif not _paused():
				book.select_page(martial_arts.get_index())
				open_journal()
			get_viewport().set_input_as_handled()

func _request_attack(kind: String, aim := Vector2.ZERO) -> void:
	if kind == "j" and not _paused() and not _casting():
		if aim != Vector2.ZERO and dodge_age >= Hero.DODGE_DURATION:
			facing = aim
		var delay := maxf(cooldowns.j, Hero.DODGE_DURATION - dodge_age)
		if delay > 0.0 and delay <= SLASH_BUFFER:
			slash_queued = true
			queued_slash_aim = aim
	attack(kind)

func _clear_combo() -> void:
	counter_left = 0.0
	slash_chain_left = 0.0
	slash_queued = false
	dodge_age = DODGE_COOLDOWN
	dodge_trail.clear()
	dodge_success = false

func _casting() -> bool:
	return not effects.is_empty() and effects[-1].life > PixelVFX.LIFETIME

func _movement_direction() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()

func dodge_cooldown() -> float:
	return DODGE_COOLDOWN - (0.18 if charms.has("post") else 0.0)

func _dodge() -> void:
	if dodge_age < dodge_cooldown() or _casting(): return
	if charms.has("archive"):
		charms.mirror_left = 2.0
		charms.mirror_foot = player_foot
	_finish_hint(Hint.EVADE)
	var direction := _movement_direction()
	if direction != Vector2.ZERO: facing = direction
	slash_queued = false
	dodge_age = 0.0
	dodge_success = false
	model.strike("dodge", facing, 0)
	dodge_trail.assign([{"point": player_foot, "frame": model.frame, "age": 0.0}])
	sound_requested.emit("slash")

func _aim_direction(max_range: float, half_angle_deg: float) -> Vector2:
	var candidates: Array[Vector2] = []
	var best_angle := INF
	var cone := deg_to_rad(half_angle_deg)
	var bosses := get_node("Bosses")
	for target: Dictionary in combat_targets():
		if target.hp <= 0: continue
		var offset: Vector2 = target.position - player_foot
		var distance := offset.length()
		if distance == 0 or distance > max_range: continue
		var angle := absf(facing.angle_to(offset))
		if angle > cone or not bosses.visible_path(player_foot, target.position): continue
		best_angle = minf(best_angle, angle)
		candidates.append(offset)
	# Compare against the smallest angle, so a chain of near ties cannot steer the shot away.
	var nearest := INF
	var aim := facing
	for offset in candidates:
		if absf(facing.angle_to(offset)) > best_angle + deg_to_rad(1.0): continue
		if offset.length_squared() < nearest:
			nearest = offset.length_squared()
			aim = offset.normalized()
	return facing if aim.is_equal_approx(facing) else aim

func attack(kind: String) -> bool:
	if not cooldowns.has(kind) or finished or _paused() or float(cooldowns[kind]) > 0:
		return false
	if dodge_age < Hero.DODGE_DURATION or _casting():
		return false
	var config: Dictionary = ATTACKS[kind]
	if mana < config.mana:
		return false
	slash_queued = false
	mana -= config.mana
	if kind not in ["i", "o", "p"]: sound_requested.emit(config.sound)
	cooldowns[kind] = config.cooldown * (equipment.effects.cooldown_scale() if equipment != null else 1.0)
	if buildings != null:
		cooldowns[kind] *= buildings.multiplier("cooldown")
	cooldowns[kind] *= supplies.multiplier("cooldown")
	var radius := float(config.radius)
	var weapon := ""
	if equipment != null:
		radius = equipment.effects.attack_radius(kind, radius)
		weapon = equipment.effects.weapon()
	var art: String
	var point := player_foot
	var windup := 0.0
	if kind == "k":
		var prism := weapon == "w03-prism-saber"
		art = "attack-cast-prism" if prism else "attack-cast"
		var bolt_art := "attack-bolt-prism" if prism else "attack-bolt"
		var origin := player_foot - Vector2(0, 30)
		var aim := _aim_direction(500.0, 18.0)
		var angles: Array = [-0.18, 0.0, 0.18] if prism else [0.0]
		for angle: float in angles:
			projectiles.append({"position": origin + aim * 30, "velocity": aim.rotated(angle) * 620,
				"life": PROJECTILE_LIFETIME, "fx": bolt_art})
	elif kind == "i":
		art = "attack-arrow"
		windup = Hero.FRAME_ENDS.i[1]
	elif kind == "p":
		art = "ink-dragon"
		windup = Hero.FRAME_ENDS.p[4]
		sound_requested.emit("cast")
	elif kind == "o":
		art = "attack-thunder"
		windup = Hero.FRAME_ENDS.o[2]
		point = player_foot + facing * 240.0
		var nearest := 420.0
		for enemy: Dictionary in combat_targets():
			var offset: Vector2 = enemy.position - player_foot
			if offset.dot(facing) >= 0.0 and offset.length() < nearest:
				point = enemy.position
				nearest = offset.length()
	else:
		var impact := "impact-enemy"
		if kind == "l":
			art = "attack-quake-crag" if weapon == "w06-falling-crag" else "attack-quake"
			impact = "impact-quake"
		elif kind == "u":
			art = "attack-spin"
		else:
			art = _slash_art(weapon)
		for enemy: Dictionary in _attack_targets():
			var offset: Vector2 = enemy.position - player_foot
			if offset.length() <= radius and (kind != "j" or offset.length() < 25 or offset.normalized().dot(facing) >= 0.15):
				if enemy.has("skill_index") and not get_node("Bosses").visible_path(player_foot, enemy.position): continue
				_damage(enemy, int(config.damage), kind, Vector2.ZERO, impact)
	model.strike(kind, facing, slash_step)
	effects.append({"position": point, "radius": radius, "life": PixelVFX.LIFETIME + windup, "kind": kind, "facing": facing, "fx": art, "combo": slash_step})
	if equipment != null:
		equipment.effects.after_attack(kind, radius, windup)
	_remove_dead()
	_refresh_ui()
	world_canvas.queue_redraw()
	return true

func _slash_art(weapon: String) -> String:
	slash_step = (slash_step + 1) % UNARMED_SLASHES.size() if slash_chain_left > 0.0 else 0
	slash_chain_left = SLASH_CHAIN_WINDOW
	if weapon != "":
		return "player-" + weapon.get_slice("-", 0)
	return UNARMED_SLASHES[slash_step]

# Choose the bite point on the thrust frame. The remaining flight never homes.
func _launch_dragon(effect: Dictionary) -> void:
	var bosses := get_node("Bosses")
	var aim: Vector2 = effect.facing
	var nearest := 520.0
	effect.origin = player_foot
	effect.position = player_foot
	for enemy: Dictionary in combat_targets():
		var offset: Vector2 = enemy.position - player_foot
		if offset.length() >= nearest or offset.dot(aim) < 0: continue
		if not bosses.visible_path(player_foot, enemy.position): continue
		effect.position = enemy.position
		nearest = offset.length()
	if nearest == 520.0:
		for i in range(1, 21):
			var point := player_foot + aim * (16 * i)
			if not arena.active and not Maps.walkable(region, point, 0): break
			effect.position = point
	elif nearest > 0:
		effect.facing = player_foot.direction_to(effect.position)
	sound_requested.emit("slash")

func _release_spell(effect: Dictionary) -> void:
	sound_requested.emit(ATTACKS[effect.kind].sound)
	if effect.kind == "i":
		effect.position = player_foot
		effect.facing = _aim_direction(700.0, 18.0)
		var angles: Array = [0.0, -0.10, 0.10] if equipment.effects.weapon() == "w03-prism-saber" else [0.0]
		for angle: float in angles:
			projectiles.append({"position": player_foot - Vector2(0, 30), "velocity": effect.facing.rotated(angle) * 920.0,
				"damage": ATTACKS.i.damage if angle == 0 else ceili(ATTACKS.i.damage * 0.5),
				"life": PROJECTILE_LIFETIME, "fx": effect.fx, "pierced": []})
	elif effect.kind == "p":
		var bosses := get_node("Bosses")
		for enemy: Dictionary in _attack_targets():
			if effect.position.distance_to(enemy.position) > effect.radius: continue
			if not bosses.visible_path(effect.position, enemy.position): continue
			_damage(enemy, ATTACKS.p.damage, "p", effect.facing, "impact-quake")
		_remove_dead()
	else:
		if equipment.effects.weapon() == "w06-falling-crag":
			equipment.effects.queue_quake(effect.position, 110.0, 14)
		var primary: Dictionary = {}
		var nearest: float = INF
		for enemy: Dictionary in _attack_targets():
			var distance: float = effect.position.distance_to(enemy.position)
			if distance > effect.radius: continue
			if not enemy.has("pot_bit") and enemy.hp > 0 and distance < nearest:
				primary = enemy
				nearest = distance
			_damage(enemy, ATTACKS.o.damage, "o", Vector2.DOWN, "impact-bolt")
		if not primary.is_empty(): equipment.effects.chain_lightning(primary)
		_remove_dead()

func _damage(enemy: Dictionary, amount: int, kind: String = "", direction: Vector2 = Vector2.ZERO, impact: String = "impact-enemy") -> void:
	if enemy.has("pot_bit"):
		if kind in ["k", "i"] or get_node("Bosses").visible_path(player_foot, enemy.position):
			pots.smash(self, enemy, direction)
		return
	if int(enemy.hp) <= 0:
		return
	if equipment != null:
		amount += int(equipment.bonuses().attack)
		amount = equipment.effects.direct_damage(enemy, amount, kind)
	amount = ceili(amount * (1.0 if arena.active else buildings.multiplier("attack")) * supplies.multiplier("attack"))
	var counter := counter_left > 0.0 and kind in ["j", "u"]
	if counter:
		counter_left = 0.0
		cooldowns.j = 0.0
		amount = ceili(amount * COUNTER_SCALE)
		equipment.effects.pulse(enemy.position, "看破反击", Color("#ffdb78"))
	if kind in ["k", "i"] and charms.has("ruins"):
		amount = ceili(amount * 1.12)
	if kind != "" and enemy.get("stagger_left", 0.0) > 0:
		amount = ceili(amount * 1.5 * (1.15 if charms.has("quarry") else 1.0))
	var hp_before: int = enemy.hp
	_apply_enemy_damage(enemy, amount, "", direction, impact)
	var direct: int = hp_before - enemy.hp
	if kind != "":
		var broke := false
		if enemy.has("poise") and Bosses.POISE_DAMAGE.has(kind):
			var loss: int = Bosses.POISE_DAMAGE[kind]
			if kind in ["l", "o"] and charms.has("quarry"): loss = ceili(loss * 1.3)
			broke = get_node("Bosses").damage_poise(enemy, loss + (30 if counter else 0))
		if counter and not broke and enemy.hp > 0: companion.hammer(enemy)
		var strength: float = ATTACKS[kind].force
		if counter: strength += 3.0
		if kind == "j": strength += [0.0, 0.6, 2.0][slash_step]
		if enemy.has("skill_index"):
			strength += 0.5
		var contact: Vector2 = enemy.position - Vector2(0, 12 if kind == "l" else 68 if enemy.has("skill_index") else 34)
		enemy_feedback.strike(contact, Vector2.DOWN if kind == "l" else enemy.hit_direction, strength, kind in ["k", "o"], kind == "j" and slash_step == 2)
		enemy.flash += enemy_feedback.hitstop
	sound_requested.emit("hit")
	if equipment != null:
		equipment.effects.after_hit(enemy, kind, hp_before, direct)

func _apply_enemy_damage(enemy: Dictionary, amount: int, ailment: String = "", direction: Vector2 = Vector2.ZERO, impact: String = "impact-enemy") -> void:
	if enemy.has("affix"): amount = world_events.absorb_hit(amount)
	var before := int(enemy.hp)
	enemy.hp = maxi(0, before - amount)
	if enemy.has("skill_index") and enemy.hp < before:
		get_node("Bosses").record_hit(enemy, before)
	enemy.flash = EnemyFeedback.HIT_FLASH
	if direction == Vector2.ZERO:
		direction = player_foot.direction_to(enemy.position)
	enemy["hit_direction"] = facing if direction == Vector2.ZERO else direction
	enemy_feedback.record(enemy, enemy.hit_direction, ailment, impact, before - enemy.hp)

func take_enemy_hit(amount: int, ailment: String = "", direction: Vector2 = Vector2.ZERO) -> int:
	if hurt_timer > 0:
		return 0
	if dodge_age < DODGE_SAFE + (0.03 if charms.has("causeway") else 0.0):
		if not dodge_success:
			dodge_success = true
			mana = minf(MAX_MANA, mana + COUNTER_MANA + (10 if charms.has("refuge") else 0))
			counter_left = 2.0 if charms.has("refuge") else COUNTER_WINDOW
			sound_requested.emit("evade_counter")
		return 0
	var damage := incoming_damage(amount)
	hurt_timer = 1.0
	if damage > 0:
		if direction == Vector2.ZERO:
			direction = -facing
		enemy_feedback.strike(player_foot - Vector2(0, 53), direction, 4.5)
		enemy_feedback.splatter(player_foot, direction, 53.0, damage >= 20)
		player_hit_angle = direction.angle()
		player_hit_left = PLAYER_HIT_DURATION
		model.modulate = Color("#ff9c8c")
		status_canvas.queue_redraw()
		if ailment != "":
			show_player_ailment(ailment, 0.96)
		lose_health(damage)
	return damage

func lose_health(damage: int) -> void:
	_finish_hint(Hint.EVADE)
	enemy_feedback.damage_number(player_foot, 105, mini(health, damage), EnemyFeedback.NumberStyle.HURT)
	health = maxi(0, health - damage)
	if health > 0 or inventory.get("spirit_talisman", 0) == 0: return
	inventory.spirit_talisman -= 1
	health = 45
	hurt_timer = 2.0
	mailbox.burn_left = 0.0
	player_ailments.clear()
	equipment.effects.pulse(player_foot, "替身符护身 · 生命 45", Color("#ffe09b"), "status-shield")
	sound_requested.emit("talisman_break")
	persistence.request_save()
	_refresh_ui()

func show_player_ailment(key: String, duration: float) -> void:
	if player_ailments.has(key):
		var current: Dictionary = player_ailments[key]
		duration = maxf(duration, current.duration - current.age)
	player_ailments[key] = {"age": 0.0, "duration": duration}
	status_canvas.queue_redraw()

func _draw_player_feedback() -> void:
	if counter_left > 0:
		status_canvas.draw_set_transform(player_foot, 0.0, Vector2(1, 0.38))
		status_canvas.draw_arc(Vector2.ZERO, 37, 0, TAU, 40, Color("#ffe394"), 3.0)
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
	rewards.draw_meteors(status_canvas, player_foot)
	enemy_feedback.draw_numbers(status_canvas, visible_world(), fog)

func incoming_damage(amount: int) -> int:
	if buildings != null:
		amount = maxi(1, ceili(amount * buildings.multiplier("incoming")))
	return supplies.absorb(equipment.effects.incoming_damage(amount))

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
	var point := origin
	for offset: Vector2 in [Vector2(-64, 0), Vector2(64, 0), Vector2(0, 64), Vector2(0, -64)]:
		if Maps.walkable(id, origin + offset, 28):
			point = origin + offset
			break
	var pickup := {"item": item, "position": point}
	pickup[source] = true
	states[id].pickups.append(pickup)

func _collect_nearby() -> void:
	var pickups: Array = states[region].pickups
	var rare := PackedStringArray()
	for i in range(pickups.size() - 1, -1, -1):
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
	if hints_seen & flag: return
	hints_seen |= flag
	if flag == Hint.EVADE: evade_hint_left = 5.0
	tip.hide()
	persistence.request_save()

func _draw_gear_hint() -> void:
	if not gear_hint: return
	var button := equipment.entry_button
	var gold := Color("#ffdb82")
	gold.a = 0.65 + 0.35 * sin(hint_age * 3.0)
	button.draw_rect(Rect2(Vector2.ZERO, button.size).grow(2), gold, false, 3)

func _tick_hints(delta: float) -> void:
	hint_age += delta
	if region == "grove" and not hints_seen & Hint.STOVE: stove_wait += delta
	if gear_hint: equipment.entry_button.queue_redraw()
	evade_hint_left = maxf(0.0, evade_hint_left - delta)
	var center := Vector2(ARENA.size.x / 2, ARENA.size.y - 34)
	if evade_hint_left > 0:
		tip.text = "空格闪身避击可触发看破反击，回复法力并强化斩击"
	elif not hints_seen & Hint.STOVE and region == "grove" and stove_wait >= 20:
		tip.text = "旧灶台按 E，选「接取主线」"
		var stove := world_to_screen(Maps.site_position("grove", 0)) - ARENA.position
		center = (stove - Vector2(0, 110)).clamp(Vector2(144, 32), ARENA.size - Vector2(144, 32))
	elif not hints_seen & Hint.ARTS and hint_age < 7 and MartialArts.points(_visited_total(), cooldowns.size()) > 0:
		tip.text = "已有武学点，按 V 学习新招"
	else:
		tip.hide()
		return
	tip.reset_size()
	tip.position = (center - tip.size * 0.5).round()
	tip.show()

func _process(delta: float) -> void:
	if _paused():
		tip.hide()
		slash_queued = false
		model.update_movement(Vector2.ZERO, 0)
		return
	var visual_delta := delta
	if enemy_feedback.kick_left > 0.0 or not enemy_feedback.bursts.is_empty() or not enemy_feedback.splatters.is_empty() or not enemy_feedback.numbers.is_empty() or not pots.breaks.is_empty():
		visual_delta = enemy_feedback.tick(delta)
		pots.tick(visual_delta)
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
	charms.mirror_left = maxf(0, charms.mirror_left - delta)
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
	if dodging:
		# Integrate an ease-out over the exact portion of the dash in this frame.
		var start := 1.0 - dodge_age / Hero.DODGE_DURATION
		var end := maxf(0, start - delta / Hero.DODGE_DURATION)
		player_foot = move_world(player_foot, facing * DODGE_DISTANCE * (1.24 if charms.has("causeway") else 1.0) * (start * start - end * end))
	else:
		var single_axis := absf(direction.x) == 1.0 or absf(direction.y) == 1.0
		player_foot = move_world(player_foot, direction * move_speed * movement_scale * minf(delta, 0.1), single_axis)
		if previous != player_foot:
			get_node("Weather").walk(previous, player_foot)
	dodge_age = minf(DODGE_COOLDOWN, dodge_age + delta)
	if direction != Vector2.ZERO and dodge_age >= Hero.DODGE_DURATION:
		facing = direction
	var map: Dictionary = Maps.MAPS[region]
	gate_vfx.tick(delta, map.exits, map.size, player_foot)
	model.position = player_foot
	if dodging:
		model.update_movement(player_foot - previous, delta)
		if dodge_age < Hero.DODGE_DURATION and player_foot.distance_to(dodge_trail[-1].point) >= 34:
			dodge_trail.append({"point": player_foot, "frame": model.frame, "age": dodge_age})
	elif enemy_feedback.hitstop == 0.0:
		model.update_movement(player_foot - previous, visual_delta)
	hurt_timer = maxf(0, hurt_timer - delta)
	for key: String in cooldowns:
		cooldowns[key] = maxf(0, float(cooldowns[key]) - delta)
	if not arena.active:
		routes.tick(delta)
		field_events.tick(delta)
		if finished: return
		guards.tick(minf(delta, 0.1))
		if finished: return
		world_events.tick(delta)
		if health <= 0:
			_end_round(false)
			return
		companion.tick(delta)
	_tick_projectiles(delta)
	for i in range(effects.size() - 1, -1, -1):
		var effect := effects[i]
		var casting: bool = effect.life > PixelVFX.LIFETIME
		effect.life -= visual_delta
		if effect.kind == "p" and not effect.has("origin") and effect.life <= PixelVFX.LIFETIME + PlayerVFX.FLIGHT:
			_launch_dragon(effect)
		if casting and effect.life <= PixelVFX.LIFETIME:
			_release_spell(effect)
		if effect.life <= 0:
			effects.remove_at(i)
	if not arena.active:
		_collect_nearby()
		mailbox.tick(self, delta)
	if health <= 0:
		_end_round(false)
	if slash_queued and cooldowns.j == 0 and dodge_age >= Hero.DODGE_DURATION:
		if queued_slash_aim != Vector2.ZERO: facing = queued_slash_aim
		attack("j")
	_refresh_ui()
	_update_camera(delta)
	if not finished: _tick_hints(delta)
	rewards.tick(model, world_to_screen(player_foot) - ARENA.position, visual_delta)
	world_canvas.queue_redraw()

func _tick_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var shot: Dictionary = projectiles[i]
		var start: Vector2 = shot.position
		shot.position += shot.velocity * minf(delta, shot.life)
		shot.life -= delta
		# Sweep the whole segment so fast shots cannot cross an obstacle between frames.
		var blocked := false
		for sample in range(1, maxi(1, ceili(start.distance_to(shot.position) / 12.0)) + 1):
			var count := maxi(1, ceili(start.distance_to(shot.position) / 12.0))
			if not arena.active and not Maps.walkable(region, start.lerp(shot.position, float(sample) / count), 0):
				shot.position = start.lerp(shot.position, float(sample - 1) / count)
				blocked = true
				break
		var hit: Dictionary = {}
		var nearest := INF
		for enemy: Dictionary in _attack_targets():
			var center: Vector2 = enemy.position - Vector2(0, float(enemy.get("hit_height", 30)))
			var closest := Geometry2D.get_closest_point_to_segment(center, start, shot.position)
			if int(enemy.hp) <= 0 or center.distance_to(closest) > float(enemy.get("hit_radius", 28)): continue
			if shot.fx == "attack-arrow":
				if enemy not in shot.pierced:
					shot.pierced.append(enemy)
					_damage(enemy, shot.damage, "i", shot.velocity.normalized())
			elif start.distance_to(closest) < nearest:
				hit = enemy
				nearest = start.distance_to(closest)
		if not hit.is_empty():
			var impact := "impact-bolt-prism" if shot.fx == "attack-bolt-prism" else "impact-bolt"
			_damage(hit, int(ATTACKS.k.damage), "k", shot.velocity.normalized(), impact)
			shot.life = 0.0
		if blocked or float(shot.life) <= 0 or (not arena.active and not Maps.walkable(region, shot.position, 0)):
			projectiles.remove_at(i)
	_remove_dead()

func _end_round(won: bool, restoring: bool = false) -> void:
	tip.hide()
	_clear_combo()
	model.reset_strike()
	sound_requested.emit("victory" if won else "defeat")
	finished = true
	gate_boost_left = 0.0
	if won:
		result.text = _victory_report()
	else:
		if not restoring: injuries += 1
		result.text = "重伤撤回 · 重整消耗 %d 灵晶\n恢复 60 生命、全部法力，获得 2 秒保护\n本区存活首领与未完成的守卫战重置" % mini(2, inventory.crystal)
	continue_button.visible = won
	recover_button.visible = not won
	_refresh_ui()
	outcome.show()
	if persistence != null: persistence.request_save()

func _victory_report() -> String:
	var seconds := floori(get_node("Weather").elapsed)
	var events: Dictionary = field_events.state
	var completed := routes.state.values().count(3)
	completed += int(events.runes == 4) + int(events.rescue == 2) + int(events.fires == 0) + int(events.braziers == 7)
	for id: String in Interiors.STEPS:
		if interiors.state[id] == Interiors.STEPS[id].size(): completed += 1
	var broken := 0
	for state: Dictionary in states.values():
		var mask: int = state.broken_pots
		while mask:
			broken += 1
			mask &= mask - 1
	# Worn pieces stay in inventory. Only dismantling and fusion donors reduce the total.
	var gear := consumed_gear
	for item: String in inventory:
		if Loot.ITEMS.has(item): gear += inventory[item]
	return "十域已肃清 · %s\n探索 %02d:%02d:%02d  ·  重伤 %d 次  ·  主线 %d / 30\n地方玩法 %d / 10  ·  打碎陶罐 %d  ·  收集装备 %d" % [
		"险境试炼" if hard_mode else "战斗目标完成", seconds / 3600, seconds / 60 % 60, seconds % 60,
		injuries, clampi(main_quest.step, 0, 30), completed, broken, gear]

func _inventory_total() -> int:
	var count := 0
	for amount: int in inventory.values():
		count += amount
	return count

func _refresh_ui() -> void:
	status.text = Catalog.REGIONS[region].name
	health_label.text = "生命 %d / 100" % health
	health_bar.value = health
	mana_label.text = "法力 %d / %d" % [floori(mana), MAX_MANA]
	mana_bar.value = mana
	if supplies != null:
		supplies.refresh_status()
		for resource: String in potion_buttons:
			var count: int = supplies.quick_count(resource)
			var button: Button = potion_buttons[resource]
			button.text = "%s ×%d" % ["1 回血" if resource == "health" else "2 回蓝", count]
			button.disabled = finished or count == 0 or not supplies.needs_recovery(resource)
	var fill := health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color("#e78f82") if health <= 30 else Color("#9bceb2")
	var parts: Array[String] = []
	for key: String in ATTACKS:
		if not cooldowns.has(key): continue
		var cost: int = ATTACKS[key].mana
		var label: String = ATTACKS[key].name if cost == 0 else "%s %d蓝" % [ATTACKS[key].name, cost]
		if float(cooldowns[key]) > 0:
			label = "%.1fs" % cooldowns[key]
		elif mana < cost:
			label = "法力不足"
		parts.append("%s %s" % [key.to_upper(), label])
	if not arena.active:
		var points := MartialArts.points(_visited_total(), cooldowns.size())
		parts.append("V 可学 %d 招" % points if points > 0 else "V 武学")
	parts.append("空格 闪避" if dodge_age >= dodge_cooldown() else "空格 %.1fs" % (dodge_cooldown() - dodge_age))
	skills.text = ("  " if cooldowns.size() == 7 else " · ").join(parts)
	if arena.active: return
	var target := interaction_target()
	var next: int = states[region].visited.find(false)
	bag.text = "%s · %s" % [Maps.MAPS[region].npc, "本地见闻已齐" if next < 0 else "寻找" + str(Maps.MAPS[region].sites[next][0])]
	hint.text = "E  " + str(target.name) if not target.is_empty() else "WASD 移动 · M 查看本地玩法"
	if book != null: book.update_tracking()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d1c26"))

func draw_field_label(point: Vector2, title: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := point - Vector2(width * 0.5, 0)
	world_canvas.draw_string_outline(font, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color("#122a3b"))
	world_canvas.draw_string(font, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_world() -> void:
	if not states.has(region):
		return
	var canvas := world_canvas
	var data: Dictionary = Maps.MAPS[region]
	routes.draw_world()
	charms.draw_mirror(self)
	companion.draw()
	enemy_feedback.draw_stains(canvas)
	HeroShadow.draw(self)
	for pot: Dictionary in pots.targets:
		Pots.draw_pot(canvas, pot.position, false)
	for i in data.sites.size():
		var point := Maps.site_position(region, i)
		var caption := "已记录" if states[region].visited[i] else "E 调查"
		var nearby := player_foot.distance_to(point) <= 100
		if region == "post" and i == 0:
			var stage := Mailbox.stage(states.post.visited)
			mailbox.draw(canvas, point, stage, loot_glint_time)
			match stage:
				Mailbox.Stage.IDLE: caption = "E 接取调查"
				Mailbox.Stage.BURNING: caption = "火势正旺 · 久留会灼伤"
				Mailbox.Stage.COMPLETE: caption = "调查完成 · 火焰已熄"
			nearby = nearby or stage == Mailbox.Stage.BURNING
		elif region == "grove" and i == 0 and story.state.stage == 3:
			caption = "E 祝婶的热汤"
		draw_field_label(point + Vector2(0, 35), data.sites[i][0], 19, Color(data.accent))
		if nearby:
			draw_field_label(point + Vector2(0, 58), caption, 16, Color("#d9e6df"))
	var rest: Vector2 = data.spawn * data.size
	if player_foot.distance_to(rest) < 95:
		var rest_label := "休息点 · 已用" if states[region].rested else "E 休息"
		draw_field_label(rest + Vector2(64, 30), rest_label + "   F 小游戏", 17, Color("#d5e9d9"))
	for exit: Array in data.exits:
		var point: Vector2 = exit[1] * data.size
		gate_vfx.draw(canvas, point, exit[0])
		var label: String = Catalog.REGIONS[exit[0]].name
		if player_foot.distance_to(point) <= 120:
			label = "E 前往" + label
		draw_field_label(point + Vector2(0, 33), label, 18, Color("#dffaff"))
	for pickup: Dictionary in states[region].pickups:
		if pickup.get("weather_growth", false): continue
		var info: Dictionary = Catalog.ITEMS[pickup.item]
		var item: Vector2 = pickup.position
		if Loot.ITEMS.has(pickup.item):
			var mutated: bool = str(pickup.item).contains("@mutated")
			if mutated or pickup.get("boss_drop", false):
				var tint := Color("#dea1ff") if mutated else Color("#ffce7c")
				PixelVFX.draw_rare_drop(canvas, item, loot_glint_time, tint)
			canvas.draw_texture_rect(info.icon, Rect2(item - Vector2(24, 26), Vector2(48, 48)), false)
			draw_field_label(item + Vector2(0, 40), info.name, 16, Color(info.color))
		elif not pickup.get("chest_drop", false) and player_foot.distance_to(item) < 145:
			draw_field_label(item + Vector2(0, 27), info.name, 16, Color("#d3f4cf"))
	for enemy: Dictionary in current_guards():
		EnemyFeedback.draw_guard(canvas, enemy, player_foot, loot_glint_time)
		if Guards.show_health(enemy, player_foot):
			var top: Vector2 = enemy.position - Guards.BAR_OFFSET - Vector2(0, Guards.lift(enemy))
			canvas.draw_rect(Rect2(top, Vector2(56, 5)), Color("#18212b"))
			canvas.draw_rect(Rect2(top, Vector2(56.0 * enemy.hp / enemy.max_hp, 5)), Color("#dc947e"))
	_draw_combat()

func _draw_combat() -> void:
	var canvas := world_canvas
	var origin := player_foot - Vector2(0, 30)
	if dodge_age < 0.36:
		PlayerVFX.draw_dash(canvas, player_foot, dodge_trail, dodge_age, dodge_success)
	if facing != Vector2.ZERO:
		PixelVFX.cue_segment(canvas, origin + facing * 26, origin + facing * 48, 3.0, Color("#f5d69b"))
	for shot: Dictionary in projectiles:
		PlayerVFX.draw_shot(canvas, shot, PROJECTILE_LIFETIME - float(shot.life))
	for effect: Dictionary in effects:
		PlayerVFX.draw_ground(canvas, effect, player_foot)

func _paused() -> bool:
	return arena.busy() or interiors.active or camp_games.visible or (unsaved_confirm != null and unsaved_confirm.visible) or (restart_confirm != null and restart_confirm.visible) or (persistence != null and persistence.blocked) or menu.visible or get_meta("audio_settings_open", false) or get_meta("fudi_gm_open", false) or tools.is_open() or dialogue.visible or journal.visible or (equipment != null and equipment.is_open())

func move_world(origin: Vector2, displacement: Vector2, slide: bool = false) -> Vector2:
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
	var headroom := buildings.camera_height() if buildings != null else 0.65
	var limit: Vector2 = Maps.MAPS[region].size - VIEW_SIZE
	var target := (player_foot - VIEW_SIZE * Vector2(0.5, headroom)).clamp(Vector2.ZERO, limit)
	camera_origin = camera_origin.lerp(target, 1.0 - exp(-12.0 * delta)) if delta > 0.0 else target
	fog.explore(player_foot, companion.active == "cen-chi")
	_apply_kick()
	minimap.queue_redraw()

func _apply_kick() -> void:
	var limit: Vector2 = Maps.MAPS[region].size - VIEW_SIZE
	camera_offset = enemy_feedback.camera_kick().clamp(-camera_origin, limit - camera_origin)
	camera_pixels = world_view.get_screen_transform().get_scale()
	world_canvas.position = -_camera_scroll()
	var recoil := EnemyFeedback.rebound(minf(1.0, enemy_feedback.kick_left / 0.09))
	model.rotation = enemy_feedback.impulse.x * 0.028 * recoil
	model.scale = model.pose_scale * Vector2(1.0 + recoil * 0.08, 1.0 - recoil * 0.09)

func interaction_target() -> Dictionary:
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
		target = {"kind": "rest", "name": "休息点 · F 小游戏 · B 修补"}
	for exit: Array in data.exits:
		var distance := player_foot.distance_to(exit[1] * data.size)
		if distance <= 120 and distance < nearest:
			nearest = distance
			target = {"kind": "exit", "destination": exit[0], "name": "前往" + str(Catalog.REGIONS[exit[0]].name)}
	if not routes.is_inside_tree(): return target
	for candidate: Dictionary in [npcs.interaction_target(), get_node("Chests").interaction_target(), interiors.target(), buildings.target(), field_events.target(), routes.target(), arena.target()]:
		if not candidate.is_empty() and candidate.distance < nearest:
			nearest = candidate.distance
			target = candidate
	return target

func interact() -> void:
	if finished or _paused():
		return
	var target := interaction_target()
	if target.is_empty():
		return
	if target.kind in ["site", "rest"]:
		sound_requested.emit("discovery")
	var data: Dictionary = Maps.MAPS[region]
	match target.kind:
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
		"npc":
			npcs.talk(target.npc_id)
			npc_exchange.present(target.npc_id)
			return
		"chest":
			get_node("Chests").interact(target.chest)
			return
		"exit":
			enter_region(target.destination, true)
			return
		"rest":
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
				dialogue_text.text = "拾一已确认周围安全。生命恢复至 100；用过的休息点可在B物品页消耗木料3和松脂1修补。"
		"site":
			var index: int = target.index
			if index > 0 and not states[region].visited[index - 1]:
				dialogue_text.text = "线索尚缺一段。先前往“%s”调查，再回来看这里的记录。" % data.sites[index - 1][0]
			else:
				states[region].visited[index] = true
				dialogue_text.text = "%s · %s\n%s\n\n%s" % [data.npc, data.chapter, data.sites[index][2], "十域人物见闻已收齐。B 可回看。" if _visited_total() == Maps.site_total() else "已记入见闻。B 可回看。"]
				if region == "post":
					if index == 0 and Mailbox.stage(states.post.visited) == Mailbox.Stage.BURNING:
						dialogue_text.text += "\n邮箱着火了。靠近停留 2 秒会灼伤 5 秒。"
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

func open_journal() -> void:
	book.open()

func journal_help() -> String:
	var lines: Array[String] = ["帮助 · WASD移动，J/K/L攻击，E交互，M地图，B行囊，C装备，V学武。\nJ斩击免费，K灵弹8法力，L震荡16法力。法力每秒恢复4点。\n蓄力守卫：走出黄圈；投石守卫：横移躲开锁定射线；冲锋守卫：避开预警直道，等出招后反击。\nB物品页用植物制作回血与回蓝补给，顶部按钮可在战斗中快速使用。木料3与松脂1可修补已用过的休息点。\nEsc保存或确认重新开始；进度独立保存，离线不推进。"]
	lines.append("旧灶台找祝婶接取《第十一双筷子》，B 委托页追踪和回看。\nV 打开武学，开局可学一招，调查 3、6 处地标各解锁一次学习机会。按 U / I / O 施展已学招式。")
	lines.append("重伤后可消耗至多 2 灵晶回本区休息点重整，保留装备与探索进度。携带凝灵替身符会自动抵挡一次致命伤。\n秘药在物品页制作和使用，同种效果刷新。找商人回收材料或拆解未穿戴、未融合的装备可得到灵晶。")
	lines.append("花妖锁定脚下，妖蛾齐射三弹。绕到岩蟹身后，贴近水母避开电环。霜牙狼落地时才判伤，炭火蜥吐火时横移。\n伤害飘字按实际扣血显示。白色为普通命中，金色为重击或击败，橙色为灼烧，红色为自己受伤。")
	lines.append("M 地图查看各域玩法。外环先通过光门抵达，之后可快传。过门获得 12 秒轻身，移速提高 15%，每秒额外回蓝 4。\n小地图青色菱形标出机关与摊位。食堂、邮驿、铸造大殿和档案馆可在门口按 E 进入，Esc 离开。")
	lines.append("1 回血，2 回蓝。闪身避开攻击回蓝 15，金环亮起的 1.2 秒内，J 或 U 首次命中伤害提高 40%，立即刷新 J。K 和 I 能瞄准前方小角度内的敌人。")
	lines.append("连按 J 可提前接下一斩。按空格闪身，配合 WASD 选方向。\n走近驱散迷雾，离开后小地图保留走过的地形。归航救援营东南方有只橘猫，跟它上台阶，转动灯镜引光。")
	var chests := get_node_or_null("Chests")
	if chests != null:
		lines.append("\n宝箱 · 金色方块为普通箱，紫色方块为异变箱；靠近按E开启。")
		for id: String in Maps.IDS:
			lines.append("%s：%s" % [Catalog.REGIONS[id].name, chests.summary(id)])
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
