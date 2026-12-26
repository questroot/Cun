extends "res://scripts/tests/fudi_progress_smoke.gd"

const Text = preload("res://scripts/scenes/fudi_main_text.gd")
const SCREEN := Rect2(0, 0, 1280, 720)

# Place the hero at each landmark, then use the scene's keyboard and button handlers.
func visit(region: String, site: int) -> void:
	if game.region != region: game.enter_region(region)
	game.player_foot = Maps.site_position(region, site)
	game.model.position = game.player_foot
	game._update_camera()
	await tap(KEY_E)

func check_page(expected: Array) -> void:
	var quest = game.main_quest
	var rect: Rect2 = game.dialogue.get_global_rect()
	check(quest.layout.is_visible_in_tree() and game._paused() and quest.line.text == expected[1] and quest.portrait.texture.resource_path.get_file() == expected[0] + ".png", "角色立绘与本页对白一致 · " + expected[0])
	check(SCREEN.encloses(rect) and rect.encloses(quest.portrait.get_global_rect()) and rect.encloses(quest.close_button.get_global_rect()) and quest.line.get_visible_line_count() >= quest.line.get_line_count(), "720p 对话、立绘、按钮完整可见")

func check_story() -> void:
	var quest = game.main_quest
	check(quest.step == -1 and game.book.track_label.text.contains("旧灶台"), "初始指向旧灶台")
	await visit("grove", 0)
	await frames()
	check_page(["zhu-shen", Text.PROLOGUE])
	check(quest.accept_button.is_visible_in_tree() and game.story.action.is_visible_in_tree() and SCREEN.encloses(game.story.action.get_global_rect()), "旧灶台主线和灶台支线入口共存")
	await capture("main-offer")
	await tap(KEY_E)
	check(quest.step == -1 and not game.dialogue.visible, "未点击接取时 E 只关闭")
	await visit("grove", 1)
	check(game.states.grove.visited[1] and not quest.layout.visible, "提前调查药圃不触发主线")
	await tap(KEY_ESCAPE)
	await visit("grove", 0)
	await click(quest.accept_button)
	check(quest.step == 0 and game.book.tracked == "main" and game.story.state.stage == 0, "接取自动追踪主线，支线仍未接")
	await click(quest.next_button)
	check(quest.page == 1 and quest.step == 0, "按钮翻到第二页尚未结算")
	await tap(KEY_ESCAPE)
	check(quest.step == 0 and not game.dialogue.visible, "Esc 中断不跳过未读场次")
	await visit("post", 0)
	check(not quest.layout.visible and game.dialogue_text.text.contains("邮箱"), "异地调查保留邮箱原提示")
	await tap(KEY_E)
	for index in range(30):
		var region: String = Maps.IDS[index / 3]
		var site := index % 3
		var goal: Dictionary = game.book.target()
		check(goal.region == region and goal.point == Maps.site_position(region, site), "追踪指向实际调查点 %s/%d" % [region, site])
		await visit(region, site)
		check(quest.page == 0 and quest.step == index and game.states[region].visited[site], "调查与主线同步 %s/%d" % [region, site])
		for expected: Array in Text.CHAPTERS[index / 3].scenes[site]:
			check_page(expected)
			if index == 9 and quest.page == 0: await capture("main-echo")
			await tap(KEY_E)
		check(not game.dialogue.visible and quest.step == index + 1, "末页确认后推进一场")
		if index == 2:
			await tap(KEY_B)
			game.book.select_page(1)
			check(game.journal_text.text.contains(Text.CHAPTERS[0].recap) and not game.journal_text.text.contains(Text.CHAPTERS[1].recap) and game.book.replay_picker.item_count == 4, "只有已读场和已完成章可回顾")
			await click(game.book.replay_button)
			check_page(Text.CHAPTERS[0].scenes[2][0])
			check(quest.reviewing and not game.dialogue_text.visible, "回看单独呈现主线立绘")
			await capture("main-review")
			await tap(KEY_E)
			await tap(KEY_E)
			check(quest.step == 3 and game.journal.visible and not game.dialogue.visible, "回看完毕返回委托且不改变进度")
			await tap(KEY_B)
			check(game.persistence.save_now(), "跨章节存档")
			await open_game()
			quest = game.main_quest
			check(quest.step == 3 and game.states.post.visited[0] and game.book.tracked == "main" and game.book.target().region == "post", "重载恢复追踪并保留提前调查的线索")
	check(game._visited_total() == 30 and game.book.target().point == Maps.site_position("grove", 0), "十域三十处完成后指回旧灶台")
	await visit("grove", 0)
	for expected: Array in Text.ENDING:
		check_page(expected)
		if quest.page == 2: await capture("main-return")
		await tap(KEY_E)
	check(quest.step == 31 and game.book.tracked == "" and game.story.state.stage == 0, "尾声收束并解除追踪，不改变灶台支线")
	await visit("grove", 0)
	check(not quest.layout.visible and game.story.action.is_visible_in_tree(), "主线结束后仍可接灶台支线")
	await tap(KEY_ESCAPE)

func check_storage() -> void:
	check(game.persistence.save_now(), "完结存档可写入")
	await open_game()
	check(game.main_quest.step == 31, "重新载入保留主线结局")
	await tap(KEY_B)
	game.book.select_page(1)
	await frames()
	check(game.book.replay_picker.item_count == 32 and not game.book.task_ids.has("main") and SCREEN.encloses(game.book.replay_button.get_global_rect()), "完结可回看序章、三十场与尾声，不再列为追踪目标")
	await capture("main-journal")
	await click(game.book.replay_button)
	check_page(Text.ENDING[0])
	await tap(KEY_ESCAPE)
	check(game.main_quest.step == 31 and game.journal.visible, "Esc 退出尾声回看不重开任务")
	await tap(KEY_B)
	var previous: Dictionary = game.persistence.capture()
	previous.erase("main_step")
	var migrated: Dictionary = game.persistence.decode_snapshot({"version":3, "data":Save.encode(previous)})
	check(migrated.main_step == -1 and migrated.regions.snowridge.visited[2], "旧版已调查存档可接新主线")
	game.persistence.apply(migrated)
	await visit("grove", 0)
	check(game.main_quest.accept_button.is_visible_in_tree(), "三十处已调查不阻塞旧灶台接取")
	await tap(KEY_ESCAPE)
	game.request_restart()
	game.restart_confirm.get_ok_button().grab_focus()
	await tap(KEY_ENTER)
	await frames()
	game = current_scene
	game.set_process(false)
	check(game.main_quest.step == -1 and game._visited_total() == 0 and game.book.tracked == "", "确认新开一轮重置主线与调查")
