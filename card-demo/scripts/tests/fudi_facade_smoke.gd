extends "res://scripts/tests/fudi_progress_smoke.gd"
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Facade = preload("res://scripts/scenes/fudi_facade.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Lighting = preload("res://scripts/scenes/fudi_lighting.gd")

func paint(door: Vector2, distance: float) -> void:
	game.player_foot = door + Vector2(distance, 0)
	game.model.position = game.player_foot
	game.world_canvas.queue_redraw()
	await frames()
	await RenderingServer.frame_post_draw

func shot(rect: Rect2) -> Image:
	var center := Vector2i(game.world_to_screen(rect.get_center()))
	return root.get_texture().get_image().get_region(Rect2i(center + Vector2i(-85, 12), Vector2i(170, 72)))

func verify_snow(facade: Facade) -> void:
	var weather = game.get_node("Weather")
	weather.tick(12.0)
	var door := Buildings.entrance("refuge")
	await paint(door, 265)
	check(facade.surface.get_shader_parameter("snow") == 1.0, "归航营降雪十二秒后屋顶积雪")
	# Match the surface atlas one to one and hold sunlight constant.
	var layer := CanvasLayer.new()
	layer.layer = 500
	game.add_child(layer)
	var sample := Sprite2D.new()
	sample.centered = false
	sample.texture = facade.texture
	sample.scale = Vector2(480,336) / sample.texture.get_size()
	var surface: ShaderMaterial = facade.surface.duplicate()
	sample.material = surface
	layer.add_child(sample)
	var faces: Image = surface.get_shader_parameter("faces").get_image()
	var origin := Vector2i(surface.get_shader_parameter("cell")) * Vector2i(480,336)
	var counts := []
	var bare: Image
	for depth in [0.0, 0.65, 1.0]:
		surface.set_shader_parameter("snow", depth)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if depth == 0.0:
			bare = image
			continue
		var roof := 0
		var other := 0
		for y in 336:
			for x in 480:
				if image.get_pixel(x,y) == bare.get_pixel(x,y): continue
				if faces.get_pixel(origin.x+x,origin.y+y).b8 == 170: roof += 1
				else: other += 1
		check(other == 0, "立面与窗户不挂雪 " + str(depth))
		counts.append(roof)
	check(counts[1] > counts[0] and counts[0] > 0, "瓦面积雪随雪深增加")
	layer.queue_free()

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var facade: Facade
	for child in game.world_canvas.get_children():
		if child is Lighting: facade = child.facade
	check(Facade.OPENINGS.keys() == game.interiors.INITIAL.keys(), "仅开放完整室内的四座建筑掀顶")
	for id: String in Maps.IDS:
		var door := Buildings.entrance(id)
		var rect := Art.building_rect(id, door)
		var dawn := Facade.shadow_transform(rect, 6.0)
		var noon := Facade.shadow_transform(rect, 12.0)
		var dusk := Facade.shadow_transform(rect, 18.0)
		check(dawn.y.length() > noon.y.length() and dusk.y.length() > noon.y.length() and dawn.origin.x > noon.origin.x, "朝夕右投长影 " + id)
		check((dawn * Vector2.DOWN).is_equal_approx(noon * Vector2.DOWN), "根部固定 " + id)
		if DisplayServer.get_name() == "headless": continue
		game.enter_region(id)
		game.player_foot = door
		game._update_camera()
		await paint(door, 265)
		check(facade.visible and facade.texture == Art.BUILDINGS[id] and facade.surface.get_shader_parameter("lift") == 0.0, "远看屋顶完整 " + id)
		var closed := shot(rect)
		await paint(door, 165)
		var rise: float = facade.surface.get_shader_parameter("lift")
		await paint(door, 0)
		if id in Facade.OPENINGS:
			check(rise > 0.0 and rise < 1.0 and facade.surface.get_shader_parameter("lift") == 1.0, "中途掀开与近门全开 " + id)
			check(facade.surface.get_shader_parameter("room") == game.interiors.ART[id] and shot(rect).get_data() != closed.get_data(), "显露相应室内 " + id)
			check(game.interaction_target().get("kind") == "interior" and not game.interiors.active, "门前仍按 E 进入 " + id)
		else:
			check(rise == 0.0 and facade.surface.get_shader_parameter("lift") == 0.0, "其他地标无掀顶 " + id)
		if id == "refuge": await verify_snow(facade)
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
