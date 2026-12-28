extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	game.enter_region("quarry")
	var gear = game.equipment
	var gems = gear.gems
	var bench = game.gem_cut
	var original: Rect2 = Rect2(game.dialogue.position, game.dialogue.size)
	game.player_foot = game.jeweler.FOOT + Vector2(0, 72)
	game._reset_arrival()
	game._refresh_ui()
	await tap(KEY_E)
	check(game.dialogue.visible and game._paused() and bench.layout.visible, "琢玉对话接管交互并暂停世界")
	check(bench.cut_button.disabled and gems.rough == 0, "无原石禁用开石")
	await tap(KEY_ESCAPE)
	await frames()
	check(not game.dialogue.visible and Rect2(game.dialogue.position, game.dialogue.size) == original, "退出归还原对话框尺寸")
	game.inventory["w05-bone-halberd"] = 1
	gear.equip_item("w05-bone-halberd")
	gems.rough = 2
	await tap(KEY_E)
	await capture("gem_bench")
	await click(bench.cut_button)
	var first: String = bench.result
	check(bench.cut_button.disabled and gems.rough == 1 and gems.bag[first] == 1, "确认立即扣一发一")
	await click(bench.cut_button)
	check(gems.rough == 1, "连点不重复结算")
	check(game.persistence.read_save().gems.bag[first] == 1, "动画前已保存结果")
	await tap(KEY_E)
	check(not bench.is_processing() and not game._paused() and gems.bag[first] == 1, "关闭动画不丢成品")
	await tap(KEY_E)
	await click(bench.cut_button)
	bench.set_process(false)
	bench.elapsed = 0.0
	bench._process(0.39)
	await capture("gem_saw")
	bench._process(bench.CUT_TIME)
	var result: String = bench.result
	check(bench.cut_button.disabled and not bench.mount_button.disabled and gems.rough == 0, "用完原石仍可去镶嵌")
	check(bench.title.text.contains(gems.TYPES[result].name), "成品名称与实际结算一致")
	await capture("gem_finished")
	await click(bench.mount_button)
	var ui = gear.gem_view
	check(gear.is_open() and not game.dialogue.visible and ui.visible and ui.gem == result, "从琢玉直接查看成品")
	await click(ui.slot_buttons.weapon)
	await click(ui.socket_button)
	check(gems.sockets.weapon == result, "镶进已穿武器")
	await capture("gem_mounted")
	var replacement := "ruby" if result != "ruby" else "jade"
	gems.bag[replacement] = 1
	var amount: int = gems.bag.get(result, 0)
	await click(ui.gem_buttons[replacement])
	await click(ui.socket_button)
	check(gems.sockets.weapon == replacement and gems.bag[result] == amount + 1, "替换退还旧石")
	await click(ui.unsocket_button)
	check(not gems.sockets.has("weapon") and gems.bag[replacement] == 1, "无损拆下")
	await tap(KEY_C)
	check(not game._paused(), "关闭装备后继续探索")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
