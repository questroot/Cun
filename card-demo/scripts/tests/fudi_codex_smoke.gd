extends "res://scripts/tests/fudi_progress_smoke.gd"

var codex

func open_codex() -> void:
	await tap(KEY_B)
	check(game.book.tabs.current_tab == 0, "从外部按 B 先进入物品")
	game.book.select_page(codex.get_index())
	await frames()
	check(codex.is_visible_in_tree() and game._paused(), "图鉴在行囊内暂停探索")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	codex = game.book.codex
	await open_codex()
	for chapter: String in codex.buttons:
		check(codex.buttons[chapter].text.contains(" 0 / "), "初始进度为空 " + chapter)
	check(game.book.heading.text == "行囊与见闻", "初始没有称号")
	await capture("codex_new")
	await tap(KEY_V)
	check(game.martial_arts.is_visible_in_tree(), "从图鉴按 V 直接学武")
	await tap(KEY_ESCAPE)
	await tap(KEY_U)
	check(game.martial_arts.is_visible_in_tree(), "未学技能保留武学引导")
	await tap(KEY_ESCAPE)

	game.inventory["w01-ashen-echo@mutated"] = 1
	game.inventory["w02-ruinsplitter"] = 1
	game.equipment.open()
	check(game.equipment.fusion.fuse("w02-ruinsplitter", 0, "w01-ashen-echo@mutated").ok, "异变武器作为融合材料")
	game.equipment.close()
	game.inventory["s1-top"] = 1
	game.enter_region(game.npcs.region_of("lu-yan"))
	game.player_foot = game.npcs.position_of("lu-yan")
	await tap(KEY_E)
	await click(game.npc_exchange.recycle_button)
	check(game.npc_exchange.dismantle_gear("s1-top"), "拆解仅有的一件上衣")
	await tap(KEY_ESCAPE)
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies[4].hp = 0
	game._remove_dead()
	game.states.kilnwood.broken_pots = 5
	await open_codex()
	check(codex.buttons["地区野怪"].text.ends_with("1 / 6") and codex.kills.thorn == 1, "击败一只常驻荆棘花妖点亮一类野怪")
	check(codex.buttons["路边陶罐"].text.ends_with("2 / 30"), "各地陶罐按位计数")
	check(codex.buttons["武器"].text.ends_with("2 / 5") and codex.gear.has("s1-top"), "融合品、已消耗的异变材料与已拆的上衣仍在图鉴")
	await tap(KEY_ESCAPE)

	# A mixed collection makes missing pieces, partial progress and locked titles visible.
	for item: String in game.Loot.SETS.s1:
		if item != "s1-top": game.inventory[item + "@mutated"] = 2
	game.inventory["s2-boots"] = 3
	game.inventory["s2-boots@mutated"] = 1
	game.inventory["w02-ruinsplitter@mutated"] = 1
	for id: String in Maps.IDS:
		game.states[id].visited.fill(true)
		game.states[id].broken_pots = 7
	game.states.snowridge.visited[2] = false
	game.interiors.state.merge({"grove": 6, "post": 4, "quarry": 5, "archive": 3}, true)
	game.field_events.state.merge({"rescue": 2, "runes": 4, "fires": 0, "soaked": 63, "braziers": 7}, true)
	game.routes.state = {"wetland": 3, "causeway": 3}
	for id: String in game.get_node("Bosses").bosses:
		game.get_node("Bosses").bosses[id].hp = 0
		game.arena.records[id] = {"seconds": 8.2, "rank": "金印", "paid": true}
	game.arena.records.H08 = {"seconds": 22.5, "rank": "银印", "paid": true}
	game.arena.records["潮与夜"] = {"seconds": 31.2, "rank": "金印", "paid": true}
	game.camp_games.completed = game.CampGames.Game.TEAMS
	game.camp_games.rewarded = true
	await open_codex()
	check(game.book.heading.text.ends_with("地脉通明") and not game.book.heading.text.contains("八荒魁首"), "第八枚金印来自双首领，不解锁单挑称号")
	var progress := {"地图首领": "8 / 8", "地区野怪": "1 / 6", "防具套装": "1 / 5", "武器": "2 / 5", "地脉护符": "10 / 10", "路边陶罐": "30 / 30", "演武试炼": "9 / 12", "篝火游局": "1 / 2"}
	var rows := {"地图首领": 8, "地区野怪": 6, "防具套装": 5, "武器": 5, "地脉护符": 10, "路边陶罐": 10, "演武试炼": 12, "篝火游局": 2}
	var i := 0
	for title: String in progress:
		var button: Button = codex.buttons[title]
		await click(button)
		check(codex.page == title and button.text.ends_with(progress[title]) and codex.grid.get_child_count() == rows[title], "点击切换并核算 " + title)
		var rect: Rect2 = game.journal.get_global_rect()
		check(Rect2(0, 0, 1280, 720).encloses(rect) and rect.encloses(codex.grid.get_global_rect()) and rect.encloses(button.get_global_rect()), "720p 图鉴完整入屏 " + title)
		await capture("codex_%d" % i)
		i += 1
	await tap(KEY_B)
	game.arena.records.H08 = {"seconds": 18.1, "rank": "金印", "paid": true}
	game.states.snowridge.visited[2] = true
	await open_codex()
	for title: String in ["八荒魁首", "地脉通明", "山海纪行"]:
		check(game.book.heading.text.contains(title), "标题栏显示已获称号 " + title)
	await click(codex.buttons["演武试炼"])
	await capture("codex_titles")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
