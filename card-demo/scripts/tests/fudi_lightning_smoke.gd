extends "res://scripts/tests/fudi_progress_smoke.gd"

const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const ORIGIN := Vector2(1560, 784)

func fixture(kind: String, distance: float) -> Dictionary:
	game.enter_region("wetland")
	game.player_foot = ORIGIN
	game.model.position = ORIGIN
	game.facing = Vector2.RIGHT
	game._update_camera()
	game.hurt_timer = 0
	game.health = 100
	var enemy: Dictionary = game.Guards.create(ORIGIN + Vector2(distance, 0), kind)
	enemy.weather = "storm"
	enemy.guard_direction = Vector2.LEFT
	enemy.guard_target = enemy.position + Vector2.LEFT * 45
	game.states.wetland.enemies.assign([enemy])
	return enemy

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var atlas := VFX.LIGHTNING.get_image()
	for kind: String in VFX.Bolt:
		var cell := Rect2i(VFX.BOLTS[VFX.Bolt[kind]][0])
		var clean := true
		for frame in 12:
			var ink := atlas.get_region(cell).get_used_rect()
			if not ink.has_area() or not Rect2i(Vector2i.ZERO, cell.size).grow(-1).encloses(ink):
				clean = false
			cell.position.x += cell.size.x
		check(clean, "十二帧非空并保留透明边界 " + kind)

	var target := fixture("melee", 192)
	game.guards.recover(target)
	var outside: Dictionary = game.Guards.create(target.position + Vector2(game.ATTACKS.o.radius + 1, 0), "ranged")
	game.guards.recover(outside)
	game.states.wetland.enemies.append(outside)
	game.cooldowns.o = 0.0
	check(game.attack("o") and game.effects[-1].position == target.position, "引雷诀仍锁定最近目标")
	game._process(0.23)
	check(target.hp == 60, "引雷蓄力期间不判伤")
	game._process(0.02)
	check(target.hp == 4 and outside.hp == 32, "雨天引雷圈内直伤，圈外感电一次追加28伤害")
	await capture("lightning_spell")
	game._process(0.65)
	check(target.hp == 4 and outside.hp == 32, "雷枝和落地余光不重复追加伤害")

	var fist := fixture("melee", 78)
	game.guards.release(fist)
	fist.weather = "clear"
	check(fist.attack_weather == "storm" and game.health == 90 and game.player_ailments.has("status-stun"), "落拳保留释放时雷属性和原有眩晕")
	await capture("lightning_fist")
	var thrower := fixture("ranged", 220)
	game.guards.release(thrower)
	thrower.weather = "clear"
	game.guards.tick(0.28)
	check(game.guards.shots[0].weather == "storm" and game.health == 100, "雷弧跟随飞石，不提前判伤")
	await capture("lightning_stone")
	game.guards.tick(0.45)
	check(game.guards.shot_impacts[0].weather == "storm" and game.health == 90, "碎石火花落在实际接触点")
	var charger := fixture("charger", 184)
	game.guards.release(charger)
	game.guards.tick(0.16)
	check(charger.guard_phase == "charge" and game.health == 100, "带电冲锋尚未接触")
	await capture("lightning_charge")
	game.guards.tick(0.2)
	check(game.health == 90 and charger.guard_phase == "recover", "冲锋原碰撞结算一次")

	game.enter_region("ruins")
	var weather = game.get_node("Weather")
	weather.elapsed = 8.0
	await frames()
	check(weather.clouds.material.get_shader_parameter("flash") == 1.0, "雷雨第八秒云边与落雷同步")
	await capture("lightning_storm")
	weather.tick(0.7)
	await frames()
	check(weather.clouds.material.get_shader_parameter("flash") == 0.0 and game.health == 90, "环境闪电熄灭，无额外伤害")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
