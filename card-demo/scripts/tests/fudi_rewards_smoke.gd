extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var fx = game.rewards
	await tap(KEY_V)
	await click(game.martial_arts.buttons.i)
	game._process(0.5)
	check(fx.pending.size() == 1 and fx.pending[0].title == "穿云箭" and fx.age == 0 and not fx.visible, "武学页不提前播放")
	await tap(KEY_V)
	game._process(0.48)
	await capture("learned")
	check(fx.visible and game.model.material == game.model.reward_material, "关页后卷字和流光同时出现")
	var held: float = fx.age
	game.menu.show()
	game._process(0.5)
	check(fx.age == held, "菜单冻结奖励进度")
	game.menu.hide()
	game._process(1.2)
	check(not fx.visible and fx.pending.is_empty() and game.model.material == null, "效果消退卸下奖励材质")

	var chests = game.get_node("Chests")
	var box: Dictionary = chests.regions.grove.filter(func(c: Dictionary): return not c.mutated)[0]
	game.player_foot = box.position
	chests.interact(box)
	chests.interact(box)
	check(box.rewarded and fx.pending.size() == 1 and fx.pending[0].caption == "宝箱掉落", "宝箱只结算一次")
	var point: Vector2 = game.player_foot
	var loot: Array = game.states.grove.pickups
	loot.clear()
	loot.append({"item": "herb", "position": point})
	loot.append({"item": "s1-boots", "position": point})
	game._collect_nearby()
	check(fx.pending.size() == 1 and fx.meteors.is_empty(), "普通采集与普通防具不触发流星")
	var count: int = game.inventory["w03-prism-saber"]
	for key: String in ["s2-top@mutated", "w03-prism-saber"]:
		loot.append({"item": key, "position": point + Vector2.LEFT * 28})
	game._collect_nearby()
	game._collect_nearby()
	check(fx.pending.size() == 2 and fx.pending[1].title.contains("2 件"), "同批珍品合并，排在宝箱之后")
	check(fx.meteors.size() == 1 and fx.meteors[0].origin == point + Vector2.LEFT * 28 and game.inventory["w03-prism-saber"] == count + 1, "不等横幅播完，原地起飞一次并立即入袋")
	game.menu.show()
	game._process(0.8)
	game.menu.hide()
	check(fx.meteors[0].age == 0, "菜单暂停流星")
	game.enter_region("post")
	check(fx.pending.is_empty() and fx.meteors.is_empty() and game.model.material == null, "换图清空未播完的效果")
	game.enter_region("grove")
	game.player_foot = Vector2(1220, 1670)
	game._update_camera()
	loot.append({"item": "s1-boots", "position": game.player_foot, "boss_drop": true})
	game._process(0.25)
	check(fx.meteors.size() == 1 and fx.meteors[0].age == 0.25 and not fx.visible, "首领防具起飞，流星先于卷字出现")
	await capture("pickup_flight")
	game._process(0.43)
	check(fx.visible and game.model.material == game.model.reward_material, "金星抵达后出现卷字和流光")
	await capture("pickup_burst")
	loot.append({"item": "s2-top@mutated", "position": game.player_foot})
	game._process(0.1)
	check(fx.meteors.size() == 2, "异变装备独立起飞，不打断前一颗金星")
	game._process(0.55)
	check(fx.meteors.size() == 1 and fx.pending.size() == 2, "彩屑散尽后仅移除到期流星")
	game.enter_region("grove")
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	boss.hp = 0
	game._remove_dead()
	game._remove_dead()
	check(fx.pending.size() == 1 and fx.pending[0].title == "荆冠鹿骑", "首领结算只播一次")
	game.main_quest.step = game.MainQuest.RETURN
	game.main_quest.present(0)
	while game.main_quest.advance(): pass
	game.dialogue.hide()
	check(fx.pending.size() == 2 and fx.pending[1].caption == "主线完结", "主线结局加入队列")
	game.main_quest.replay(game.MainQuest.RETURN)
	while game.main_quest.advance(): pass
	game.dialogue.hide()
	check(fx.pending.size() == 2, "回看尾声不重复触发")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.25).timeout
	quit(1 if failures else 0)
