extends "res://scripts/tests/fudi_progress_smoke.gd"

const ORIGIN := Vector2(1560, 784)

func mob(offset: Vector2) -> Dictionary:
	var enemy: Dictionary = game.Guards.create(ORIGIN + offset, "melee")
	enemy.hp = 500
	enemy.max_hp = 500
	game.states.kilnwood.enemies.append(enemy)
	return enemy

func wear(item: String) -> void:
	game.inventory[item] = 1
	game.equipment.equip_item(item)

# The fixtures keep actors stationary. Advance animation clocks alongside the combat effects.
func advance_effects(delta: float) -> void:
	var visual: float = game.enemy_feedback.tick(delta)
	game.combat.tick_attacks(delta, visual)
	game.model.update_movement(Vector2.ZERO, visual)
	game.equipment.effects.tick(delta)
	for enemy: Dictionary in game.combat_targets():
		enemy.flash = maxf(0, enemy.flash - delta)

func check_builds() -> void:
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies.clear()
	game.charms.equipped.clear()
	game.player_foot = ORIGIN
	game.model.position = ORIGIN
	game._update_camera()
	game.mana = 100
	var weather = game.get_node("Weather")
	weather.climates.kilnwood = "clear"
	var fx = game.equipment.effects
	var source := mob(Vector2(40, 0))
	var first := mob(Vector2(174, 0))
	var outside := mob(Vector2(230, 0))
	var deer: Dictionary = game.get_node("Bosses").bosses.H02
	deer.position = ORIGIN + Vector2(158, 0)
	wear("w01-ashen-echo")
	fx.echo_ready = fx.elapsed
	game._damage(source, 26, "j")
	advance_effects(0.35)
	check(fx.synergy("fire") and fx.burns.size() == 1, "灰烬回响可独自点燃")
	game.cooldowns.u = 0.0
	check(game.attack("u") and first.position.distance_to(ORIGIN) <= 57 and first.knockback_vel == Vector2.ZERO, "回旋斩吸入普通怪，命中后不外推")
	check(outside.position.distance_to(ORIGIN) == 230 and deer.position.distance_to(ORIGIN) == 158, "旋风不牵引圈外怪或首领")
	advance_effects(0.18)
	await capture("build_fire")
	deer.position = deer.home
	game.get_node("Bosses").tick(0.8)
	game.player_foot = ORIGIN + Vector2(-96, 0)
	game.model.position = game.player_foot
	game._update_camera()

	wear("w03-prism-saber")
	source.position = ORIGIN
	first.position = ORIGIN + Vector2(120, 0)
	source.hp = 500
	first.hp = 500
	outside.hp = 500
	game._damage(source, 16, "k")
	check(fx.synergy("storm") and source.hp == 470 and first.hp == 488 and outside.hp == 500, "灵弹200内最近目标弹射一次，追伤为直伤四成")
	game._damage(source, 16, "i")
	check(source.hp == 440 and first.hp == 476 and outside.hp == 488, "穿云箭按接力距离弹射两次，不折返")
	first.position = ORIGIN + Vector2(140, 0)
	var spell := {"kind":"o", "position":ORIGIN, "radius":130.0}
	game._release_spell(spell)
	var before: int = source.hp
	advance_effects(0.99)
	check(source.hp == before and fx.storms.size() == 1, "晴天棱光雷阵独立生效，首秒前无额外伤害")
	game.menu.show()
	fx.tick(5)
	game.menu.hide()
	fx.tick(0.01)
	check(source.hp == before - 12 and first.hp == 476, "雷阵暂停冻结，130像素外不传导")
	advance_effects(0.16)
	await capture("build_storm")
	advance_effects(2.84)
	game.player_foot = ORIGIN
	check(source.hp == before - 48 and fx.storms.is_empty(), "雷阵四秒四跳，结束不追伤")
	game.charms.equipped.assign(["wetland"])
	weather.climates.kilnwood = "rain"
	game._release_spell(spell)
	check(fx.storms[0].radius == 180 and fx.enemy_speed_scale(first) == 0.85, "引潮印雨天释放水波减速，雷阵扩大至180")
	before = first.hp
	advance_effects(1.0)
	game.player_foot = game.model.position
	check(first.hp == before - 12, "扩大雷阵命中140像素处目标")

	game.charms.equipped.clear()
	weather.climates.kilnwood = "clear"
	wear("w05-bone-halberd")
	check(fx.storms.is_empty(), "换武器清空未结束雷阵")
	game.slash_step = 0
	game._damage(source, 10, "j")
	game._damage(source, 10, "u")
	check(fx.synergy("frost") and fx.paralyzed(source), "骨枝两击冻结")
	advance_effects(0.82)
	await capture("build_frozen")
	advance_effects(0.57)
	check(fx.paralyzed(source), "冻结满1.4秒前持续")
	fx.tick(0.02)
	check(not fx.paralyzed(source), "冻结到期可再次行动")
	game._damage(source, 10, "j")
	game._damage(source, 10, "j")
	game.slash_step = 2
	game.cooldowns.l = 3.5
	before = first.hp
	var far: int = outside.hp
	game._damage(source, 10, "j")
	check(not fx.paralyzed(source) and first.hp == before - 16 and outside.hp == far and is_equal_approx(game.cooldowns.l, 2.3), "第三斩碎冰溅射150像素，主目标与邻敌各回0.6秒震荡冷却")
	advance_effects(0.22)
	await capture("build_shatter")
	game.equipment.unequip_slot("weapon")
	for i in 4: wear(game.Loot.SETS.s3[i])
	game.slash_step = 0
	game._damage(source, 10, "j")
	game._damage(source, 10, "j")
	check(fx.synergy("frost") and fx.paralyzed(source), "镜潮四件也可冻结")
	before = first.hp
	game._damage(source, 10, "l")
	check(not fx.paralyzed(source) and first.hp == before - 16, "震荡引爆镜潮冻结")
	game._damage(deer, 10, "j")
	game._damage(deer, 10, "j")
	check(not fx.paralyzed(deer), "首领免疫寒霜冻结")
	source.hp = source.max_hp
	for kind: String in ["l", "j"]:
		var fragile := mob(Vector2.ZERO)
		game.slash_step = 0
		game._damage(fragile, 10, "j")
		game._damage(fragile, 10, "j")
		fragile.hp = 1
		before = first.hp
		game.slash_step = 2
		game.cooldowns.l = 3.5
		game.enemy_feedback.clear()
		game._damage(fragile, 10, kind)
		var bursts: Array = game.enemy_feedback.bursts.filter(func(hit): return hit.fallen)
		check(fragile.hp == 0 and bursts.size() == 1 and first.hp == before - 16, "致命碎冰只命中主目标一次，仍溅射冰刺 " + kind)
		check(is_equal_approx(game.cooldowns.l, 1.7), "主目标和两名邻敌各返0.6秒冷却 " + kind)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies.clear()
	game.player_foot = ORIGIN + Vector2(-96, 0)
	game.model.position = game.player_foot
	game._update_camera()
	var weather = game.get_node("Weather")
	var fx = game.equipment.effects
	var source := mob(Vector2.ZERO)
	var fourth := mob(Vector2(221, 0))
	var third := mob(Vector2(214, 0))
	var second := mob(Vector2(0, 175))
	var first := mob(Vector2(145, 0))
	var spell := {"kind":"o", "position":ORIGIN, "radius":130.0}
	weather.climates.kilnwood = "clear"
	game._release_spell(spell)
	check(source.hp == 444 and first.hp == 500, "晴天雷圈不产生电弧")
	weather.climates.kilnwood = "rain"
	game._release_spell(spell)
	check(source.hp == 388 and first.hp == 472 and second.hp == 472 and third.hp == 500, "雨天只弹射最近两名，各受28追伤")
	game.world_canvas.queue_redraw()
	await capture("resonance_lightning")
	var positions := [source.position, first.position, second.position, third.position, fourth.position]
	game.guards.tick(0.25)
	# Keep the 220 px boundary independent of knockback and nearby guards closing in.
	var targets := [source, first, second, third, fourth]
	for i in targets.size(): targets[i].position = positions[i]
	check(fx.paralyzed(first) and first.guard_left == 1.0, "普通怪麻痹期间停步停招")
	game.menu.show()
	fx.tick(2.0)
	game.menu.hide()
	check(fx.paralyzed(second), "暂停冻结麻痹时间")
	fx.tick(0.8)
	check(not fx.paralyzed(first), "麻痹0.8秒后恢复")
	game.charms.equipped.assign(["wetland"])
	weather.climates.kilnwood = "storm"
	game._release_spell(spell)
	check(first.hp == 444 and second.hp == 444 and third.hp == 472 and fourth.hp == 500, "雷雨引潮印增加一次弹射，范围止于220像素")
	var deer: Dictionary = game.get_node("Bosses").bosses.H02
	deer.position = ORIGIN + Vector2(0, -145)
	game.states.kilnwood.enemies.append(deer)
	game._release_spell(spell)
	check(deer.poise == 102 and deer.hp == deer.max_hp - 28 and not fx.paralyzed(deer), "首领受到感电追伤与18削韧，不麻痹")
	game.states.kilnwood.enemies.erase(deer)
	deer.position = deer.home
	weather.climates.wetland = "fog"
	var shallow: Vector2 = game.routes.AMBUSH.wetland
	check(not weather.is_wet_combat("wetland", shallow), "开闸前无浅滩共鸣")
	game.routes.state.wetland = 2
	game.routes.restore()
	check(weather.is_wet_combat("wetland", shallow) and not weather.is_wet_combat("wetland", game.get_node("Bosses").bosses.H07.home), "开闸后仅退水河床可引电")

	weather.climates.kilnwood = "clear"
	game.charms.equipped.clear()
	first.hp = 500
	second.hp = 500
	third.hp = 500
	game.enemy_feedback.clear()
	for i in 4: wear(game.Loot.SETS.s2[i])
	game._damage(source, 12, "j")
	check(fx.burns.size() == 1, "烽炉初次点燃不爆燃")
	game._damage(source, 12, "u")
	check(fx.burns.size() == 3 and first.hp == 476 and second.hp == 476 and third.hp == 500, "U 命中燃烧目标扩散至210像素，外圈不受伤")
	fx.tick(0.25)
	await capture("resonance_whirl")
	game._damage(source, 12, "u")
	check(first.hp == 476, "1.5秒冷却阻止同帧连爆")
	fx.tick(0.1)
	check(first.hp == 464 and second.hp == 464 and fx.pending.is_empty(), "0.35秒二次爆燃仅追伤12")
	fx.tick(1.15)
	check(first.hp == 458, "扩散后按秒结算灼烧且不递归")
	game.charms.equipped.assign(["kilnwood"])
	weather.climates.kilnwood = "wind"
	game._damage(source, 12, "j")
	check(first.hp == 429 and second.hp == 458, "风天普通爆燃保持165范围，阻燃印将24追伤提升到29")
	game.mana = 30
	fx.tick(0.5)
	check(first.hp == 421 and game.mana == 34, "阻燃印将灼烧6伤提升到8，仅200像素内两处火焰各回2蓝")
	for item: String in game.equipment.equipped.keys(): game.equipment.unequip_slot(item)
	wear("w01-ashen-echo")
	var before: int = source.hp
	game._damage(source, 12, "j")
	fx.tick(0.35)
	check(source.hp == before - 24 - 12 - 29 and first.hp == 392, "风天余烬回响也可触发风火卷，阻燃印强化独立追伤")
	game.enter_region("kilnwood")
	check(fx.fire_ready == 0 and fx.burns.is_empty(), "转场清空风火卷冷却和灼烧")

	weather.climates.kilnwood = "clear"
	source.hp = source.max_hp
	game.charms.equipped.clear()
	wear("w05-bone-halberd")
	game._damage(source, 12, "j")
	before = source.hp
	game._damage(source, 12, "l")
	check(source.hp == before - 27 - 10, "骨枝减速后震荡按直伤35%向上取整")
	game.equipment.unequip_slot("weapon")
	before = source.hp
	game._damage(source, 42, "l")
	check(source.hp == before - 42, "无减速且非雪天不碎冰")
	weather.climates.kilnwood = "snow"
	before = source.hp
	game._damage(source, 42, "l")
	check(source.hp == before - 42 - 15, "雪天震荡直接碎冰")
	fx.queue_quake(source.position, 110, 14)
	fx.tick(0.45)
	check(source.hp == before - 57 - 14 - 5, "坠岩余震按自身伤害独立碎冰")
	game.charms.equipped.assign(["snowridge"])
	before = source.hp
	game._damage(source, 42, "l")
	game._damage(source, 110, "l")
	check(source.hp == before - 42 - 17 - 110 - 35, "寒炉印提高碎冰追伤，单击仍封顶35")
	await check_builds()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
