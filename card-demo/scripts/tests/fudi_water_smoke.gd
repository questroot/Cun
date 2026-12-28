extends "res://scripts/tests/fudi_progress_smoke.gd"

const Routes = preload("res://scripts/scenes/fudi_routes.gd")
const POOL := Vector2(1525, 2730)
const CHANNEL := Vector2(2490, 1232)
var weather
var sample: TextureRect
var backdrop: ColorRect

# Draw only the actual terrain material. Lanterns, falling rain and actors
# must not count as water movement or change a static bridge sample.
func pixels(point: Vector2, chart: bool) -> Image:
	var ground: TextureRect = game.minimap.terrain if chart else game.ground
	var area := Rect2i(Vector2i.ZERO, Vector2i(ground.size) if chart else Vector2i(120, 72))
	sample.material = ground.material
	sample.texture = ground.texture
	sample.texture_filter = ground.texture_filter if chart else game.world_canvas.texture_filter
	sample.size = ground.size
	sample.scale = Vector2.ONE if chart else Vector2.ONE * game.WORLD_ZOOM
	sample.position = Vector2.ZERO if chart else Vector2(area.get_center()) - point * game.WORLD_ZOOM
	game.world_canvas.queue_redraw()
	await frames(2)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(area)

func motion(point: Vector2, moving: bool, label: String, chart := false) -> void:
	if DisplayServer.get_name() == "headless": return
	var a := await pixels(point, chart)
	weather.tick(0.9)
	if chart: backdrop.color = Color.BLACK # Detect even faint leaks through the original WebP alpha.
	var b := await pixels(point, chart)
	var changed := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y): changed += 1
	var active := changed * 2 > a.get_width() * a.get_height()
	check(active if moving else changed == 0, "%s · 变化 %d 像素" % [label, changed])

func use_route(point: Vector2) -> void:
	game.player_foot = point
	game.interact()

func check_paving(terrain: ShaderMaterial) -> void:
	game.enter_region("grove")
	var street := Vector2(2793, 1050)
	var dry: Image
	if DisplayServer.get_name() != "headless": dry = await pixels(street, false)
	for moment: Array in [[0, 0.0], [3, 0.5], [6, 1.0], [75, 1.0], [95, 0.5], [115, 0.0]]:
		weather.tick(moment[0] - weather.elapsed)
		game.world_canvas.queue_redraw()
		await frames(3)
		check(is_equal_approx(terrain.get_shader_parameter("wetness"), moment[1]), "石板湿度 %ds" % moment[0])
		if dry and moment[0] in [6, 115]:
			var current := await pixels(street, false)
			check((dry.get_data() == current.get_data()) == (moment[0] == 115), "石板积水与干燥 %ds" % moment[0])
	game.enter_region("wetland")
	await frames(3)
	check(terrain.get_shader_parameter("wetness") == 1.0, "润雨转雷雨，切图时维持湿润")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var layer := CanvasLayer.new()
	layer.layer = 500
	game.add_child(layer)
	backdrop = ColorRect.new()
	backdrop.size = game.minimap.terrain.size
	layer.add_child(backdrop)
	sample = TextureRect.new()
	sample.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.add_child(sample)
	weather = game.get_node("Weather")
	var terrain: ShaderMaterial = game.ground.material
	for id: String in Maps.Art.PAINTED_REGIONS:
		game.enter_region(id)
		var shore: Texture2D = terrain.get_shader_parameter("shore")
		check(shore.resource_path.ends_with("/%s-shore.png" % id) and shore.get_size() == Vector2(768, 512)
			and terrain.get_shader_parameter("painting") == game.ground.texture, "原画与岸线匹配 " + id)

	game.enter_region("wetland")
	await motion(POOL, true, "湿地浅水流动")
	await motion(Vector2(835, 1470), false, "原有道路静止")
	await motion(Vector2(1215, 2205), false, "新增支路静止")
	game.menu.show()
	var paused: float = weather.elapsed
	weather.tick(1.0)
	await motion(POOL, false, "菜单暂停水面")
	check(weather.elapsed == paused, "菜单冻结天气时钟")
	game.menu.hide()
	check(not Maps.walkable("wetland", Routes.AMBUSH.wetland), "开闸前浅滩不可通行")
	use_route(Routes.SLUICE)
	check(Maps.walkable("wetland", Routes.AMBUSH.wetland) and terrain.get_shader_parameter("open_path"), "开闸后地表与通路同步")
	await motion(Routes.AMBUSH.wetland, true, "退水后浅滩保留薄水波")
	await motion(Vector2.ZERO, false, "开闸后小地图静止且不透底", true)
	var rain := {"rain": 0.55, "storm": 1.0, "fog": 0.0}
	for climate: String in rain:
		if climate != "rain": weather.tick(weather.Ecology.PERIOD)
		game.world_canvas.queue_redraw()
		await frames(3)
		check(weather.climates.wetland == climate and is_equal_approx(terrain.get_shader_parameter("rain"), rain[climate]), "雨圈随天气变化 " + climate)

	game.enter_region("causeway")
	await motion(Vector2(3690, 2710), true, "深河流动")
	check(not Maps.walkable("causeway", CHANNEL), "架桥前河槽不可通行")
	await motion(CHANNEL, true, "修桥前桥下河水流动")
	use_route(Routes.TIMBER)
	use_route(Routes.CROSSING)
	check(Maps.walkable("causeway", CHANNEL) and terrain.get_shader_parameter("open_path"), "架桥后河槽变为通路")
	await motion(CHANNEL, false, "木桥覆盖水面，桥面静止")
	game.enter_region("snowridge")
	check(terrain.get_shader_parameter("snowridge"), "切入雪岭使用冰面材质")
	check(terrain.get_shader_parameter("painting").resource_path.ends_with("/snowridge.webp"), "雪岭雪景原画与冰面材质同步载入")
	await motion(Vector2(3952, 1836), false, "雪岭冰面静止")
	weather.elapsed = 0.0
	await check_paving(terrain)
	game.enter_region("post")
	await frames(3)
	check(terrain.get_shader_parameter("wind") == 1.0, "旧城邮驿的背景树冠与独立草木共用疾风")
	if DisplayServer.get_name() != "headless":
		var blossom := Vector2(188, 325)
		var first := await pixels(blossom, false)
		weather.tick(0.9)
		var second := await pixels(blossom, false)
		check(first.get_data() != second.get_data(), "原画花树随风摆动")
		await motion(Vector2(3518, 145), false, "屋顶不跟着树冠摆动")
		await motion(Vector2.ZERO, false, "疾风下小地图静止", true)
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
