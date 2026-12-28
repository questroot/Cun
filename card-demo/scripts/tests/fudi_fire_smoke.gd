extends "res://scripts/tests/fudi_progress_smoke.gd"

const Skills = preload("res://scripts/scenes/boss_skills.gd")
const Ecology = preload("res://scripts/scenes/weather_ecology.gd")
const CENTER := Vector2(1920, 850)
var bell: Dictionary
var keeper: Dictionary

func stage() -> void:
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.enter_region("quarry")
	game.player_foot = CENTER
	game.model.position = CENTER
	game._update_camera()
	game.states.quarry.enemies.resize(3)
	for i in 3:
		game.states.quarry.enemies[i].position = CENTER + Vector2(-585 + i * 190, 0)
	bell = game.get_node("Bosses").bosses.H06
	game.get_node("Chests").regions.quarry.resize(1)
	var chest: Dictionary = game.get_node("Chests").regions.quarry[0]
	keeper = bell.duplicate(true)
	keeper.merge({"art": "H06", "cast_fx": {}, "position": CENTER + Vector2(256, 82)}, true)
	chest.merge({"state": "guarding", "mutated": true, "boss": keeper, "position": keeper.position + Vector2(102, 40)}, true)
	game.loot_glint_time = 0.32
	game.world_canvas.queue_redraw()

func windup(progress: float) -> void:
	for enemy: Dictionary in game.current_guards():
		enemy.guard_phase = "windup"
		enemy.guard_left = (1.0 - progress) * game.Guards.WINDUP[enemy.behavior]
		enemy.guard_direction = Vector2(1, 1).normalized()
		enemy.guard_target = enemy.position + enemy.guard_direction * 45
	var boss := bell if game.boss_room.active else keeper
	Skills.lock(boss, game.player_foot)
	boss.windup = (1.0 - progress) * Skills.current(boss).windup
	game.world_canvas.queue_redraw()

func flame_pixels(image: Image, position: Vector2) -> int:
	var foot: Vector2i = game.world_to_screen(position)
	var area := Rect2i(foot - Vector2i(88, 200), Vector2i(176, 188))
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var color := image.get_pixel(x, y)
			if (color.to_rgba32() >> 8) in [0xf0521a, 0xff8924, 0xffc244, 0xffe57c, 0xfff6bc]:
				count += 1
	return count

func hero_stage() -> void:
	await open_game()
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies.clear()
	game.get_node("Chests").regions.kilnwood.clear()
	game.player_foot = Vector2(1245, 975)
	game.facing = Vector2.RIGHT
	game.model.position = game.player_foot
	game._update_camera()
	game.cooldowns.o = 0.0
	for item: String in game.Loot.SETS.s2 + ["w01-ashen-echo"]:
		game.inventory[item] = 1

func hero_fire(render: bool) -> void:
	await hero_stage()
	var fx = game.equipment.effects
	check(game.attack("j") and fx.flame_left == 0.0, "未装备火系物品，普攻无背焰")
	game._process(0.82)
	for i in 4:
		game.equipment.equip_item(game.Loot.SETS.s2[i])
	check(game.attack("o") and fx.flame_left > 0.58, "烽炉四件套从引雷蓄力时点燃")
	var start: float = fx.flame_left
	var pixels := 0
	if render:
		await capture("fire_hero_start")
		pixels = flame_pixels(root.get_texture().get_image(), game.player_foot)
	game.menu.show()
	game._process(0.35)
	game.menu.hide()
	check(fx.flame_left == start, "主角背焰在菜单中冻结")
	game._process(0.23)
	if render:
		await capture("fire_hero_peak")
		var peak := flame_pixels(root.get_texture().get_image(), game.player_foot)
		check(peak > pixels and pixels > 0, "蓄力时主角背焰增大 %d → %d" % [pixels, peak])
	game._process(0.75)
	check(fx.flame_left == 0.0, "技能释放后主角背焰淡出")
	game.equipment.unequip_slot("necklace")
	game.equipment.equip_item("w01-ashen-echo")
	check(game.attack("j") and fx.flame_left == 0.0, "灰烬回响挥空无背焰")
	game._process(0.82)
	var enemy: Dictionary = game.Guards.create(game.player_foot + Vector2(85, 0), "melee")
	enemy.hp = 500
	enemy.max_hp = 500
	game.states.kilnwood.enemies.append(enemy)
	check(game.attack("j") and enemy.hp < 500 and fx.flame_left > 0 and fx.pending.size() == 1, "灰烬回响 J 命中时触发背焰与回响")
	if render:
		await capture("fire_hero_echo")
		check(flame_pixels(root.get_texture().get_image(), game.player_foot) > 20, "灰烬回响命中背焰可见")
	game.enter_region("post")
	check(fx.flame_left == 0 and fx.pending.is_empty(), "换图清除主角背焰与待触发回响")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await stage()
	var weather = game.get_node("Weather")
	var guards: Array = game.current_guards()
	var actors: Array = guards + [keeper]
	var render := DisplayServer.get_name() != "headless"
	check(guards[0].weather == "heat" and guards[0].name == "熔火石灵", "炎阳对应熔火石灵")
	var counts: Array[int] = []
	if render:
		await capture("fire_idle")
		var image := root.get_texture().get_image()
		for actor: Dictionary in actors:
			var pixels := flame_pixels(image, actor.position)
			counts.append(pixels)
			check(pixels > 20, "三种守卫和守箱背焰可见 %d" % pixels)
	windup(0.95)
	if render:
		await capture("fire_windup")
		var image := root.get_texture().get_image()
		for i in actors.size():
			var pixels := flame_pixels(image, actors[i].position)
			check(pixels > counts[i], "蓄力火势增强 %d → %d" % [counts[i], pixels])
	check(game.guards.play_visible().size() == 3 and game.get_node("Bosses").play_visible().visible_warnings.is_empty(), "野外只展示守卫及守箱者，首领战预警未泄漏")
	var clock: float = game.loot_glint_time
	game.menu.show()
	game._process(0.8)
	game.menu.hide()
	check(game.loot_glint_time == clock, "暂停冻结背焰时钟")
	weather.tick(Ecology.PERIOD)
	check(guards[0].weather == "wind" and game.states.kilnwood.enemies[0].weather == "heat", "炎阳从矿场切换到炭窑")
	if render:
		game.world_canvas.queue_redraw()
		await capture("fire_wind")
		var image := root.get_texture().get_image()
		check(flame_pixels(image, guards[0].position) == 0 and flame_pixels(image, keeper.position) > 20, "转天气熄灭石灵背焰，守箱锈钟不受影响")
	keeper.hp = 0
	game.world_canvas.queue_redraw()
	if render:
		await capture("fire_keeper_down")
		check(flame_pixels(root.get_texture().get_image(), keeper.position) == 0, "守箱者阵亡后无残留火焰")
	game.boss_room.enter("H06")
	check(keeper.windup == 0, "进入首领战取消守箱蓄力")
	game.player_foot = bell.position - Vector2(250, 0)
	game.model.position = game.player_foot
	game._update_camera()
	var idle := 0
	if render:
		await capture("fire_bell_idle")
		idle = flame_pixels(root.get_texture().get_image(), bell.position)
	windup(0.95)
	check(game.get_node("Bosses").play_visible().visible_warnings.size() == 1, "独立战场显示锈钟蓄力预警")
	if render:
		await capture("fire_bell_charge")
		var charged := flame_pixels(root.get_texture().get_image(), bell.position)
		check(charged > idle and idle > 20, "锈钟守望者在疾风天保留背焰，蓄力增强 %d → %d" % [idle, charged])
	bell.hp = 0
	game.world_canvas.queue_redraw()
	if render:
		await capture("fire_bell_down")
		check(flame_pixels(root.get_texture().get_image(), bell.position) == 0, "战场首领阵亡后无残留火焰")
	game.boss_room.leave()
	check(bell.windup == 0, "退出战场取消锈钟蓄力")
	await hero_fire(render)
	game.queue_free()
	await create_timer(0.3).timeout
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
