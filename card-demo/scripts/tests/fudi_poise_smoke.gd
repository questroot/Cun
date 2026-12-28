extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var bosses = game.get_node("Bosses")
	var limits := {"H02":120, "H06":120, "H03":120, "H01":150, "H05":150, "H04":150, "H07":180, "H08":180}
	for id: String in limits:
		var boss: Dictionary = bosses.bosses[id]
		check(boss.max_poise == limits[id] and boss.poise == boss.max_poise, "首领初始韧性 " + id)
		check(bosses.spawn(id, true).max_poise == ceili(limits[id] * 1.2), "险境试炼韧性 " + id)
	game.boss_room.enter("H02")
	var deer: Dictionary = bosses.bosses.H02
	game.player_foot = game.move_world(deer.position, Vector2(-100, 0))
	game.model.position = game.player_foot
	game._update_camera()
	var loss := {"j":8, "k":6, "u":14, "i":16, "l":36}
	for kind: String in loss:
		var prior: int = deer.poise
		game._damage(deer, 10, kind)
		check(deer.poise == prior - loss[kind], "命中累加削韧 " + kind)
	bosses.Skills.lock(deer, game.player_foot)
	deer.windup = 1.0
	var before: int = deer.hp
	game._damage(deer, 10, "o")
	bosses.refresh()
	check(deer.hp == before - 10 and deer.poise == 0 and deer.windup == 0 and deer.stagger_left == 3.0, "引雷破防打断蓄力，触发击按原伤害结算")
	check(bosses.banner.text.contains("破防 · 伤×1.5") and bosses.orbs.size() == 2, "显示破防提示并震落两枚光球")
	game.world_canvas.queue_redraw()
	await capture("poise")
	bosses.orbs.append(game.boss_room.BOUNDS.end - Vector2(32, 32))
	check(game.play_visible().boss_view.visible_orbs.size() == 2, "游玩工具只展示视野内的金色光球")
	bosses.orbs.pop_back()
	game.menu.show()
	bosses.tick(2.0)
	check(bosses.play_visible().is_empty(), "菜单覆盖时隐藏首领、预警和光球")
	game.menu.hide()
	check(deer.stagger_left == 3.0, "暂停冻结破防倒计时")
	before = deer.hp
	game._damage(deer, 11, "j")
	game.equipment.effects.secondary_damage(deer, 11, "追伤", Color.WHITE)
	check(deer.hp == before - 17 - 11 and bosses.orbs.size() == 2, "破防直伤向上取整，追伤不增幅、不重复落球")
	game.health = 52
	game.mana = 47
	var foot: Vector2 = deer.position
	for i in 2:
		game.player_foot = bosses.orbs.front()
		bosses.tick(0.5)
		check(game.health == 52 + (i + 1) * 15 and game.mana == 47 + (i + 1) * 20 and bosses.orbs.size() == 1 - i, "光球逐枚吸收一次")
	check(deer.position == foot and deer.windup == 0 and bosses.casts.is_empty(), "踉跄期间原地停手")
	bosses.tick(2.0)
	game._damage(deer, 11, "o")
	check(deer.poise == 120 and deer.poise_immune == 4.0, "破防结束回满韧性，保护期阻止再削韧")
	bosses.tick(4.0)
	game.counter_left = 1.0
	game._damage(deer, 11, "j")
	check(deer.poise == 82 and game.counter_left == 0, "保护到期后看破反击额外削韧30")
	game._damage(deer, 11, "o")
	check(deer.poise == 40, "引雷削韧42")
	game.charms.equipped.assign(["quarry", "ruins"])
	var fx = game.equipment.effects
	game.cooldowns.o = 4.0
	check(game.attack("l"), "震荡消耗法力后破韧")
	check(fx.synergy("crag") and fx.execution_ready and game.cooldowns.l == 0 and game.cooldowns.o == 0 and fx.pending.is_empty(), "重锻破韧重置双技能并强化下一次震荡")
	before = deer.hp
	game._damage(deer, 11, "k")
	check(deer.stagger_left == 3.0 and deer.hp == before - 23, "重锻印强化震荡削韧与破防直伤，泉韵印先强化飞弹")
	deer.position = game.player_foot + Vector2(285, 0)
	before = deer.hp
	check(game.attack("l") and not fx.execution_ready and deer.hp == before, "强化震荡首圈不超出225")
	fx.tick(0.21)
	check(deer.hp == before, "第二环等待0.22秒")
	fx.tick(0.02)
	check(deer.hp == before - 28 and fx.pending.is_empty(), "第二环延伸至285并只追伤一次，不套用破防倍率")
	await capture("build_crag")
	game.health = 0
	game._end_round(false)
	game.recover_from_defeat()
	check(deer.hp == deer.max_hp and deer.poise == deer.max_poise and deer.stagger_left == 0 and deer.poise_immune == 0 and bosses.orbs.is_empty(), "重整清空破防状态和光球")
	game.boss_room.enter("H02")
	game._damage(deer, 11, "o")
	check(deer.poise == 65, "重锻印引雷削韧55")
	game._damage(deer, 11, "p")
	check(deer.poise == 17, "万影化龙削韧48")
	game.charms.equipped.clear()
	game.inventory["w06-falling-crag"] = 1
	game.equipment.equip_item("w06-falling-crag")
	game.cooldowns.l = 1.0
	game.cooldowns.o = 2.0
	game._damage(deer, 11, "o")
	check(fx.execution_ready and game.cooldowns.l == 0 and game.cooldowns.o == 0, "陨岳独立激活破韧处决")
	game.equipment.unequip_slot("weapon")
	check(not fx.execution_ready, "卸下陨岳清除未用处决")
	game.enter_region("kilnwood")
	var chests = game.get_node("Chests")
	var chest: Dictionary = chests.regions.kilnwood[0]
	chest.mutated = true
	chests._start_encounter(chest)
	game._damage(chest.boss, 11, "o")
	check(not chest.boss.has("poise") and not bosses.damage_poise(chest.boss, 180), "异变守箱首领不纳入破韧")
	game.enter_region("snowridge")
	game.charms.equipped.assign(["snowridge"])
	var field = game.field_events
	field.state.braziers = 7
	game.player_foot = field.BRAZIERS[0]
	field._storm(0.1)
	check(field.warmth == 65, "寒炉印延长暖意到65秒")
	game.boss_room.enter("H04")
	var wing: Dictionary = bosses.bosses.H04
	field.storm_cooldown = 0
	field.storm_left = 0.1
	field.storm_center = wing.position
	field._storm(0.1)
	check(wing.hp == wing.max_hp - 32 and wing.stagger_left == 3.0, "雪岭风雪反噬瞬间击破灰翼韧性")
	var snapshot: Dictionary = game.persistence.capture()
	snapshot.hard_mode = true
	game.persistence.apply(snapshot)
	check(wing.poise == 180 and wing.max_poise == 180 and wing.stagger_left == 0 and deer.poise == 144, "读档按险境模式重算全域首领韧性，清除临时踉跄")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
