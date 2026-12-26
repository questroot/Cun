extends "res://scripts/tests/weather_smoke.gd"
## Run against the isolated copy from weather.tests.ps1 -Render, with --disable-vsync.
const DURATION_US := 6000000

func sample(id: String, smooth: bool) -> void:
	await open_fudi()
	game.set_smooth_graphics(smooth)
	game.enter_region(id)
	var bosses = game.get_node("Bosses")
	var boss: Dictionary = bosses.bosses.H02
	if id == "grove":
		game.player_foot = boss.home - Vector2(75, 0)
		game.model.position = game.player_foot
		game._update_camera()
	elif id == "wetland":
		weather.tick(75)
	else:
		weather.tick(150)
	var expected: String = {"grove": "rain", "wetland": "storm", "kilnwood": "wind"}[id]
	check(weather.climates[id] == expected and Maps.walkable(id, game.player_foot), "采样位置与天气 " + id)
	game.world_canvas.queue_redraw()
	for i in 30: await RenderingServer.frame_post_draw
	var intervals := PackedInt64Array()
	var next_hit := 0
	game.set_process(true)
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < DURATION_US:
		await process_frame
		if id == "grove" and last - start >= next_hit:
			game.facing = game.player_foot.direction_to(boss.position)
			game.attack("j")
			next_hit += 1000000
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(now - last)
		last = now
	game.set_process(false)
	if id == "grove":
		check(boss.hp < boss.max_hp and game.health < 100, "首领战双方均有实际命中")
	var frames_us := intervals.duplicate()
	frames_us.sort()
	var count := frames_us.size()
	print("FUDI_FRAMES: ", JSON.stringify({"region": id, "mode": "smooth" if smooth else "standard",
		"frames": count, "duration_us": last - start, "p95_us": frames_us[ceili(count * 0.95) - 1],
		"worst_us": frames_us[-1], "intervals_us": intervals}))
	await process_frame

func run_checks() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Weather-") or DisplayServer.get_name() == "headless":
		quit(2)
		return
	check(root.size == Vector2i(1280, 720), "实机窗口 1280 × 720")
	for id in ["grove", "wetland", "kilnwood"]:
		await sample(id, false)
		await sample(id, true)
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	print("FUDI_GRAPHICS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
