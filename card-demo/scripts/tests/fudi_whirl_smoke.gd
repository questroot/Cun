extends "res://scripts/tests/fudi_progress_smoke.gd"

const ORIGIN := Vector2(1220, 1670)

func wind_pixels(above: int) -> int:
	await frames()
	await RenderingServer.frame_post_draw
	var point := Vector2i(game.world_to_screen(ORIGIN))
	var area := Rect2i(point - Vector2i(76, above), Vector2i(152, 44))
	var shot := root.get_texture().get_image().get_region(area)
	var bright := 0
	for y in shot.get_height():
		for x in shot.get_width():
			var c := shot.get_pixel(x, y)
			if c.g > 0.85 and c.b > 0.78 and c.r < 0.6: bright += 1
	return bright

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var sheet := game.PlayerVFX.WHIRL.get_image() as Image
	for row in 2:
		var intact := true
		for i in 16:
			var rect := Rect2i(144 * i, 136 * row, 144, 136)
			var ink := sheet.get_region(rect).get_used_rect()
			if not ink.has_area() or not Rect2i(Vector2i.ZERO, rect.size).grow(-1).encloses(ink):
				intact = false
		check(intact, "旋风图层 %d 的十六帧均非空且有透明边界" % row)

	game.enter_region("grove")
	game.get_node("Weather").tick(81.0)
	game.player_foot = ORIGIN
	game.model.position = ORIGIN
	game._update_camera()
	game.cooldowns.u = 0.0
	var inside: Dictionary = game.Guards.create(ORIGIN + Vector2(144, 0), "melee")
	var outside: Dictionary = game.Guards.create(ORIGIN - Vector2(145, 0), "melee")
	game.states.grove.enemies.assign([inside, outside])
	await tap(KEY_U)
	check(inside.hp == 28 and outside.hp == 60, "U 的命中范围仍为半径 144")
	var effect: Dictionary = game.effects.front()
	check(effect.fx == "attack-spin" and effect.position == ORIGIN, "保留出手斩弧与原点")
	game._process(0.02)
	check(effect.life == game.PixelVFX.LIFETIME, "命中停顿时旋风同步停顿")
	game._process(0.31)
	if DisplayServer.get_name() != "headless":
		await capture("whirl")
		var foreground := await wind_pixels(48)
		game.status_canvas.hide()
		var behind := await wind_pixels(48)
		var crown := await wind_pixels(160)
		game.status_canvas.show()
		check(foreground > behind + 20, "近侧风带绕过身前")
		check(crown > 80, "背层风口升至角色头顶")
	var life: float = effect.life
	game.menu.show()
	game._process(0.5)
	game.menu.hide()
	check(effect.life == life, "菜单暂停旋风")
	game.player_foot += Vector2(60, 0)
	game._process(0.10)
	check(effect.position == ORIGIN, "离开原地后风柱停在命中点")
	game._process(0.36)
	check(game.effects.is_empty() and inside.hp == 28 and outside.hp == 60, "余风消退且不额外判伤")
	game.cooldowns.u = 0.0
	check(game.attack("u"), "可再次释放回旋斩")
	game.enter_region("post")
	check(game.effects.is_empty(), "切图清空旋风")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
