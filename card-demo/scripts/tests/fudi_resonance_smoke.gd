extends "res://scripts/tests/fudi_progress_smoke.gd"

const ORIGIN := Vector2(1560, 784)

func mob(offset: Vector2) -> Dictionary:
	var enemy: Dictionary = game.Guards.create(ORIGIN + offset, "melee")
	enemy.hp = 500
	enemy.max_hp = 500
	game.states.grove.enemies.append(enemy)
	return enemy

func wear(item: String) -> void:
	game.inventory[item] = 1
	game.equipment.equip_item(item)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.states.grove.enemies.clear()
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
	weather.climates.grove = "clear"
	game._release_spell(spell)
	check(source.hp == 444 and first.hp == 500, "晴天雷圈不产生电弧")
	weather.climates.grove = "rain"
	game._release_spell(spell)
	check(source.hp == 388 and first.hp == 472 and second.hp == 472 and third.hp == 500, "雨天只弹射最近两名，各受28追伤")
	game.world_canvas.queue_redraw()
	await capture("resonance_lightning")
	game.guards.tick(0.25)
	check(fx.paralyzed(first) and first.guard_left == 1.0, "普通怪麻痹期间停步停招")
	game.menu.show()
	fx.tick(2.0)
	game.menu.hide()
	check(fx.paralyzed(second), "暂停冻结麻痹时间")
	fx.tick(0.8)
	check(not fx.paralyzed(first), "麻痹0.8秒后恢复")
	game.charms.equipped.assign(["wetland"])
	weather.climates.grove = "storm"
	game._release_spell(spell)
	check(first.hp == 444 and second.hp == 444 and third.hp == 472 and fourth.hp == 500, "雷雨引潮印增加一次弹射，范围止于220像素")
	var deer: Dictionary = game.get_node("Bosses").bosses.H02
	deer.position = ORIGIN + Vector2(0, -145)
	game._release_spell(spell)
	check(deer.poise == 102 and deer.hp == deer.max_hp - 28 and not fx.paralyzed(deer), "首领受到感电追伤与18削韧，不麻痹")
	deer.position = deer.home
	weather.climates.wetland = "fog"
	var shallow: Vector2 = game.routes.AMBUSH.wetland
	check(not weather.is_wet_combat("wetland", shallow), "开闸前无浅滩共鸣")
	game.routes.state.wetland = 2
	game.routes.restore()
	check(weather.is_wet_combat("wetland", shallow) and not weather.is_wet_combat("wetland", game.get_node("Bosses").bosses.H07.home), "开闸后仅退水河床可引电")

	weather.climates.grove = "clear"
	game.charms.equipped.clear()
	first.hp = 500
	second.hp = 500
	game.enemy_feedback.clear()
	for i in 4: wear(game.Loot.SETS.s2[i])
	game._damage(source, 12, "j")
	check(fx.burns.size() == 1, "烽炉初次点燃不爆燃")
	game._damage(source, 12, "u")
	check(fx.burns.size() == 2 and first.hp == 476 and second.hp == 500, "U 扩散灼烧并爆燃，165像素外无伤")
	fx.tick(0.25)
	await capture("resonance_whirl")
	game._damage(source, 12, "u")
	check(first.hp == 476, "1.5秒冷却阻止同帧连爆")
	fx.tick(1.25)
	check(first.hp == 470, "扩散后按秒结算灼烧且不递归")
	game.charms.equipped.assign(["kilnwood"])
	weather.climates.grove = "wind"
	game._damage(source, 12, "j")
	check(first.hp == 441, "风天烽炉直接触发爆燃，阻燃印将24追伤提升到29")
	fx.tick(0.5)
	check(first.hp == 433, "阻燃印将灼烧6伤提升到8")
	for item: String in game.equipment.equipped.keys(): game.equipment.unequip_slot(item)
	wear("w01-ashen-echo")
	var before: int = source.hp
	game._damage(source, 12, "j")
	fx.tick(0.35)
	check(source.hp == before - 24 - 12 - 29 and first.hp == 404, "风天余烬回响也可触发风火卷，阻燃印强化独立追伤")
	game.enter_region("grove")
	check(fx.fire_ready == 0 and fx.burns.is_empty(), "转场清空风火卷冷却和灼烧")

	weather.climates.grove = "clear"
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
	weather.climates.grove = "snow"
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
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
