extends "res://scripts/tests/fudi_progress_smoke.gd"

var bosses
var cues: Array[String] = []

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	bosses = game.get_node("Bosses")
	game.sound_requested.connect(func(cue: String): cues.append(cue))
	if "--verify-relaunch" in OS.get_cmdline_user_args():
		check(game.boss_room.id == "H02" and bosses.seen_bosses == ["H02"], "跨进程保留首领战及首遇记录")
		bosses.tick(0.01)
		check(not bosses.intro.visible and not cues.has("chime"), "读档回到警戒区不重复演出")
	else:
		await check_intro()
		check_slow()
		game.boss_room.leave()
		await check_spacing()
		game.persistence.enabled = true
	await close_game()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func approach() -> void:
	game.player_foot = bosses.bosses.H02.home - Vector2(140, 0)
	game.model.position = game.player_foot
	game.facing = Vector2.RIGHT
	game._update_camera()
	bosses.tick(0.01)
	bosses.refresh()

func check_intro() -> void:
	var storage = game.persistence
	var old: Dictionary = storage.capture()
	old.erase("seen_bosses")
	check(storage.valid(old) and storage.VERSION == 6, "旧 v6 档缺少首遇记录仍有效")
	for bad: Variant in ["H02", ["H09"], ["H02", "H02"], [1]]:
		var data := old.duplicate(true)
		data.seen_bosses = bad
		check(not storage.valid(data), "拒绝非法首遇记录 " + str(bad))
	bosses.tick(0.01)
	check(bosses.seen_bosses.is_empty() and not bosses.intro.visible, "出生时不遥触战场首领")
	game.boss_room.enter("H02")
	approach()
	check(bosses.intro.visible and bosses.intro_left == 1.1 and bosses.intro_id == "H02" and cues.count("chime") == 1, "首次进入荆冠鹿骑视野触发卷轴与风铃")
	check(bosses.Catalog.EPITHETS.size() == 8 and bosses.Catalog.EPITHETS.H02 == "荒林旧主", "八位首领名号")
	check(bosses.intro.z_index == 6 and not bosses.intro.get_global_rect().intersects(bosses.meter.get_global_rect()), "卷轴在血条下方")
	var saved: Dictionary = storage.capture()
	check(storage.valid(saved) and saved.seen_bosses == ["H02"], "首遇写入有效快照")
	game._process(0.35)
	check(game.intro_pan.is_equal_approx(Vector2(44, 0)), "首遇只向首领平移44像素")
	await capture("phase4_intro")
	var notice: Rect2 = storage.notice.get_global_rect()
	check(storage.notice.visible and not notice.intersects(game.book.track_label.get_global_rect()) and not notice.intersects(game.hint.get_global_rect()), "首遇存档提示避开追踪栏及底部提示")
	game.menu.show()
	game._process(0.6)
	game.menu.hide()
	check(is_equal_approx(bosses.intro_left, 0.75), "暂停时首遇时间冻结")
	game._update_camera()
	check(game.intro_pan == Vector2.ZERO, "零时步回到原投影")
	game._update_camera(0.01)
	await tap(KEY_J)
	check(game.cooldowns.j > 0 and bosses.intro_left <= 0.16 and game.intro_pan == Vector2.ZERO, "斩击立即取消推镜且正常出招")
	game._process(0.17)
	bosses.tick(0.01)
	check(not bosses.intro.visible and cues.count("chime") == 1, "收卷后不重复触发")
	for key in [KEY_D, KEY_SPACE]:
		storage.apply(old)
		check(bosses.seen_bosses.is_empty(), "旧档加载清除上一轮首遇")
		game.boss_room.enter("H02")
		approach()
		game._process(0.24)
		await tap(key)
		check(game.intro_pan == Vector2.ZERO and bosses.intro_left <= 0.16, "移动或闪避跳过演出 " + OS.get_keycode_string(key))
	storage.apply(old)
	game.boss_room.enter("H02")
	game.combat.dodge()
	approach()
	game._process(0.04)
	check(game.intro_pan == Vector2.ZERO and bosses.intro_left <= 0.16, "闪避途中首次靠近也不推镜")
	game.enter_region("post")
	check(not bosses.intro.visible and bosses.intro_left == 0 and game.intro_pan == Vector2.ZERO, "切图清除卷轴和镜头偏移")
	storage.apply(saved)
	check(bosses.seen_bosses == ["H02"] and storage.save_now(), "保存首遇进度供重启验证")
	storage.enabled = false

func check_slow() -> void:
	var deer: Dictionary = bosses.bosses.H02
	var combat = game.combat
	check(bosses.damage_poise(deer, deer.poise) and cues.has("poise_break"), "破韧触发钟磬")
	check(combat.dramatic_left == 0.12 and is_equal_approx(combat.enemy_delta(0.2), 0.11) and Engine.time_scale == 1.0, "破韧只减慢前0.12秒敌方动作")
	check(bosses.shockwaves.size() == 1 and bosses.shockwaves[0].radius == 185.0, "破韧波环半径185")
	game.menu.show()
	game._process(1.0)
	game.menu.hide()
	check(combat.dramatic_left == 0.12 and bosses.shockwaves[0].age == 0, "暂停冻结破韧波纹和计时")
	game.cooldowns.k = 0.5
	game._process(0.08)
	check(is_equal_approx(combat.enemy_step, 0.02) and is_equal_approx(game.cooldowns.k, 0.42) and is_equal_approx(bosses.shockwaves[0].age, 0.08), "敌人局部慢镜，人物与波纹按原速推进")
	game._damage(deer, deer.hp, "j")
	game._remove_dead()
	game._remove_dead()
	check(bosses.shockwaves.size() == 2 and bosses.shockwaves.back().radius == 270.0, "战场斩杀气浪只结算一次")
	check(combat.dramatic_left == 0.35 and is_equal_approx(combat.enemy_delta(0.4), 0.12) and Engine.time_scale == 1.0, "斩杀前0.35秒敌方动作降至两成")
	combat.perfect_left = 0.08
	check(is_equal_approx(combat.enemy_delta(0.1), 0.02), "看破与慢镜重合不重复扣时")
	game.menu.show()
	game._process(0.45)
	game.menu.hide()
	check(combat.dramatic_left == 0.35 and bosses.shockwaves.back().age == 0, "暂停冻结斩杀气浪")
	game._process(0.6)
	check(combat.dramatic_left == 0 and bosses.shockwaves.is_empty() and combat.enemy_delta(0.1) == 0.1, "气浪消退，敌方恢复原速")

func check_spacing() -> void:
	game.evade_hint_left = 1.0
	game._tick_hints(0.1)
	await frames()
	var tip: Rect2 = game.tip.get_global_rect()
	check(game.tip.visible and absf(tip.get_center().y - 586) <= 0.5 and not tip.intersects(game.skills.get_global_rect()), "看破提示上抬20像素并避开技能栏")
	for id: String in game.arena.PAIRS["林与刃"]: bosses.bosses[id].hp = 0
	game.player_foot = game.arena.MONUMENT
	game.arena.open()
	game.arena.start("林与刃")
	var fight = game.arena.match_game
	fight.set_process(false)
	fight.bosses.tick(0.01)
	fight.bosses.refresh()
	await frames()
	var second: Rect2 = fight.bosses.second_meter.get_global_rect()
	check(fight.bosses.seen_bosses.is_empty() and second.position.y == 100, "演武无首遇横幅，第二血条上移6像素")
	for boss: Dictionary in fight.bosses.bosses.values():
		boss.position.y = fight.FLOOR.position.y
		var bar: Rect2 = fight.bosses.head_bar(boss)
		var upper: Rect2 = fight.world_canvas.get_global_transform() * bar.grow(8)
		check(bar.position.y >= 236 and second.end.y < upper.position.y, "靠近场地上沿时头顶血条与顶栏分离 " + boss.id)
	game.arena.finish(false)
	await frames()
