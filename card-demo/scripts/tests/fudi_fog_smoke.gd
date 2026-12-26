extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var old: Dictionary = game.persistence.capture()
	old.erase("explored")
	check(game.persistence.valid(old), "既有 v5 没有迷雾字段时仍可读")
	for invalid: Variant in [null, {"bad": "20"}, {"grove": "01"}, {"grove": "z".repeat(1350)}]:
		old.explored = invalid
		check(not game.persistence.valid(old), "拒绝损坏的探索记录")
	var fog = game.fog
	for id: String in Maps.IDS:
		game.enter_region(id)
		check(fog.in_sight(game.player_foot) and fog.mask.get_size() == fog.grid(id), "出生点开雾 " + id)
		var start: Vector2i = fog.center
		game.player_foot = game.Maps.site_position(id, 2)
		game._update_camera()
		var past: Color = fog.mask.get_pixelv(start)
		check(past.g == 1.0 and past.r == 0.0, "离开后保留地形，不显示实时情报 " + id)
	game.enter_region("grove")
	var indoor = game.interiors
	for room: String in indoor.fog.ROOMS:
		indoor._open(room, Vector2(160,128))
		check(indoor.fog.visible and indoor.fog.in_sight(indoor.foot) and not indoor.fog.in_sight(Vector2(25,65)), "独立探索 " + room)
	indoor._open("post", Vector2(160,128))
	check(not indoor.fog.visible, "普通房间保留完整视野")
	check(game.persistence.save_now(), "保存十域与隐藏房间")
	var data: Dictionary = game.persistence.read_save()
	check(data.explored.size() == 12, "十二张独立的探索记录")
	await open_game()
	check(game.persistence.capture().explored == data.explored, "读档逐位还原探索范围")
	fog = game.fog
	fog.enter("grove", game.ground.texture, game.ground.size, [Rect2(1200,700,80,500)])
	fog.explore(Vector2(1040,940))
	check(fog.in_sight(Vector2(1205,940)) and not fog.in_sight(Vector2(1390,940)), "墙体自身可见，墙后不可见")
	fog.explore(Vector2(1450,940))
	check(fog.in_sight(Vector2(1390,940)) and not fog.in_sight(Vector2(1040,940)), "从另一面重新计算视野")
	await camera()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await frames()
	quit(1 if failures else 0)

func camera() -> void:
	game.enter_region("grove")
	var start: Vector2 = game.player_foot
	game.camera_origin = Vector2(850, 620)
	game._apply_kick()
	var scroll: Vector2 = game.world_canvas.position
	var aligned := true
	for i in range(1, 41):
		game.camera_origin += Vector2(0.375, 0.125)
		game._apply_kick()
		var px: Vector2 = game.world_canvas.position * game.camera_pixels
		aligned = aligned and px.is_equal_approx(px.round())
		var actual: Vector2 = game.ARENA.position + game.world_canvas.position + start * game.WORLD_ZOOM
		aligned = aligned and actual.is_equal_approx(game.world_to_screen(start))
	check(aligned, "连续 40 次移动中画面、观察坐标、物理像素一致")
	check((scroll - game.world_canvas.position).is_equal_approx(Vector2(12,4)), "每帧不到一像素的输入累积到 12×4")
	if DisplayServer.get_name() == "headless": return
	# Isolate the rendered terrain from screen-space fog, animated lights and actors.
	var layer := CanvasLayer.new()
	layer.layer = 500
	game.add_child(layer)
	var sample := TextureRect.new()
	sample.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sample.material = game.ground.material
	sample.texture = game.ground.texture
	sample.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sample.size = game.ground.size
	sample.scale = Vector2.ONE * game.WORLD_ZOOM
	layer.add_child(sample)
	sample.position = scroll
	await frames()
	await RenderingServer.frame_post_draw
	var a := root.get_texture().get_image().get_region(Rect2i(32,32,640,300))
	sample.position = game.world_canvas.position
	await frames()
	await RenderingServer.frame_post_draw
	var b := root.get_texture().get_image().get_region(Rect2i(20,28,640,300))
	check(a.get_data() == b.get_data(), "地表两帧 640×300 重叠区域逐像素一致")
