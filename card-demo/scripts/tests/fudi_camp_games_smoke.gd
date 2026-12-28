extends "res://scripts/tests/fudi_progress_smoke.gd"

var table

func shot(tag: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await create_timer(0.38).timeout
	await capture("camp_" + tag)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	table = game.camp_games
	var original: int = game.inventory.crystal
	var old: Dictionary = game.persistence.capture()
	old.erase("camp_rewarded")
	check(game.persistence.valid(old), "旧档缺少首奖字段仍可读取")
	var bad := old.duplicate()
	bad.camp_rewarded = 1
	check(not game.persistence.valid(bad), "拒绝伪造的非布尔首奖标记")
	game.persistence.apply(old)
	check(not table.rewarded, "旧档映射为本轮首奖未领")
	var rest: Vector2 = Maps.MAPS[game.region].spawn * Maps.MAPS[game.region].size
	game.player_foot = rest + Vector2(96, 0)
	await tap(KEY_F)
	check(not table.visible, "远离休息点无法开局")
	game.player_foot = rest
	game._refresh_ui()
	await shot("rest")
	game.health = 72
	await tap(KEY_F)
	check(table.visible and game.health == 72 and not game.states[game.region].rested, "直接玩不消耗休息次数")
	await tap(KEY_ESCAPE)
	await tap(KEY_E)
	check(game.health == 100 and game.states[game.region].rested, "E 休息仍可恢复生命")
	check(game.dialogue.visible and game.play_button.is_visible_in_tree(), "休息弹窗可以进入")
	await click(game.play_button)
	check(table.visible and game._paused() and not game.dialogue.visible, "点击打开小游戏并暂停地图")
	var weather = game.get_node("Weather")
	var clock: float = weather.elapsed
	game.set_process(true)
	await tap(KEY_D)
	weather.tick(2.0)
	game.set_process(false)
	check(game.player_foot == rest and weather.elapsed == clock, "游玩期间人物和天气时钟静止")
	await shot("menu")
	for key in [KEY_J, KEY_B, KEY_C, KEY_M, KEY_E, KEY_F8]: await tap(key)
	check(not game.journal.visible and not game.equipment.is_open() and not game.tools.is_open() and not game.gm.is_open() and not game.dialogue.visible and game.cooldowns.j == 0, "菜单与战斗热键不穿透")
	await click(table.actions[1])
	await click(table.actions[7])
	check(table.held == 6 and table.opened.is_empty(), "鼠标选择保留箱")
	await click(table.actions[1])
	await shot("boxes")
	await tap(KEY_ESCAPE)
	check(not game._paused() and game.inventory.crystal == original and not table.rewarded, "中途离开无奖励")
	check(table.completed == 0, "中途退出不计入图鉴")
	await tap(KEY_F)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await shot("teams")
	await click(table.actions[3])
	check(table.team == 2 and table.round_no == 1, "方向键进入商队选择并点击加入")
	await shot("lots")
	var expected := [0, 0, 0, 0, 0]
	for turn in 3:
		var picked: Dictionary = table.lots[turn]
		await click(table.actions[turn + 1])
		check(table.lots[2] == picked and table.revealed == 1, "本队保留所选仓 %d" % turn)
		for i in 5:
			var lot: Dictionary = table.lots[i]
			expected[i] -= lot.cost
			for item in lot.goods:
				expected[i] += table.PRICES[item] * (2 if item == table.SPECIALS[i] else 1)
		await click(table.actions[1])
		if turn == 0: await shot("reveal")
		check(not table.rewarded and game.inventory.crystal == original, "未完成三轮前不发奖励")
		await click(table.actions[1])
		check(expected == table.totals, "逐件估价、专长翻倍、扣成本，五队净收益一致")
		if turn < 2: await click(table.actions[1])
	await shot("ranking")
	check(table.rewarded and game.inventory.crystal == original + 2, "挑仓完成后首奖入账")
	var saved: Dictionary = game.persistence.read_save()
	check(saved.camp_rewarded and int(saved.inventory.crystal) == original + 2, "领奖记录和灵晶同时保存")
	check(saved.camp_completed == table.Game.TEAMS, "只收录完成三轮的开箱大乱斗")
	await tap(KEY_ESCAPE)
	game.enter_region("post")
	game.states.post.rested = true
	game.player_foot = Maps.MAPS.post.spawn * Maps.MAPS.post.size
	await tap(KEY_F)
	check(table.visible and table.rewarded, "已用休息点可玩，跨域首奖共享")
	await open_game()
	table = game.camp_games
	check(table.rewarded and game.inventory.crystal == original + 2, "重新加载存档不重置首奖")
	await tap(KEY_F)
	await click(table.actions[1])
	await click(table.actions[1])
	for i in 6: await click(table.actions[1])
	check(table.left == 0 and table.opened.size() == 6 and 0 not in table.opened, "首轮剔除六箱，自留箱受保护")
	await shot("offer")
	var offered: int = table.offer
	var sum := 0
	for index in 26:
		if index not in table.opened: sum += table.boxes[index]
	check(offered == roundi(sum * 0.55 / 20), "首轮报价按含自留箱的剩余均分计算")
	await click(table.actions[1])
	check(has_text("本局得分    %d" % offered) and game.inventory.crystal == original + 2, "接受报价按报价结算，跨玩法不重复发奖")
	check(game.persistence.read_save().camp_completed == 3, "第二项完成时记录二十六匣，即使已领首奖")
	await shot("deal")
	await tap(KEY_ESCAPE)
	for id in Maps.IDS:
		game.enter_region(id)
		game.player_foot = Maps.MAPS[id].spawn * Maps.MAPS[id].size
		await tap(KEY_F)
		check(table.visible and table.rewarded, "休息点入口 " + id)
		await tap(KEY_ESCAPE)
	game.restart()
	await frames(6)
	game = current_scene
	game.set_process(false)
	table = game.camp_games
	check(not table.rewarded and table.completed == 0, "重开福地后首奖和图鉴重置")
	original = game.inventory.crystal
	await tap(KEY_F)
	for final_action in [1, 2]:
		await click(table.actions[1])
		table.actions[1].pressed.emit()
		var unique := {}
		for value in table.boxes: unique[value] = true
		check(unique.size() == 26 and unique.has(1000000), "26 个分值不重复")
		for amount in [6, 5, 4, 3, 2, 1, 1, 1, 1]:
			for i in amount: table.actions[1].pressed.emit()
			await frames(1)
			check(table.left == 0 and table.actions.size() == 3, "每轮开足数量进入报价")
			table.actions[2].pressed.emit()
		check(table.opened.size() == 24 and table.opened.find(25) == -1, "最终只剩自留和另一箱")
		if final_action == 1: await shot("swap")
		await click(table.actions[final_action])
		var score: int = table.boxes[0 if final_action == 1 else 25]
		check(has_text("本局得分    %d" % score) and game.inventory.crystal == original + 2, "保留、换箱按选择结算，同轮再玩不重复发奖")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

func has_text(content: String) -> bool:
	for node in table.board.get_children():
		if node is Label and node.visible and content in node.text: return true
	return false
