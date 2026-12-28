extends "res://scripts/tests/weather_smoke.gd"
## Use an isolated Cun-Weather-* user directory, 1280x720 and --disable-vsync.
const DURATION_US := 6000000
const Flowers = preload("res://scripts/scenes/fudi_flowers.gd")
# Same viewpoints as the flower screenshots, with the benchmark weather.
const OUTDOORS := {
	"grove": {"foot": Vector2(2425, 1450), "time": 0.0, "weather": "rain"},
	"wetland": {"foot": Vector2(1740, 1120), "time": 75.0, "weather": "storm"},
	"kilnwood": {"foot": Vector2(850, 1520), "time": 150.0, "weather": "wind"},
}

func visible_plants() -> int:
	var count := 0
	var view: Rect2 = game.visible_world()
	for node in game.world_canvas.get_children():
		if node is Lighting:
			for child in node.get_children():
				if child is Flowers:
					for plant: Array in child.layouts[game.region]:
						if view.has_point(plant[0]) and game.fog.in_sight(plant[0]): count += 1
	return count

func sample(id: String, smooth: bool) -> void:
	await open_fudi()
	game.set_smooth_graphics(smooth)
	game.enter_region(id if id in OUTDOORS else "grove")
	var bosses = game.get_node("Bosses")
	var boss: Dictionary = bosses.bosses.H02
	if id == "duo":
		for key: String in game.arena.PAIRS["林与刃"]:
			bosses.bosses[key].hp = 0
		game.player_foot = game.arena.MONUMENT
		game.arena.open()
		game.arena.start("林与刃")
		game = game.arena.match_game
		game.set_process(false)
		check(game.smooth_graphics == smooth and game.combat_targets().size() == 2, "双首领同场，沿用画面档位")
	elif id == "H02":
		game.player_foot = boss.home
		game.interact()
		check(game.boss_room.id == id and game.combat_targets() == [boss], "从灶街驻地进入荆冠鹿骑独立战场")
		game.player_foot = boss.position - Vector2(75, 0)
	else:
		var scene: Dictionary = OUTDOORS[id]
		if scene.time > 0: weather.tick(scene.time)
		game.player_foot = scene.foot
		game.fog.explore(scene.foot)
		check(weather.climates[id] == scene.weather and Maps.walkable(id, scene.foot), "采样位置与天气 " + id)
		check(not game.boss_room.active and bosses.targets(id).is_empty(), "户外无常驻首领 " + id)
	if id != "duo":
		game.model.position = game.player_foot
		game._update_camera()
		game._refresh_ui()
	game.world_canvas.queue_redraw()
	for i in 30: await RenderingServer.frame_post_draw
	if id in OUTDOORS:
		var plants := visible_plants()
		check(plants > 0, "%s 镜头内可见花木 %d 株" % [id, plants])
	var intervals := PackedInt64Array()
	var next_hit := 0
	game.set_process(true)
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < DURATION_US:
		await process_frame
		if id == "H02" and last - start >= next_hit:
			game.facing = game.player_foot.direction_to(boss.position)
			game.attack("j")
			next_hit += 1000000
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(now - last)
		last = now
	game.set_process(false)
	if id == "H02":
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
	for id in ["grove", "wetland", "kilnwood", "H02", "duo"]:
		await sample(id, false)
		await sample(id, true)
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	print("FUDI_GRAPHICS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
