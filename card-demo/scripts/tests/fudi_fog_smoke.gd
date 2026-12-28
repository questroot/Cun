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
		check(fog.in_sight(game.player_foot) and fog.mask.get_size() == fog.grid(id), "出生点可见 " + id)
		check(fog.visible == (id not in Maps.TOWNS) and game.minimap.veil.visible == fog.visible, "小地图和场景同步切雾 " + id)
		var far: Vector2 = Maps.site_position(id, 2)
		if id in Maps.TOWNS:
			check(fog.in_sight(far) and fog.in_sight(Maps.MAPS[id].size - Vector2.ONE), "城镇全域可见 " + id)
			continue
		check(not fog.in_sight(far), "未探索的野外不可见 " + id)
		if id in Maps.MIXED:
			check_border(id)
		else:
			var start: Vector2i = fog.center
			game.player_foot = far
			game._update_camera()
			var past: Color = fog.mask.get_pixelv(start)
			check(past.g == 1.0 and past.r == 0.0, "离开后保留地形，不显示实时情报 " + id)
	game.enter_region("grove")
	var indoor = game.interiors
	for room: String in ["post", "chamber", "hoist"]:
		indoor._open(room, Vector2(160,128))
		check(not indoor.fog.visible and indoor.fog.in_sight(Vector2(25,65)), "室内与秘境均无雾 " + room)
	check(game.persistence.save_now(), "保存野区探索和城镇到访记录")
	var data: Dictionary = game.persistence.read_save()
	check(data.explored.size() == Maps.IDS.size() and game.can_fast_travel("archive"), "十域到访可传送，新档不写秘境迷雾")
	await open_game()
	check(game.persistence.capture().explored == data.explored, "读档逐位还原探索范围")
	game.enter_region("kilnwood")
	fog = game.fog
	fog.enter("kilnwood", game.ground.texture, game.ground.size, [Rect2(1200,700,80,500)])
	fog.explore(Vector2(1040,940))
	check(fog.in_sight(Vector2(1205,940)) and not fog.in_sight(Vector2(1390,940)), "墙体自身可见，墙后不可见")
	fog.explore(Vector2(1450,940))
	check(fog.in_sight(Vector2(1390,940)) and not fog.in_sight(Vector2(1040,940)), "从另一面重新计算视野")
	await camera()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

func check_border(id: String) -> void:
	var fog = game.fog
	var edge: Vector2 = Maps.MAPS[id].size * Vector2(Maps.TOWN_FRACTION, 0.50)
	var field := edge + Vector2.RIGHT
	var west := Vector2(10, 10)
	var before: PackedByteArray = fog.seen.duplicate()
	fog.explore(edge, true)
	check(fog.sheltered and fog.in_sight(edge) and fog.in_sight(west) and not fog.in_sight(field), "分界线仍属安全区，扩大视野也不越界 " + id)
	check(fog.seen == before, "安全区不解锁野外地形 " + id)
	fog.explore(field, true)
	var tile: Vector2i = fog.center
	check(not fog.sheltered and fog.in_sight(field) and fog.in_sight(west) and fog.seen != before, "跨线一像素开始探索，远处城镇仍亮 " + id)
	fog.explore(edge, true)
	var past: Color = fog.mask.get_pixelv(tile)
	check(not fog.in_sight(field) and past.g == 1.0 and past.r == 0.0, "退回城镇只保留野外地形记忆 " + id)
	fog.explore(field)
	check(fog.in_sight(field) and fog.radius == 19, "再次离开城镇立即刷新普通视野 " + id)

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
