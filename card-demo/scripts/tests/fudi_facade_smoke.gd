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

func verify_streets(lighting: Lighting) -> void:
	var old: Dictionary = game.persistence.capture()
	old.region = "grove"
	old.regions.grove.foot = Vector2(2265, 1196)
	old.regions.post.foot = Vector2(2000, 956)
	old.regions.archive.chests[0].position = Vector2(2740, 785)
	old.regions.grove.pickups.append({"item": "wood", "position": old.regions.grove.foot, "monster_drop": true})
	old.wander_region = "grove"
	old.wander_foot = Vector2(2184, 1176)
	game.persistence.apply(old)
	check(Maps.walkable("grove", game.player_foot) and Maps.walkable("post", game.states.post.foot), "旧档当前及异地站位移至楼前")
	check(Maps.walkable("grove", game.npcs.wander_foot, 20) and not game.npcs.wander_foot.is_equal_approx(old.wander_foot), "旧巡游者移出新墙体")
	check(Maps.walkable("archive", game.get_node("Chests").regions.archive[0].position) and Maps.walkable("grove", game.states.grove.pickups.back().position), "旧箱和掉落物可在门前取得")
	var viewpoints := {"grove": Vector2(525, 1220), "post": Vector2(1925, 1265), "ruins": Vector2(1930, 1030), "archive": Vector2(2575, 1050)}
	for id: String in Maps.TOWNS:
		var bases: Array = Maps.MAPS[id].bases
		var blocks: Array = Maps.Art.BLOCKS[id]
		var clear := true
		for i in blocks.size():
			var base: Rect2 = bases[i]
			var rect: Rect2 = blocks[i][1]
			clear = clear and not Maps.walkable(id, base.get_center()) and rect.encloses(base)
			for x: float in [base.position.x, base.get_center().x, base.end.x]:
				clear = clear and Maps.walkable(id, Save.street_landing(id, Vector2(x, base.get_center().y)))
			for pickup: Dictionary in game.states[id].pickups:
				if not pickup.has("monster_drop") and rect.has_point(pickup.position): clear = false
		check(clear, id + " 街坊碰撞位于楼内，门前三处可落脚且不盖住采集点")
		game.enter_region(id)
		game.player_foot = viewpoints[id]
		game.model.position = game.player_foot
		game._update_camera()
		game._refresh_ui()
		game.world_canvas.queue_redraw()
		await capture("street_" + id)
		var shown := 0
		for i in blocks.size():
			var house: Facade = lighting.street.get_child(i)
			if not house.is_visible_in_tree(): continue
			if house.texture == Art.BUILDINGS[blocks[i][0]] and house.position == blocks[i][1].position: shown += 1
		check(shown >= 1, id + " 沿街可见对应建筑")
		var first: Rect2 = blocks[0][1]
		game.player_foot = first.position + first.size * Vector2(0.5, 0.15)
		game._update_camera()
		await paint(game.player_foot, 0)
		var roof: Facade = lighting.street.get_child(0)
		check(roof.visible and roof.surface.get_shader_parameter("fade") > 0.5, id + " 行至屋后临街屋檐淡出")
	game.enter_region("quarry")
	game.world_canvas.queue_redraw()
	await frames()
	check(not lighting.street.visible, "离开城镇清除街景")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var lighting: Lighting
	for child in game.world_canvas.get_children():
		if child is Lighting: lighting = child
	var facade := lighting.facade
	check(Facade.OPENINGS.size() == 10 and Facade.OPENINGS.has_all(Maps.IDS), "十座可进入建筑均有掀顶区域")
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
		check(rise > 0.0 and rise < 1.0 and facade.surface.get_shader_parameter("lift") == 1.0, "中途掀开与近门全开 " + id)
		check(facade.surface.get_shader_parameter("room") == game.interiors.ART[id] and shot(rect).get_data() != closed.get_data(), "显露相应室内 " + id)
		check(game.interaction_target().get("kind") == "interior" and not game.interiors.active, "门前仍按 E 进入 " + id)
		if id == "refuge": await verify_snow(facade)
	if DisplayServer.get_name() != "headless": await verify_streets(lighting)
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
