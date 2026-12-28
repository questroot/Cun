extends SceneTree
## Boundary fixture only: deliberately positions actors/warnings; not real-input gameplay.
var failures := 0
func _initialize() -> void:
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	call_deferred("run_checks")
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func run_checks() -> void:
	var game = load("res://scenes/Fudi.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.set_process(false)
	# Edge fixtures move the camera independently of the hero and the sight mask.
	var bosses = game.get_node("Bosses")
	bosses.set_process(false)
	var id := "H01"
	game.enter_region(bosses.Catalog.DEFINITIONS[id].region)
	game.fog.hide()
	game.camera_origin = Vector2(9000,9000)
	check(game.play_visible().visible_terrain.is_empty(),"offscreen terrain omitted")
	var terrain_rect: Rect2 = game.Maps.obstacles(game.region)[0]
	game.camera_origin = terrain_rect.position+Vector2(terrain_rect.size.x-20,0)
	var terrain: Array = game.play_visible().visible_terrain
	check(not terrain.is_empty() and terrain[0].visible_bounds.width <= 20.1,"painted terrain clipped at viewport edge")
	game.camera_origin = Vector2.ZERO
	var enemy: Dictionary = game.states[game.region].enemies[0]
	for other: Dictionary in game.states[game.region].enemies: other.position = Vector2(9000,9000)
	enemy.position = Vector2(300,200)
	enemy.hp = 30
	enemy.max_hp = 60
	var guards: Array = game.play_visible().objects.filter(func(t):return t.kind == "enemy")
	check(guards.size()==1 and guards[0].visible_health_bar.fill_ratio==0.5,"drawn guard bar reports proportion not internal hp")
	enemy.hp = 60
	game.player_foot = Vector2(1000,200)
	guards = game.play_visible().objects.filter(func(t):return t.kind == "enemy")
	check(not guards[0].has("visible_health_bar"),"distant resting guard hides its full health bar")
	enemy.hp = 30
	enemy.position = Vector2(300,50)
	guards = game.play_visible().objects.filter(func(t):return t.kind == "enemy")
	check(guards.size()==1 and not guards[0].has("visible_health_bar"),"clipped guard bar omitted independently of visible body")
	game.boss_room.enter(id)
	game.camera_origin = Vector2.ZERO
	var boss: Dictionary = bosses.bosses[id]
	boss.position = Vector2(3000,3000)
	boss.windup = 0.0
	check(bosses.play_visible().visible_bosses.is_empty(),"offscreen boss omitted")
	boss.position = Vector2(300,200)
	check(bosses.play_visible().visible_bosses.size()==1,"onscreen boss described")
	boss.windup = 0.5
	boss.target = Vector2(5,5)
	var view: Dictionary = bosses.play_visible()
	check(view.visible_warnings.size()==1,"visible warning described")
	var rect: Dictionary = view.visible_warnings[0].visible_bounds
	check(game.ARENA.encloses(Rect2(rect.x, rect.y, rect.width, rect.height)), "warning clipped to arena")
	boss.target = Vector2(9000,9000)
	check(bosses.play_visible().visible_warnings.is_empty(),"offscreen warning omitted")
	boss.windup = 0.0
	check(bosses.play_visible().visible_warnings.is_empty(),"finished warning omitted")
	game.boss_room.leave()
	game.fog.hide()
	var buildings = game.buildings
	buildings.set_process(false)
	var door: Vector2 = buildings.Catalog.entrance(game.region)
	game.camera_origin = door-Vector2(600,260)
	game.player_foot = door + Vector2(140, 0)
	game._refresh_ui()
	check(not buildings.play_visible().has("visible_label"), "building label hidden at exactly 140px")
	game.player_foot = door
	game._refresh_ui()
	var building: Dictionary = buildings.play_visible()
	check(building.has("entrance"),"visible building entrance described")
	check(building.has("visible_label"),"fully visible effect label described")
	game.camera_origin = door-Vector2(600,10)
	building = buildings.play_visible()
	check(building.has("entrance") and not building.has("visible_label"),"clipped label not leaked with visible entrance")
	game.camera_origin = door+Vector2(2000,2000)
	check(buildings.play_visible().is_empty(),"offscreen building effect omitted")
	var traps = game.get_node("Traps")
	traps.set_process(false)
	game.camera_origin = Vector2.ZERO
	var kind: String = traps.Catalog.TRAPS.keys()[0]
	traps.hazards.clear()
	traps.hazards.append({"kind":kind,"position":Vector2(5,5),"age":0.0})
	check(traps.play_visible().size()==1 and traps.play_visible()[0].appearance=="黄色预警圈","visible yellow hazard described")
	var hazard_bounds: Dictionary = traps.play_visible()[0].visible_bounds
	check(Vector2(hazard_bounds.x, hazard_bounds.y) == game.ARENA.position,"hazard clipped at viewport edge")
	traps.hazards[0].age = float(traps.Catalog.TRAPS[kind].warning)
	check(traps.play_visible()[0].appearance=="红色爆发圈","active red hazard described")
	traps.hazards[0].position = Vector2(9000,9000)
	check(traps.play_visible().is_empty(),"offscreen hazard omitted")
	traps.hazards.clear()
	check(traps.play_visible().is_empty(),"expired hazard omitted")
	var chests = game.get_node("Chests")
	chests.set_process(false)
	var chest: Dictionary = chests.regions[game.region][0]
	chest.position = Vector2(300,200)
	chest.mutated = false
	chest.state = "sealed"
	game.player_foot = chest.position
	game._refresh_ui()
	check(chests.play_visible().any(func(t): return t.title=="[E] 普通宝箱"),"normal sealed chest visible")
	chest.state = "opened"
	check(chests.play_visible().any(func(t): return t.title=="普通宝箱 · 已领取"),"opened chest visible")
	chest.mutated = true
	chest.state = "guarding"
	check(chests.play_visible().any(func(t): return t.title=="异变宝箱 · 守卫中"),"mutated guarding chest visible")
	chest.position = Vector2(9000,9000)
	check(not chests.play_visible().any(func(t): return t.title=="异变宝箱 · 守卫中"),"offscreen chest omitted")
	chest.mobs = [{"hp":10,"position":Vector2(300,200)},{"hp":0,"position":Vector2(320,200)},{"hp":10,"position":Vector2(9000,9000)}]
	for mob: Dictionary in chest.mobs:
		mob.merge({"home":mob.position, "max_hp":36, "flash":0.0, "paid":false})
		game.Guards.reset_walk(mob)
	chest.boss = bosses.new_boss("H03", Vector2(350,200))
	chest.boss.merge({"art":"H03", "windup":0.5, "cast_fx":{}}, true)
	chests.Skills.lock(chest.boss, Vector2(5,5))
	chest.warning = 0.5
	var encounter: Dictionary = chests.play_visible_encounters()
	check(encounter.actors.size()==2,"offscreen chest still exposes independently visible live actors only")
	check(encounter.warnings.size()==1,"visible boss warning but not offscreen chest awakening")
	var warning_bounds: Dictionary = encounter.warnings[0].visible_bounds
	check(Vector2(warning_bounds.x, warning_bounds.y) == game.ARENA.position,"encounter warning clipped")
	chest.state = "cleared"
	check(chests.play_visible_encounters().actors.is_empty(),"cleared encounter actors omitted")
	var weather = game.get_node("Weather")
	weather.set_process(false)
	var plot: Dictionary = weather.plots[game.region][0]
	for other: Dictionary in weather.plots[game.region]: other.position = Vector2(9000,9000)
	plot.position = Vector2(300,200)
	game.player_foot = Vector2(310,210)
	check(weather.play_visible().size()==1 and weather.play_visible()[0].has("visible_label"),"nearby complete garden label visible")
	game.player_foot = Vector2(900,600)
	check(weather.play_visible().size()==1 and not weather.play_visible()[0].has("visible_label"),"distant garden hides species and growth")
	plot.position = Vector2(2,2)
	game.player_foot = Vector2(5,5)
	check(not weather.play_visible()[0].has("visible_label"),"clipped garden label omitted")
	plot.position = Vector2(9000,9000)
	check(weather.play_visible().is_empty(),"offscreen garden omitted")
	game.fog.outside(game)
	game.fog.show()
	var far := Vector2(300,200)
	var near := Vector2(1350,200)
	game.player_foot = far
	game.fog.explore(far)
	enemy.position = near
	var hidden: Dictionary = game.current_guards()[1]
	hidden.merge({"position":far, "hp":12, "behavior":"melee", "guard_phase":"windup", "guard_target":far}, true)
	boss.home = far
	chest.state = "guarding"
	chest.position = far
	plot.position = far
	traps.hazards.append({"kind":kind,"position":far,"age":0.0})
	game.npcs.wander_region = game.region
	game.npcs.wander_foot = far
	game._refresh_ui()
	view = game.play_visible()
	check(view.objects.any(func(t): return t.kind == "boss_enter") and view.boss_view.visible_bosses.is_empty(), "outdoor sight shows the entrance without the room boss")
	check(view.visible_guard_warnings.size()==1, "current sight includes live guard warning")
	check(view.chest_encounter_view.actors.size()==2 and view.visible_gardens.size()==1 and view.visible_hazards.size()==1, "current sight includes encounter, crops and hazard")
	check(view.visible_npcs.any(func(t):return t.name=="长祷者"), "current sight includes traveller")
	game.player_foot = near
	game.fog.explore(near)
	view = game.play_visible()
	guards = view.objects.filter(func(t):return t.kind == "enemy")
	check(guards.size()==1 and guards[0].visible_health_bar.fill_ratio==0.5, "hidden enemy cannot overwrite another guard's visible health")
	check(not view.objects.any(func(t): return t.kind == "boss_enter"), "remembered ground hides the boss entrance")
	check(view.boss_view.visible_bosses.is_empty() and view.boss_view.visible_warnings.is_empty() and view.visible_guard_warnings.is_empty(),"remembered ground hides enemies and warnings")
	check(view.chest_encounter_view.actors.is_empty() and view.chest_encounter_view.warnings.is_empty() and not view.visible_chests.any(func(t):return t.title=="异变宝箱 · 守卫中"),"remembered ground hides chest and encounter")
	check(view.visible_gardens.is_empty() and view.visible_hazards.is_empty() and view.visible_npcs.is_empty(), "remembered ground hides crops, hazards and traveller")
	chest.mobs[0].position = near
	check(chests.play_visible_encounters().actors.size()==1, "visible guard can emerge from a chest still in fog")
	game.player_foot = far
	game.fog.explore(far)
	game.camera_origin = door - Vector2(600,260)
	check(buildings.play_visible().is_empty(),"unseen building effect omitted")
	game.dialogue.show()
	check(weather.play_visible().is_empty(),"modal hides garden")
	check(chests.play_visible_encounters().is_empty(),"modal hides encounter")
	check(chests.play_visible().is_empty(),"modal hides chests")
	check(buildings.play_visible().is_empty(),"modal hides building")
	check(game.play_visible().get("world_occluded",false) and not game.play_visible().has("boss_view"),"modal hides world and boss descriptions")
	print("VISIBLE_BOUNDARIES failures=%d" % failures)
	game.queue_free()
	await create_timer(0.5).timeout
	quit(1 if failures else 0)
