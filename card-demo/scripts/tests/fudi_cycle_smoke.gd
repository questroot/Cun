extends "res://scripts/tests/fudi_water_smoke.gd"

func patch_at(point: Vector2) -> Image:
	sample.position = Vector2(80,60) - point * game.WORLD_ZOOM
	await frames(2)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(Rect2i(0,0,160,120))

func compare_lamp(moment: float, lit: bool) -> void:
	weather.tick(moment - weather.elapsed)
	game.world_canvas.queue_redraw()
	await frames(3)
	sample.material = game.ground.material.duplicate()
	var with_light := await patch_at(Vector2(1085,1090))
	sample.material.set_shader_parameter("lantern_count", 0)
	var without := await patch_at(Vector2(1085,1090))
	var warm := 0
	for y in without.get_height():
		for x in without.get_width():
			if with_light.get_pixel(x,y).r - without.get_pixel(x,y).r > 0.03: warm += 1
	check((warm > 0) == lit, "积水暖灯倒影 %d 秒 · %d 像素" % [moment, warm])

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	weather = game.get_node("Weather")
	var terrain: ShaderMaterial = game.ground.material
	var render := DisplayServer.get_name() != "headless"
	if render:
		var layer := CanvasLayer.new()
		layer.layer = 500
		game.add_child(layer)
		sample = TextureRect.new()
		sample.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sample.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sample.texture = game.ground.texture
		sample.size = game.ground.size
		sample.scale = Vector2.ONE * game.WORLD_ZOOM
		layer.add_child(sample)
		for t in [0,6,80,115]:
			await compare_lamp(t, t in [6,80])
		sample.material = terrain.duplicate()
		var samples := []
		for i in 4:
			sample.material.set_shader_parameter("season", i)
			var leaves := await patch_at(Vector2(592,906))
			check(not samples.has(leaves.get_data()), "枝叶分季采样 " + str(i))
			samples.append(leaves.get_data())
		layer.queue_free()
	weather.tick(212.5 - weather.elapsed)
	check(weather.hour() == 0.0, "午夜循环")
	weather.tick(87.5)
	check(weather.hour() == 7.0 and game.MaterialArt.season(weather.elapsed) == 1, "入夏早七点")
	weather.tick(600.0)
	check(game.MaterialArt.season(weather.elapsed) == 3, "随探索时间入冬")
	game.menu.show()
	weather.tick(300.0)
	check(weather.elapsed == 900.0, "暂停时昼夜四季同步停止")
	game.menu.hide()
	check(game.persistence.save_now(), "保存冬季")
	await open_game()
	weather = game.get_node("Weather")
	check(weather.elapsed == 900.0 and game.MaterialArt.season(weather.elapsed) == 3, "读档按时钟还原冬季")
	weather.tick(300.0)
	check(game.MaterialArt.season(weather.elapsed) == 0 and weather.hour() == 7.0, "次年春日")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await frames()
	quit(1 if failures else 0)
