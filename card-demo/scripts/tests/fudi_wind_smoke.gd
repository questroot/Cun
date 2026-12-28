extends "res://scripts/tests/fudi_progress_smoke.gd"

const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")
const STANDS := [["grove", 0], ["quarry", 0], ["kilnwood", 0], ["snowridge", 0],
	["wetland", 0], ["wetland", 1], ["grove", 1]]
var sample: Node2D
var weather
var crowns: Array[Rect2i] = []
var roots: Array[Rect2i] = []

# Isolate the actual scenery drawing from animated rain, water and light.
func paint() -> void:
	var wind := Art.wind_strength(weather.climates.causeway)
	for i in STANDS.size():
		var id: String = STANDS[i][0]
		var point: Vector2 = Landscape.SCENERY[id][STANDS[i][1]][1] * Maps.MAPS[id].size
		var foot := Vector2(150 + 300 * (i % 4), 220 + 240 * floori(i / 4.0))
		sample.draw_set_transform(foot / game.WORLD_ZOOM - point, 0)
		Landscape.draw_scenery(sample, id, Rect2(point - Vector2.ONE, 2 * Vector2.ONE), weather.elapsed, wind)
		crowns.append(Rect2i(foot - Vector2(125, 210), Vector2(250, 182)))
		roots.append(Rect2i(foot - Vector2(125, 18), Vector2(250, 40)))
	sample.draw_set_transform(Vector2.ZERO)
	for i in Art.plant_rows.size():
		for stage in 3:
			var foot := Vector2(100 + i * 100, 555 + stage * 66)
			Art.draw_plant(sample, Art.plant_rows[i], foot / game.WORLD_ZOOM, stage, weather.elapsed, wind)
			crowns.append(Rect2i(foot - Vector2(34, 56), Vector2(68, 42)))
			roots.append(Rect2i(foot - Vector2(34, 14), Vector2(68, 22)))

func pixels() -> Image:
	crowns.clear()
	roots.clear()
	sample.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func check_motes(expected: bool, label: String) -> void:
	var center := Vector2i(game.world_to_screen(game.player_foot))
	var area := Rect2i(center - Vector2i(178, 212), Vector2i(356, 290))
	weather.motes.show()
	await frames(2)
	await RenderingServer.frame_post_draw
	var shown := root.get_texture().get_image().get_region(area)
	weather.motes.hide()
	await RenderingServer.frame_post_draw
	var hidden := root.get_texture().get_image().get_region(area)
	check((shown.get_data() != hidden.get_data()) == expected, label)

func compare_frames() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 500
	game.add_child(layer)
	var backdrop := ColorRect.new()
	backdrop.size = root.size
	backdrop.color = Color("#2d323d")
	layer.add_child(backdrop)
	sample = Node2D.new()
	sample.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sample.scale = Vector2.ONE * game.WORLD_ZOOM
	layer.add_child(sample)
	sample.draw.connect(paint)
	var first := await pixels()
	var moved := {}
	var anchored := true
	for step in 8:
		weather.tick(0.3)
		var frame := await pixels()
		for i in crowns.size():
			if first.get_region(crowns[i]).get_data() != frame.get_region(crowns[i]).get_data():
				moved[i] = true
			anchored = anchored and first.get_region(roots[i]).get_data() == frame.get_region(roots[i]).get_data()
	check(moved.size() == 40, "七种景物与十一种药草三阶段都有摆动 %d/40" % moved.size())
	check(anchored, "树根、投影和药圃土壤逐像素静止")
	game.menu.show()
	var paused := await pixels()
	weather.tick(0.9)
	var later := await pixels()
	check(paused.get_data() == later.get_data(), "菜单暂停风动")
	game.menu.hide()
	return layer

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.enter_region("causeway")
	weather = game.get_node("Weather")
	var point := Vector2(960, 812)
	var wind := Art.wind_strength(weather.climates.causeway)
	var bend := Art.sway(point, 1.0, wind)
	check(absf(bend) > absf(Art.sway(point, 1.0, Art.wind_strength("rain"))), "疾风比润雨更强")
	check(bend != Art.sway(point + Vector2(350, 0), 1.0, wind), "风沿地面依次掠过不同位置")
	check(Art.sway(point, 1.0, 0) == 0 and Art.sway(point, 3.0, 0) == 0, "小地图零风力静止")
	if DisplayServer.get_name() != "headless":
		var layer := await compare_frames()
		layer.queue_free()
		game.enter_region("refuge")
		game.player_foot = Vector2(1320, 720)
		game.model.position = game.player_foot
		game._update_camera()
		weather.tick(95.0 - weather.elapsed)
		await check_motes(true, "晴天松树飘叶")
		weather.tick(85.0)
		await check_motes(true, "入夜林间有萤火")
		game.set_smooth_graphics(true)
		await check_motes(false, "流畅档停用微粒")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
