extends "res://scripts/tests/fudi_progress_smoke.gd"
const Lighting = preload("res://scripts/scenes/fudi_lighting.gd")
const Flowers = preload("res://scripts/scenes/fudi_flowers.gd")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var garden: Flowers
	for node in game.world_canvas.get_children():
		if node is Lighting:
			for child in node.get_children():
				if child is Flowers: garden = child
	var kinds := {}
	for id: String in Maps.IDS:
		game.enter_region(id)
		var count: int = game.states[id].pickups.size()
		await frames()
		var bed: Array = garden.layouts[id]
		var data: Dictionary = Maps.MAPS[id]
		var clear := true
		var roadside := true
		var pots := 0
		var reeds := 0
		for plant: Array in bed:
			kinds[plant[1]] = true
			var foot: Vector2 = plant[0]
			for pickup: Dictionary in game.states[id].pickups + game.get_node("Chests").regions[id]:
				if foot.distance_to(pickup.position) < 95: clear = false
			for entry: Array in data.exits + data.sites:
				if foot.distance_to(entry[1] * data.size) < 95: clear = false
			if plant[1] < Flowers.Kind.FERN: pots += 1
			else:
				if plant[1] == Flowers.Kind.REED: reeds += 1
				for lane: Array in data.roads:
					for i in range(1, lane.size()):
						var closest := Geometry2D.get_closest_point_to_segment(foot, lane[i-1] * data.size, lane[i] * data.size)
						if foot.distance_to(closest) < 145: roadside = false
		print("FLOWER_BED: %s %d pots=%d reeds=%d" % [id, bed.size(), pots, reeds])
		check(clear and roadside, id + " 留出主路、地标、资源和宝箱")
		check(count == game.states[id].pickups.size(), id + " 布景不增加采集点")
		check(bed.size() >= 8 and bed == garden.layout(), id + " 布景稳定")
		if id in Maps.TOWNS: check(pots >= 6, id + " 沿街盆花")
		if Flowers.BANKS.has(id): check(reeds >= 5, id + " 岸边芦苇")
		match id:
			"grove":
				for season in 4:
					await photo(Vector2(2425, 1450), 85 + 300 * season, "grove_" + str(season))
			"wetland": await photo(Vector2(1740, 1120), 41, id)
			"causeway": await photo(Vector2(2130, 926), 51, id)
			"refuge": await photo(Vector2(930, 1450), 354, id)
			"kilnwood": await photo(Vector2(850, 1520), 650, id)
			"snowridge": await photo(Vector2(986, 1630), 945, id)
	check(kinds.size() == Flowers.Kind.size(), "十域使用全部十二种花木")
	var atlas := Flowers.SHEET.get_image()
	for kind in Flowers.Kind.size():
		var frames_seen := {}
		for season in 4:
			var sprite := atlas.get_region(Rect2i(kind * 48, season * 48, 48, 48))
			frames_seen[hash(sprite.get_data())] = true
		check(frames_seen.size() == 4, "独立四季绘制 " + str(kind))
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)

func photo(foot: Vector2, time: float, label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var weather = game.get_node("Weather")
	weather.elapsed = time
	weather.climates[game.region] = weather.Ecology.weather_at(game.region, time)
	weather._refresh()
	game.player_foot = foot
	game.model.position = foot
	game.fog.explore(foot, false)
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await capture("flowers_" + label)
