extends "res://scripts/tests/fudi_combo_smoke.gd"

const START_STEP := Vector2(2680, 2230)
var weather

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	game.enter_region("refuge")
	weather = game.get_node("Weather")
	check(weather.snow_cover() == 0.0, "初雪尚未堆积")
	weather.tick(6.0)
	check(weather.snow_cover() == 0.5, "六秒半覆")
	weather.tick(6.0)
	check(weather.snow_cover() == 1.0, "十二秒积满")
	game.player_foot = START_STEP
	game._update_camera()
	hold(KEY_D, true)
	for i in 10: game._process(0.05)
	hold(KEY_D, false)
	check(weather.tracks.size() == 2 and game.player_foot.x > 2800, "实际移动上石阶留下两次足印")
	var left: Dictionary = weather.tracks[0]
	var right: Dictionary = weather.tracks[1]
	check(left.frame == Vector2(0,0) and right.frame == Vector2(0,1) and left.point.y > right.point.y, "向右行走时脚印交替")
	game._process(0.1)
	check(weather.tracks.size() == 2, "原地站立不重复踩雪")
	game.menu.show()
	weather.tick(7.0)
	check(weather.elapsed == 12.0 and weather.tracks.size() == 2, "暂停冻结雪量和足迹")
	game.menu.hide()
	if DisplayServer.get_name() != "headless":
		await check_pixels(left.point)
	check(game.persistence.save_now(), "保存积雪天气")
	await open_game()
	weather = game.get_node("Weather")
	check(game.region == "refuge" and weather.snow_cover() == 1.0 and weather.tracks.is_empty(), "按原时钟恢复积雪，短期脚印不入档")
	game._dodge()
	for i in 5: game._process(0.05)
	check(weather.tracks.is_empty(), "闪身位移不生成连续脚印")
	for i in 8:
		weather.walk(START_STEP, START_STEP + Vector2.RIGHT.rotated(i * PI / 4) * 50)
		check(weather.tracks.back().frame == Vector2(i, i%2), "脚印转向 %d" % i)
	weather.tick(6.0)
	check(weather.tracks.is_empty(), "足迹六秒消退")
	weather.walk(START_STEP, START_STEP + Vector2.RIGHT * 50)
	game.enter_region("snowridge")
	check(weather.tracks.is_empty() and weather.stride == 0, "切图清除足迹和步幅")
	weather.tick(75.0 - weather.elapsed)
	check(weather.snow_cover() == 1.0, "雪停不立即清空")
	weather.tick(18.0)
	check(weather.snow_cover() == 0.5, "普通天气缓慢融雪")
	weather.tick(18.0)
	check(weather.snow_cover() == 0.0, "三十六秒后融尽")
	var grid: Image = game.Landscape.snow_cells
	var found := false
	for x in range(8, grid.get_width() - 8):
		var point := Vector2(x * 20 + 10, 1710)
		if grid.get_pixel(x, 85).r8 == 0 and Maps.walkable("snowridge", point):
			found = weather._snow_at(point, 0.0) == 1.0
			break
	check(found, "常年雪地在晴天也能留痕")
	check(weather._snow_at(Vector2(3952,1836), 1.0) == 0.0, "雪岭冰面不留雪印")
	game.enter_region("refuge")
	weather.walk(START_STEP, START_STEP + Vector2.RIGHT * 50)
	check(weather.tracks.is_empty(), "干石板上不留雪印")
	game.enter_region("archive")
	weather.tick(159.0 - weather.elapsed)
	check(weather.snow_cover() == 0.0, "雷雨九秒化雪")
	game.enter_region("refuge")
	weather.tick(1000.0 - weather.elapsed)
	check(weather.snow_cover() == 1.0 and weather.climates.refuge == "clear", "冬日晴光飘雪，与现有天气效果同步")
	game.routes.state = {"causeway":3, "wetland":3}
	game.routes.restore()
	for id: String in ["causeway", "wetland"]:
		game.enter_region(id)
		check(weather._snow_at(game.Routes.AMBUSH[id], 1.0) == 0.0, "开通的桥面及浅滩不留雪印 " + id)
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await frames()
	quit(1 if failures else 0)

func check_pixels(foot: Vector2) -> void:
	# Freeze snowflakes, lights, actor and camera while removing just the tracks.
	game.get_node("Weather").overlay.hide()
	var rect := Rect2i(Vector2i(game.world_to_screen(foot)) - Vector2i(12,12), Vector2i(24,24))
	await frames()
	await RenderingServer.frame_post_draw
	var a := root.get_texture().get_image().get_region(rect)
	var marks: Array = weather.tracks.duplicate()
	weather.tracks.clear()
	game.world_canvas.queue_redraw()
	await frames()
	await RenderingServer.frame_post_draw
	var b := root.get_texture().get_image().get_region(rect)
	var dark := 0
	for y in 24:
		for x in 24:
			if a.get_pixel(x,y).r + 0.08 < b.get_pixel(x,y).r: dark += 1
	check(dark > 20, "踏面可见足印 · %d 像素" % dark)
	weather.tracks.assign(marks)
	check(game.ground.material.get_shader_parameter("snow_cover") == 1.0, "地面同步积雪")
