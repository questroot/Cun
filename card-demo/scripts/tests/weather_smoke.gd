extends SceneTree
const Ecology = preload("res://scripts/scenes/weather_ecology.gd")
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const MaterialArt = preload("res://scripts/scenes/fudi_material_art.gd")
const Lighting = preload("res://scripts/scenes/fudi_lighting.gd")
var checks := 0
var failures := 0
var game
var weather

func _initialize() -> void:
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	call_deferred("run_checks")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", message])

func frames() -> void:
	for i in range(3):
		await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	game.model.position = game.player_foot
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await frames()
	await RenderingServer.frame_post_draw
	var path := "user://weather_%s.png" % label
	check(root.get_texture().get_image().save_png(path) == OK, "真实渲染截图: " + label)
	print("WEATHER_CAPTURE: " + ProjectSettings.globalize_path(path))

func open_fudi() -> void:
	if current_scene != null:
		current_scene.free()
	game = load("res://scenes/Fudi.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	await frames()
	weather = game.get_node("Weather")

func check_graphics_modes() -> void:
	var scene_light: Lighting
	for child in game.world_canvas.get_children():
		if child is Lighting: scene_light = child
	var terrain: ShaderMaterial = game.ground.material
	var light := scene_light.lighting
	var bosses = game.get_node("Bosses")
	var boss: Dictionary = bosses.bosses.H02
	check(not game.smooth_graphics, "默认使用标准画面")
	for i in 64: game._tick_hints(1.0 / 32)
	for i in 59: game._tick_hints(1.0 / 58)
	for i in 64: game._tick_hints(1.0 / 32)
	check(game.graphics_button.text == "画面性能：标准", "短暂掉帧和接近六十帧的波动不触发建议")
	for i in 32: game._tick_hints(1.0 / 32)
	game.toggle_menu()
	check(game.menu.visible and not game.smooth_graphics and game.graphics_button.text == "画面性能：标准 · 建议流畅", "持续低帧只在菜单建议流畅，不自动降档")
	game.close_menu()
	for i in 64: game._tick_hints(1.0 / 64)
	check(game.graphics_button.text == "画面性能：标准", "稳定恢复后撤去流畅建议")
	for i in 96: game._tick_hints(1.0 / 32)
	game.player_foot = boss.home
	game._update_camera()
	var step := Vector2(0, -1200)
	var stop: Vector2 = game.move_world(boss.home, step)
	var mask: PackedByteArray = game.fog.mask.get_data()
	game.set_smooth_graphics(true)
	for i in 96: game._tick_hints(1.0 / 32)
	check(game.graphics_button.text == "画面性能：流畅", "流畅档不重复建议切换")
	await frames()
	check(not light.get_shader_parameter("water") and not light.get_shader_parameter("relief") and terrain.get_shader_parameter("wind") == 0.0 and terrain.get_shader_parameter("rain") == 0.0, "流畅档停用反射、浮雕、风动和雨圈")
	for i in 12: scene_light._light(boss.home, 240, 1)
	check(scene_light.lights.size() == 8, "流畅档同时最多八盏灯")
	check(stop != boss.home + step and game.move_world(boss.home, step) == stop and game.fog.mask.get_data() == mask, "切换画面保持碰撞落点和迷雾")
	game.set_smooth_graphics(false)
	for i in 32: game._tick_hints(1.0 / 32)
	check(game.graphics_button.text == "画面性能：标准", "切回标准后重新计时，不沿用原先低帧记录")
	await frames()
	check(light.get_shader_parameter("water") and light.get_shader_parameter("relief") and is_equal_approx(terrain.get_shader_parameter("wind"), 0.6) and is_equal_approx(terrain.get_shader_parameter("rain"), 0.55), "原地切回标准档恢复润雨与光照")
	game.boss_room.enter("H02")
	game.player_foot = boss.home
	game._update_camera()
	bosses.begin_move(boss, 0)
	var warning: Array = bosses.play_visible().visible_warnings
	game.set_smooth_graphics(true)
	await frames()
	check(warning.size() == 1 and bosses.play_visible().visible_warnings == warning, "切换画面不改变首领预警范围")
	game.hurt_timer = 0
	bosses.tick(boss.windup)
	check(game.health == 100 - bosses.Skills.MOVES.H02[0].damage, "流畅档首领预警结束照常判伤")
	game.set_smooth_graphics(false)
	game.enter_region("refuge")
	weather.tick(12.0)
	var start := Vector2(2680, 2230)
	var end := start + Vector2(200, 0)
	weather.walk(start, end)
	var marks: int = weather.tracks.size()
	weather.reset_tracks()
	game.set_smooth_graphics(true)
	weather.walk(start, end)
	check(marks > 0 and weather.tracks.size() * 2 == marks, "同一段雪地流畅档足迹减半")
	game.set_smooth_graphics(false)

func run_checks() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Weather-"):
		printerr("Weather checks require an isolated Cun-Weather-* save directory.")
		quit(2)
		return
	await frames()
	var data = root.get_node("DataManager")
	data.write_save()
	var saved := FileAccess.get_file_as_string(data.SAVE_PATH)
	var progress: Dictionary = data.save_data.duplicate(true)
	await open_fudi()
	check(weather.initialized and weather.elapsed == 0, "独立天气模块初始化，暂停父场景不推进")
	check(weather.garden.get_parent() == game.ground and weather.garden.z_index == 0, "药圃与地面共用场景光照")
	var art_ok := MaterialArt.HERBS.size() == 11 and MaterialArt.PLANTS.get_size() == Vector2(96, 352)
	for item: String in MaterialArt.HERBS:
		art_ok = art_ok and Catalog.ITEMS[item].get("icon") == MaterialArt.HERBS[item]
	check(art_ok, "11种背包药材图标保留，地面使用三阶段植株图集")
	check(MaterialArt.PROPS.get_size() == Vector2(768, 48) and MaterialArt.RESOURCES.size() == 11, "地面资源与场景道具图集尺寸正确")
	var initial := {}
	for id: String in Maps.IDS:
		initial[id] = weather.climates[id]
		check(weather.plots[id].size() == 6 and game.remaining_resources(id) == Catalog.REGIONS[id].resources, "初始野生资源保留，新增六处幼苗: " + id)
		for plot: Dictionary in weather.plots[id]:
			check(Maps.walkable(id, plot.position, 55) and plot.position.distance_to(Maps.MAPS[id].spawn * Maps.MAPS[id].size) >= 400, "药圃可达且远离安全出生点: " + id + "/" + str(plot.item))
		if id in Maps.TOWNS:
			check(game.states[id].enemies.is_empty(), "城镇不生成天气守卫: " + id)
		else:
			var weather_config: Dictionary = Ecology.WEATHER[weather.climates[id]]
			check(game.states[id].enemies[0].name == weather_config.monster and game.states[id].enemies[0].hp == weather_config.hp, "守卫匹配当地天气及生命属性: " + id)
		game.enter_region(id)
		game.player_foot = weather.plots[id][0].position + Vector2(60, 0)
		game._update_camera()
		await capture("initial_" + id)
	game.enter_region("grove")
	check(initial.size() == Maps.IDS.size() and initial.grove == "rain" and initial.refuge == "snow" and initial.causeway == "wind" and initial.archive == "fog", "十地初始化各自的气候，保留原有开局配置")
	check(Ecology.weather_at("grove", 74.99) == "rain" and Ecology.weather_at("grove", 75) == "clear" and Ecology.weather_at("grove", 225) == "rain", "天气轮换边界与循环正确")
	weather.tick(30)
	var plot: Dictionary = weather.plots.grove[0]
	check(plot.ripe and game.states.grove.pickups.has(plot.pickup), "雨属性草药生长成熟，生成真实采集物")
	check(weather.plots.quarry[4].growth == 0 and not weather.plots.quarry[4].ripe, "石缝苔在炎阳停止生长")
	check(weather.plots.post[0].ripe and weather.plots.ruins[0].ripe and weather.plots.refuge[0].ripe, "非当前地图仍按各自气候生长")
	# Stand beside the crop so the hero does not obscure the ground during comparison.
	game.player_foot = plot.position + Vector2(96, 0)
	game._update_camera()
	await capture("rain_garden")
	if DisplayServer.get_name() != "headless":
		var foot: Vector2 = game.world_to_screen(plot.position)
		var plant_area := Rect2i(Vector2i(foot) - Vector2i(24, 60), Vector2i(48, 58))
		var plant_base := Vector2i(foot) + Vector2i(0, 10)
		var with_garden := root.get_texture().get_image()
		weather.garden.hide()
		await frames()
		await RenderingServer.frame_post_draw
		var without_garden := root.get_texture().get_image()
		weather.garden.show()
		check(with_garden.get_region(plant_area).get_data() != without_garden.get_region(plant_area).get_data() and with_garden.get_pixelv(plant_base) == without_garden.get_pixelv(plant_base), "成熟植株真实渲染且脚下不绘制底圈")
	game.player_foot = plot.position
	var before: int = game.inventory[plot.item]
	game._collect_nearby()
	check(game.inventory[plot.item] == before + 1, "成熟植物采集进现有材料行囊")
	weather.tick(1)
	check(not plot.ripe and plot.harvests == 1 and is_equal_approx(plot.growth, 1.3), "春季采集后幼苗按 130% 速度重新生长")
	weather.tick(17)
	check(plot.ripe and plot.harvests == 1, "适生天气下可再次成熟")
	var count: int = game.states.grove.pickups.size()
	weather.tick(1)
	check(game.states.grove.pickups.size() == count, "未采集的成熟药材不重复堆积")
	var elapsed_before: float = weather.elapsed
	game.tools.open_map()
	weather.tick(20)
	check(weather.elapsed == elapsed_before, "地图打开暂停天气与植物生长")
	game.tools.atlas.select_region("quarry")
	await capture("atlas_climate")
	game.tools.atlas.close()
	game.dialogue.show()
	weather.tick(20)
	check(weather.elapsed == elapsed_before, "人物对话暂停生态")
	game.dialogue.hide()
	game.open_journal()
	weather.tick(20)
	check(weather.elapsed == elapsed_before, "行囊打开暂停生态")
	game.journal.hide()
	game.tools.confirm.show()
	weather.tick(20)
	check(weather.elapsed == elapsed_before, "切换确认暂停生态")
	game.tools.confirm.hide()
	var enemy: Dictionary = game.states.refuge.enemies[0]
	enemy.hp = 45
	game.states.refuge.enemies.remove_at(1)
	var enemies_before: int = game.states.refuge.enemies.size()
	weather.tick(75 - weather.elapsed)
	check(weather.climates.grove == "clear" and weather.climates.refuge == "clear" and weather.climates.quarry == "wind", "十地同步轮换但各自遵循气候表")
	check(enemy.hp == 26 and enemy.max_hp == 52 and game.states.refuge.enemies.size() == enemies_before, "天气转换保留守卫受伤比例，不复活已清除守卫")
	check(enemy.speed == 80 and enemy.damage == 8, "天气改变实际移动与攻击配置")
	weather.tick(10)
	check(weather.plots.quarry[4].growth == 13, "炎阳转疾风后石缝苔按春季速度恢复生长")
	var grove_growth: float = weather.plots.grove[0].growth
	game.enter_region("refuge")
	game.enter_region("grove")
	check(weather.elapsed == 85 and weather.plots.grove[0].growth == grove_growth, "往返地图保留天气与药圃进度")
	# Combat uses weather stats; controlled fixtures avoid unrelated enemies/pickups.
	game.enter_region("refuge")
	game.player_foot = Vector2(1800, 1200)
	game.states.refuge.enemies = [game.Guards.create(game.player_foot, "melee").merged({"hp": 80, "max_hp": 80, "damage": 15, "speed": 60.0, "flash": 0.0, "drop": "warmflower"}, true)]
	game.states.refuge.enemies[0].merge({"guard_phase": "windup", "guard_left": 0.001, "guard_target": game.player_foot}, true)
	game.hurt_timer = 0
	game._process(0.1)
	check(game.health == 85, "熔火怪蓄力攻击实际伤害为15")
	game.states.refuge.enemies[0].position = game.player_foot + Vector2(120, 0)
	var enemy_start: Vector2 = game.states.refuge.enemies[0].position
	game.states.refuge.enemies[0].guard_phase = "idle"
	game._process(0.1)
	check(is_equal_approx(enemy_start.distance_to(game.states.refuge.enemies[0].position), 6.0), "熔火怪实际按60移速追击")
	var loot_before: int = game.remaining_resources("refuge").get("warmflower", 0)
	# Keep the weather-material assertion deterministic under random equipment loot.
	var probe := RandomNumberGenerator.new()
	probe.seed = 20261019
	for i in range(1000):
		var state := probe.state
		if not game.Loot.roll_monster("refuge", probe).is_empty():
			game.loot_rng.state = state
			break
	game.states.refuge.enemies[0].hp = 0
	game._remove_dead()
	check(game.remaining_resources("refuge").get("warmflower", 0) == loot_before + 1, "击败属性怪掉落对应植物材料")
	game._remove_dead()
	check(game.remaining_resources("refuge").get("warmflower", 0) == loot_before + 1, "重复清理死亡列表不重复掉落")
	weather.tick(100)
	check(weather.climates.grove == "fog", "跨越气候边界正确分段推进")
	var dew: Dictionary = weather.plots.grove[2]
	check(dew.ripe, "分段结算后适生植物成熟")
	for id: String in Maps.IDS:
		game.enter_region(id)
		game.player_foot = weather.plots[id][0].position
		game._update_camera()
		await capture(id)
	game.finished = true
	elapsed_before = weather.elapsed
	weather.tick(100)
	check(weather.elapsed == elapsed_before, "死亡或胜利结算暂停天气")
	await open_fudi()
	check(weather.elapsed == 0 and not weather.plots.grove[0].ripe and game.inventory.bloodgrass == 0, "重开重置天气、幼苗和当局材料")
	# Harvest a plant just before its climate becomes unsuitable: progress must pause.
	weather.tick(74)
	var dew_plot: Dictionary = weather.plots.grove[2]
	game.player_foot = dew_plot.position
	game._collect_nearby()
	weather.tick(2)
	check(is_equal_approx(dew_plot.growth, 1.3) and not dew_plot.ripe, "跨天气长帧仅累计适生的一秒，不适生保留进度")
	weather.tick(74)
	check(is_equal_approx(dew_plot.growth, 1.3), "晴光期青露叶保持已有生长进度")
	weather.tick(1)
	check(is_equal_approx(dew_plot.growth, 2.6), "进入灵雾后从原进度继续生长")
	game.set_process(true)
	await frames()
	game.set_process(false)
	check(weather.elapsed > 151 and weather.elapsed < 152, "真实场景逐帧自动推进天气，无需手动触发")
	await open_fudi()
	await check_graphics_modes()
	check(data.save_data == progress and FileAccess.get_file_as_string(data.SAVE_PATH) == saved, "天气、生长、掉落与重开均不修改灵伴存档")
	print("WEATHER_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	await create_timer(0.15).timeout
	quit(1 if failures else 0)
