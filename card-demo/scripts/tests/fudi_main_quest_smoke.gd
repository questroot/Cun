extends "res://scripts/tests/fudi_progress_smoke.gd"

const Text = preload("res://scripts/scenes/fudi_main_text.gd")
const SCREEN := Rect2(0, 0, 1280, 720)
const Lighting = preload("res://scripts/scenes/fudi_lighting.gd")
var chimes := 0

func _heard(cue: String) -> void:
	if cue == "chime": chimes += 1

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
	game.sound_requested.connect(_heard)
	var quest = game.main_quest
	var atlas_target: Callable = game.tools.atlas.get_meta("task_provider")
	check(quest.step == -1 and quest.target().is_empty() and not game.book.track_label.visible, "未接主线不显示追踪栏")
	var legacy: Dictionary = game.persistence.capture()
	legacy.tracked_task = "main"
	game.persistence.apply(legacy)
	check(game.book.tracked == "" and game.book.target().is_empty() and atlas_target.call().is_empty(), "旧档未接主线清除主世界、小地图和舆图追踪")
	await tap(KEY_B)
	game.book.select_page(1)
	check(not game.book.main_track.visible and game.journal_text.text.contains("找祝婶接取主线"), "委托页保留接取说明，隐藏未接主线追踪按钮")
	await tap(KEY_B)
	await visit("grove", 0)
	await frames()
	check_page(["zhu-shen", Text.PROLOGUE])
	check(quest.accept_button.is_visible_in_tree() and game.story.action.is_visible_in_tree() and SCREEN.encloses(game.story.action.get_global_rect()), "旧灶台主线和灶台支线入口共存")
	await capture("main-offer")
	await tap(KEY_E)
	check(quest.step == -1 and not game.dialogue.visible and atlas_target.call().is_empty() and not game.book.track_label.visible, "先不接只关闭对话，不显示信标")
	await visit("grove", 1)
	check(game.states.grove.visited[1] and not quest.layout.visible, "提前调查药圃不触发主线")
	await tap(KEY_ESCAPE)
	await visit("grove", 0)
	await click(quest.accept_button)
	check(quest.step == 0 and game.book.tracked == "main" and game.story.state.stage == 0, "接取自动追踪主线，支线仍未接")
	check(game.book.track_label.visible and atlas_target.call().point == Maps.site_position("grove", 0), "接取后舆图与追踪栏启用")
	await click(quest.next_button)
	check(quest.page == 1 and quest.step == 0, "按钮翻到第二页尚未结算")
	await tap(KEY_ESCAPE)
	check(quest.step == 0 and not game.dialogue.visible, "Esc 中断不跳过未读场次")
	await visit("post", 0)
	check(not quest.layout.visible and game.dialogue_text.text.contains("邮箱"), "异地调查保留邮箱原提示")
	await tap(KEY_E)
	check(quest.site_echoes.is_empty() and chimes == 0, "接取、暂离和提前调查不产生主线回响")
	for index in range(30):
		var region: String = Maps.IDS[index / 3]
		var site := index % 3
		var goal: Dictionary = game.book.target()
		check(goal.region == region and goal.point == Maps.site_position(region, site), "追踪指向实际调查点 %s/%d" % [region, site])
		await visit(region, site)
		if site == 0: check(quest.site_echoes.is_empty(), "切图清除调查回响 " + region)
		check(quest.page == 0 and quest.step == index and game.states[region].visited[site], "调查与主线同步 %s/%d" % [region, site])
		for expected: Array in Text.CHAPTERS[index / 3].scenes[site]:
			check_page(expected)
			if index == 9 and quest.page == 0: await capture("main-echo")
			await tap(KEY_E)
		check(not game.dialogue.visible and quest.step == index + 1, "末页确认后推进一场")
		var echo: Dictionary = quest.site_echoes.back()
		var destination: Vector2 = quest.target().point
		if site == 2:
			var via: String = {"refuge": "grove", "snowridge": "wetland"}.get(region, quest.target().region)
			for gate: Array in Maps.MAPS[region].exits:
				if gate[0] == via: destination = gate[1] * Maps.MAPS[region].size
		check(chimes == index + 1 and echo.point == goal.point and echo.direction.is_equal_approx(goal.point.direction_to(destination)), "金萤由调查点飞向下个站点或实际出口，风铃仅响一次 %s/%d" % [region, site])
		if index == 0:
			game.menu.show()
			game._process(2)
			game.menu.hide()
			check(echo.left == 1.1, "暂停冻结调查回响")
			quest.tick(0.55)
			game.world_canvas.queue_redraw()
			await capture("main_fireflies")
			check(is_equal_approx(echo.left, 0.55), "回响持续到中途")
			quest.tick(0.55)
			check(quest.site_echoes.is_empty(), "1.1 秒后回响消散")
		if index == 2:
			quest.tick(1.1)
			await tap(KEY_B)
			game.book.select_page(1)
			check(game.journal_text.text.contains(Text.CHAPTERS[0].recap) and not game.journal_text.text.contains(Text.CHAPTERS[1].recap) and game.book.replay_scenes.size() == 4 and game.book.replay_index == 2, "只有已读场和已完成章可回顾")
			await click(game.book.replay_button)
			check_page(Text.CHAPTERS[0].scenes[2][0])
			check(quest.reviewing and not game.dialogue_text.visible, "回看单独呈现主线立绘")
			await capture("main-review")
			await tap(KEY_E)
			await tap(KEY_E)
			check(quest.step == 3 and game.journal.visible and not game.dialogue.visible, "回看完毕返回委托且不改变进度")
			check(quest.site_echoes.is_empty() and chimes == 3, "回看不重复点灯鸣铃")
			await tap(KEY_B)
			check(game.persistence.save_now(), "跨章节存档")
			await open_game()
			quest = game.main_quest
			game.sound_requested.connect(_heard)
			check(quest.step == 3 and game.states.post.visited[0] and game.book.tracked == "main" and game.book.target().region == "post", "重载恢复追踪并保留提前调查的线索")
	check(game._visited_total() == 30 and game.book.target().point == Maps.site_position("grove", 0), "十域三十处完成后指回旧灶台")
	await visit("grove", 0)
	for expected: Array in Text.ENDING:
		check_page(expected)
		if quest.page == 2: await capture("main-return")
		await tap(KEY_E)
	check(quest.site_echoes.is_empty() and chimes == 30, "尾声不额外生成引路回响")
	check(quest.step == 31 and game.book.tracked == "" and not game.book.track_label.visible and game.book.target().is_empty() and game.story.state.stage == 0, "尾声收束并解除追踪，不改变灶台支线")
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
	check(game.book.replay_scenes.size() == 32 and not game.book.task_buttons.has("main") and SCREEN.encloses(game.book.replay_button.get_global_rect()), "完结可回看序章、三十场与尾声，不再列为追踪目标")
	await click(game.book.replay_controls.get_child(0))
	check(game.book.replay_index == 29 and game.book.replay_button.text.contains(game.main_quest.scene_name(29)), "主线卡片能回退到已读末章")
	await click(game.book.replay_controls.get_child(2))
	check(game.book.replay_index == 30 and game.book.replay_controls.get_child(2).disabled, "主线卡片尾声为回看上界")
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
	if DisplayServer.get_name() != "headless": await check_stove()

func _stove_image() -> Image:
	game.story.refresh()
	await frames()
	await RenderingServer.frame_post_draw
	var point: Vector2i = game.world_to_screen(Maps.site_position("grove", 0))
	return root.get_texture().get_image().get_region(Rect2i(point - Vector2i(96, 128), Vector2i(216, 144)))

func check_stove() -> void:
	var lighting: Lighting
	for child in game.world_canvas.get_children():
		if child is Lighting: lighting = child
	var stove := Maps.site_position("grove", 0)
	game.player_foot = stove + Vector2(0, 145)
	game.model.position = game.player_foot
	game._update_camera()
	game.main_quest.step = 14
	var before := await _stove_image()
	game.main_quest.step = 15
	var letter := await _stove_image()
	var seal := Vector2i(154, 104)
	check(before.get_pixelv(seal) != letter.get_pixelv(seal) and letter.get_pixelv(seal).to_rgba32() >> 8 == 0xc33729, "第十五处调查后桌上出现红印家书")
	game.main_quest.step = 31
	var ending := await _stove_image()
	var thread := Vector2i(181, 82)
	check(letter.get_pixelv(thread) != ending.get_pixelv(thread) and ending.get_pixelv(thread).to_rgba32() >> 8 == 0xd73121, "主线完结后第十一双红线筷子独立于修灶出现")
	game.story.state.stage = 3
	var warm := await _stove_image()
	var smoke := Rect2i(80, 16, 48, 50)
	check(warm.get_region(smoke).get_data() != ending.get_region(smoke).get_data(), "修灶后炉口上方可见炊烟")
	check(lighting.lights[0].z == 355 and lighting.lights[0].w > 1.18, "灶台暖光提亮并扩大至355像素")
	await capture("main_stove")
	game.set_smooth_graphics(true)
	var smooth := await _stove_image()
	check(smooth.get_region(smoke).get_data() != warm.get_region(smoke).get_data() and lighting.lights[0].z == 355, "流畅档简化炊烟并保留灶台暖光")
