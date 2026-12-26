extends "res://scripts/tests/fudi_wind_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	weather = game.get_node("Weather")
	weather.tick(299.9)
	game.menu.show()
	weather.tick(2)
	check(Art.season(weather.elapsed) == 0, "暂停时不跨过春夏分界")
	game.menu.hide()
	weather.tick(0.2)
	check(Art.season(weather.elapsed) == 1, "继续游戏进入夏季")
	check(Art.season(600) == 2 and Art.season(900) == 3 and Art.season(1200) == 0, "秋冬与下一年")
	var atlas := Art.SEASONS.get_image() as Image
	for column in Art.scenery_columns.size():
		var regions: Array[PackedByteArray] = []
		for row in 4:
			var cell := atlas.get_region(Rect2i(column * 224, row * 224, 224, 224))
			if cell.get_used_rect().has_area() and not regions.has(cell.get_data()): regions.append(cell.get_data())
		check(regions.size() == 4, "春夏秋冬图形完整且各不相同 " + Art.scenery_columns[column])
	if DisplayServer.get_name() != "headless":
		await compare_frames()
		game.menu.hide()
		weather.elapsed = 0.0
		var spring := await pixels()
		weather.elapsed = 900.0
		var winter := await pixels()
		for i in STANDS.size():
			check(spring.get_region(crowns[i]).get_data() != winter.get_region(crowns[i]).get_data(), "换季实绘 " + str(STANDS[i]))
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
