extends "res://scripts/tests/fudi_progress_smoke.gd"

var arena
var fight

func begin(id: String) -> void:
	await click(arena.buttons[id])
	fight = arena.match_game
	check(fight != null and game._paused(), "选择挑战并暂停探索 " + id)
	fight.set_process(false)

func defeat_wave() -> void:
	for enemy: Dictionary in fight.combat_targets():
		fight._damage(enemy, enemy.hp)
	fight._remove_dead()
	fight._process(0.01)
	await frames(2)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	arena = game.arena
	check(arena.STELE.get_size() == Vector2(512, 128) and arena.stele_frame().position.y == 0, "演武碑初始使用封印剑石八帧图集")
	var initial: Rect2 = arena.stele_frame()
	game.loot_glint_time = 0.4
	check(arena.stele_frame().position.x != initial.position.x, "朱绶和剑纹随场景时间推进")
	check(Maps.walkable("grove", arena.MONUMENT), "演武碑位于可走道路上")
	game.player_foot = arena.MONUMENT + Vector2.LEFT * 60
	game.model.position = game.player_foot
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	check(game.interaction_target().kind == "arena" and game.play_visible().objects.any(func(obj): return obj.kind == "arena"), "灶街碑前可见演武碑与 E 交互")
	await capture("arena_monument")
	await tap(KEY_E)
	check(arena.buttons.size() == 12 and arena.buttons.values().all(func(b): return b.disabled), "未讨伐首领时全部试炼锁定")
	await tap(KEY_ESCAPE)
	var bosses: Dictionary = game.get_node("Bosses").bosses
	bosses.H02.hp = 0
	bosses.H02.paid = true
	check(arena.stele_frame().position.y == 64, "首场讨伐后演武碑点亮")
	game.world_canvas.queue_redraw()
	await capture("arena_monument_lit")
	await tap(KEY_E)
	check(not arena.buttons.H02.disabled and arena.buttons["林与刃"].disabled and arena.buttons[arena.RUSH].disabled, "单挑、双首领和八连战分别检查前置")
	game.health = 42
	game.mana = 15
	game.inventory.crystal = 7
	game.inventory.spirit_talisman = 1
	var snapshot: Dictionary = game.persistence.capture()
	await begin("H02")
	check(fight.health == 100 and fight.mana == 100 and fight.bosses.bosses.H02.hp == 1900, "幻影复战满血满蓝")
	var now: float = fight.elapsed
	await tap(KEY_ESCAPE)
	fight._process(0.5)
	check(fight.elapsed == now and game.play_visible().world_occluded, "暂停停止挑战计时，遮挡时隐藏场上信息")
	await tap(KEY_ESCAPE)
	await tap(KEY_C)
	await tap(KEY_B)
	await tap(KEY_M)
	check(not game.equipment.is_open() and not game.journal.visible and not game.tools.is_open(), "擂台内不穿透主世界菜单")
	await tap(KEY_K)
	fight._process(0.7)
	check(fight.bosses.bosses.H02.hp < 1900, "擂台灵弹命中首领幻影")
	game._process(2)
	game.get_node("Bosses").tick(2)
	check(game.persistence.capture() == snapshot, "挑战过程不改变探索快照")
	fight.take_enemy_hit(500)
	fight._process(0.1)
	await frames()
	check(game.visible and arena.panel.visible and arena.match_game == null and arena.records.is_empty(), "失败后返回碑前，可再次挑战")
	check(game.injuries == 0 and game.health == 42 and game.mana == 15 and game.inventory.crystal == 7 and game.inventory.spirit_talisman == 1, "失败保留探索资源、生命和重伤次数")
	await begin("H02")
	check(fight.move_world(fight.player_foot, -Vector2.ONE * 3000) == fight.FLOOR.position, "移动与闪避不能离开擂台")
	fight.cooldowns.p = 0.0
	await tap(KEY_P)
	fight._process(1.6)
	check(fight.bosses.bosses.H02.hp < 1900, "万影化龙在擂台内独立寻敌和命中")
	await tap(KEY_ESCAPE)
	await click(fight.retire_button)
	check(game.visible and arena.panel.visible and arena.records.is_empty() and game.injuries == 0, "主动退赛无判负代价和首胜奖励")
	await tap(KEY_ESCAPE)
	for boss: Dictionary in bosses.values():
		boss.hp = 0
		boss.paid = true
	await tap(KEY_E)
	await capture("arena_menu")
	for time in [30.0, 35.0, 14.0, 8.0]:
		await begin("H02")
		fight.elapsed = time
		await defeat_wave()
		var record: Dictionary = arena.records.H02
		check(is_equal_approx(record.seconds, minf(time, 30.0) + 0.01) and record.rank == ("铜印" if time >= 30 else "银印" if time == 14 else "金印"), "仅提升最佳用时和对应印级 %.1f 秒" % time)
	check(game.inventory.crystal == 9 and game.inventory.ore == 1, "单挑重复获胜只发一次首奖")
	for id: String in arena.PAIRS:
		await begin(id)
		check(fight.bosses.bosses.keys() == arena.PAIRS[id] and game.play_visible().boss_view.visible_bosses.size() == 2, id + " 双首领同时可见")
		fight.bosses.tick(0.5)
		if id == "潮与夜": await capture("arena_duel")
		await defeat_wave()
	check(game.model.arena_dye and game.interiors.hero.arena_dye and game.equipment.equipped_portrait.arena_dye, "终极双首领奖励同步染衣秘色")
	await begin(arena.RUSH)
	for i in 8:
		check(fight.bosses.bosses.keys() == ["H%02d" % (i + 1)], "连战顺序 %d / 8" % (i + 1))
		fight.health = 30
		fight.mana = 5
		await defeat_wave()
		if i < 7: check(fight.health == 80 and fight.mana == 100, "轮间回复 50 生命和全部法力")
	check(game.inventory.crystal == 36 and game.inventory.ore == 13 and arena.records.size() == 5, "双首领、八连战首奖回流且无额外掉落")
	await capture("arena_reward")
	var data: Dictionary = game.persistence.capture()
	check(game.persistence.valid(data), "含演武纪录的完整进度可保存")
	data.bosses.H01.hp = 1
	check(not game.persistence.valid(data), "拒绝尚未解锁的双首领和连战纪录")
	data.bosses.H01.hp = 0
	data.arena_records.H02.seconds = -1
	check(not game.persistence.valid(data), "拒绝负数纪录")
	data.erase("arena_records")
	check(game.persistence.valid(data), "缺少演武纪录的旧档仍可读")
	game.persistence.save_now()
	await open_game()
	check(game.arena.records.size() == 5 and game.arena.records.H02.rank == "金印" and game.model.arena_dye, "重读保留最佳评级、奖励标记和染衣")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
