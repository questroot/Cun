extends "res://scripts/tests/fudi_progress_smoke.gd"

const Shadow := preload("res://scripts/scenes/fudi_hero_shadow.gd")
const OPEN := Vector2(1220, 1670)
const CANOPY := Vector2(1280, 860)
const SHADE := Vector2(1280, 1020)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	check(Shadow.cover("grove", OPEN, 0, 12) == Vector2.ZERO, "灶街空地上没有遮蔽")
	var shade := Shadow.cover("post", SHADE, 0, 12)
	check(Maps.walkable("post", SHADE) and shade.x > 0.7 and shade.y == 0.0, "树前落影压淡人影，但不遮挡主角")
	check(Maps.walkable("post", CANOPY) and Shadow.cover("post", CANOPY, 0, 12).y > 0.7, "邮驿树后可通行，有树冠遮挡")
	check(Shadow.cover("post", SHADE, 3, 12).x < shade.x, "冬树落叶后空隙透光")
	var house := Shadow.Art.building_rect("grove", Shadow.Buildings.entrance("grove"))
	var under_roof := Shadow.Facade.shadow_transform(house, 9) * Vector2(0.5, 0.55)
	check(Shadow.cover("grove", under_roof, 0, 9).x > 0.5, "复用建筑随日照投影")
	var tree := Shadow.Landscape.scenery_rect("pine", OPEN)
	var morning := Shadow.Landscape.shadow_transform(tree, Shadow.Art.sun_height(7))
	var noon := Shadow.Landscape.shadow_transform(tree, Shadow.Art.sun_height(12))
	check(morning.y.length() > noon.y.length() and (morning * Vector2(0.5, 0.97)).is_equal_approx(noon * Vector2(0.5, 0.97)), "早长午短，树根不漂移")
	var direction := -Shadow.Art.shadow_projection(OPEN, 1.0).y.normalized()
	var house_shadow := Shadow.Facade.shadow_transform(house, 9)
	check(direction.is_equal_approx(-noon.y.normalized()) and direction.is_equal_approx(-house_shadow.y.normalized()), "树、房屋与人物朝同一方向投影")
	if DisplayServer.get_name() != "headless": await check_render()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)

func ground(visible: bool) -> Image:
	game.model.visible = visible
	game.world_canvas.queue_redraw()
	await frames(2)
	await RenderingServer.frame_post_draw
	var point := Vector2i(game.world_to_screen(game.player_foot))
	return root.get_texture().get_image().get_region(Rect2i(point + Vector2i(-40, 0), Vector2i(170, 90)))

func check_render() -> void:
	var weather = game.get_node("Weather")
	weather.tick(80)
	check(game.field_sun() > 0.0, "标准画面白天绘制地物投影")
	game.set_smooth_graphics(true)
	check(game.field_sun() == 0.0, "流畅画面关闭地物长影")
	game.set_smooth_graphics(false)
	game.states.grove.enemies.clear()
	game.get_node("Chests").regions.grove.clear()
	game.player_foot = OPEN
	game.model.position = OPEN
	game._update_camera()
	var cast := Rect2i(56, 26, 106, 56)
	var contact := Rect2i(18, 4, 44, 4)
	var clear := await ground(false)
	var day := await ground(true)
	check(clear.get_region(cast).get_data() != day.get_region(cast).get_data(), "白天朝右下投影")
	var item := "w05-bone-halberd"
	game.inventory[item] = 1
	game.equipment.equip_item(item)
	var armed := await ground(true)
	check(armed.get_region(cast).get_data() != day.get_region(cast).get_data(), "换长戟后投影同步")
	game.model.update_movement(Vector2.RIGHT, 0.1)
	var walking := await ground(true)
	check(walking.get_region(cast).get_data() != armed.get_region(cast).get_data(), "步态投影随当前帧更新")
	game.model.strike("j", Vector2.RIGHT, 1)
	var strike := await ground(true)
	check(strike.get_region(cast).get_data() != walking.get_region(cast).get_data(), "攻击姿态投影随当前帧更新")
	game.model.reset_strike()
	game.enter_region("post")
	game.player_foot = CANOPY
	game.model.position = CANOPY
	game._update_camera()
	await ground(true)
	check(game.model.self_modulate.a > 0.6 and game.model.self_modulate.a < 0.8, "树冠下仍保留可辨轮廓")
	await capture("tree-cover")
	game.enter_region("grove")
	game.player_foot = OPEN
	game.model.position = OPEN
	game._update_camera()
	weather.tick(132.5)
	check(game.field_sun() == 0.0, "午夜关闭地物长影")
	clear = await ground(false)
	var night := await ground(true)
	check(clear.get_region(cast).get_data() == night.get_region(cast).get_data(), "夜里不残留太阳投影")
	check(clear.get_region(contact).get_data() != night.get_region(contact).get_data(), "夜里保持脚底接触影")
	check(game.model.self_modulate == Color.WHITE, "跨图离开树冠恢复原色")
