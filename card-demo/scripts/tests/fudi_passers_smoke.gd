extends "res://scripts/tests/fudi_progress_smoke.gd"

var crowd

func check_streets() -> void:
	for id: String in Maps.IDS:
		game.enter_region(id)
		if id not in crowd.REGIONS:
			check(crowd.walkers.all(func(w): return not w.sprite.visible) and crowd.target().is_empty(), id + " 野外不生成路人")
			continue
		var sightings := {}
		var clear := true
		for visit in 12:
			# Random chest positions change how many draws street placement needs.
			crowd.rng.seed = 20261219 + visit
			crowd.refresh()
			var first: Sprite2D = crowd.walkers[0].sprite
			var second: Sprite2D = crowd.walkers[1].sprite
			var traveler: Sprite2D = crowd.walkers[2].sprite
			sightings[traveler.frame] = true
			clear = clear and first.frame == crowd.REGIONS.find(id) * 2 and second.frame == first.frame + 1
			for step in 12:
				crowd.tick(0.5)
				for walker: Dictionary in crowd.walkers:
					var sprite: Sprite2D = walker.sprite
					var foot := sprite.position
					clear = clear and sprite.visible and Maps.safe(id, foot, -80) and Maps.walkable(id, foot, 40)
					clear = clear and not game.NPCs.reserved(id, foot)
					for other: Dictionary in crowd.walkers:
						if walker != other: clear = clear and foot.distance_to(other.sprite.position) >= 150
					for item: Dictionary in game.states[id].pickups + game.get_node("Chests").regions[id] + game.pots.targets:
						clear = clear and foot.distance_to(item.position) >= 170
					if id in Maps.TOWNS:
						for block: Array in Maps.Art.BLOCKS[id]:
							clear = clear and not block[1].grow(35).has_point(foot)
		check(clear, id + " 两名街坊与一名行旅沿安全街道走动，避开房屋、物资和委托人")
		check(sightings.has_all([14, 15]), id + " 重新进城可遇两位不同的行旅")

func check_talk() -> void:
	game.enter_region("grove")
	var sprite: Sprite2D = crowd.walkers[0].sprite
	var point := sprite.position
	game.player_foot = point + Vector2(48, -16)
	game.model.position = game.player_foot
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	crowd.tick(3.0)
	check(sprite.position == point and game.focus.get("passer") == 0, "走近麦香停步，E 提示对应本人")
	await capture("passers_grove")
	var person: Dictionary = crowd.PEOPLE[0]
	await tap(KEY_E)
	check(game.dialogue.visible and crowd.layout.is_visible_in_tree() and game._paused(), "E 打开路人话题并暂停探索")
	check(crowd.speech.text == person.before and not crowd.favor.visible and not crowd.directions.visible, "未接主线时无委托后话和任务指路")
	var phase: float = crowd.walkers[1].phase
	game.set_process(true)
	await frames(3)
	game.set_process(false)
	check(phase == crowd.walkers[1].phase, "对话中远处街坊也停止走动")
	await click(crowd.identity)
	check(crowd.speech.text == person.who, "可询问身份")
	await tap(KEY_E)
	check(not game._paused() and not crowd.layout.visible and game.dialogue.get_child(0).visible, "E 关闭恢复通用对话框")
	game.main_quest.step = person.step
	game.npcs.tasks[person.task] = "complete"
	await tap(KEY_E)
	check(crowd.speech.text == person.after and crowd.favor.visible and crowd.directions.visible, "按主线进度和对应委托开放后话")
	await create_timer(0.2).timeout
	await capture("passers_topics")
	await click(crowd.directions)
	check(crowd.speech.text.contains(game.main_quest.target().label), "问路只显示当前目标")
	await click(crowd.favor)
	check(crowd.speech.text == person.favor, "已完成委托的后话")
	await tap(KEY_ESCAPE)
	check(not game._paused(), "Esc 离开对话")
	game.main_quest.step = game.main_quest.COMPLETE
	await tap(KEY_E)
	check(crowd.speech.text == person.ending and not crowd.directions.visible, "主线完结显示尾声，不再指路")
	await tap(KEY_ESCAPE)
	game.player_foot = Maps.MAPS.grove.spawn * Maps.MAPS.grove.size
	sprite.position = game.player_foot
	check(game.interaction_target().kind == "rest", "原有交互优先于路人交谈")
	sprite.position = point
	await tap(KEY_E)
	check(game.play_button.is_visible_in_tree() and not crowd.layout.visible, "休息点原有按钮正常")
	await tap(KEY_ESCAPE)
	game.boss_room.enter("H02")
	check(crowd.walkers.all(func(w): return not w.sprite.visible) and crowd.target().is_empty(), "战场不显示路人或交互")
	game.boss_room.leave()
	check(crowd.walkers.all(func(w): return w.sprite.visible), "离场恢复街坊")

func check_transitions() -> void:
	var street: Vector2 = crowd.walkers[0].sprite.position
	game.player_foot = game.Buildings.Catalog.entrance("grove")
	await tap(KEY_E)
	game.player_foot = street
	check(game.interiors.active and crowd.walkers.all(func(w): return not w.sprite.is_visible_in_tree()) and crowd.target().is_empty(), "进屋隐藏户外路人和交互")
	await tap(KEY_ESCAPE)
	check(not game.interiors.active and crowd.target().get("passer") == 0, "出屋恢复路人")
	game.get_node("Bosses").bosses.H02.hp = 0
	game.player_foot = game.arena.MONUMENT
	await tap(KEY_E)
	game.arena.start("H02")
	game.player_foot = street
	check(game.arena.match_game.passers == null and crowd.walkers.all(func(w): return not w.sprite.is_visible_in_tree()) and crowd.target().is_empty(), "演武无额外路人实例，无户外交互")
	game.player_foot = game.arena.MONUMENT
	game.arena.finish(false)
	await tap(KEY_ESCAPE)
	game.player_foot = street
	check(not game.arena.busy() and crowd.target().get("passer") == 0, "退赛恢复路人")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	crowd = game.passers
	check(crowd.walkers.size() == 3 and crowd.walkers[0].sprite.visible, "首次进福地可见街坊")
	var snapshot: Dictionary = game.persistence.capture()
	check(not snapshot.has("passers"), "不向存档写入临时路人")
	for person: Dictionary in crowd.PEOPLE:
		check(game.npcs.tasks.has(person.task) and person.step > 0 and person.step < game.main_quest.COMPLETE, person.name + " 的委托、主线节点有效")
	check_streets()
	await check_talk()
	await check_transitions()
	var decoded: Dictionary = game.persistence.decode_snapshot({"version": Save.VERSION, "data": Save.encode(snapshot)})
	check(not decoded.is_empty(), "旧存档不需要补充路人字段")
	game.persistence.apply(decoded)
	check(game.region == "grove" and game.main_quest.step == -1 and crowd.walkers[0].sprite.visible, "读档按所在地刷新路人")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
