extends "res://scripts/tests/fudi_progress_smoke.gd"
const Buildings = preload("res://scripts/scenes/building_catalog.gd")

func enter(id: String) -> void:
	game.enter_region(id)
	game.player_foot = Buildings.entrance(id)
	game._refresh_ui()
	check(Maps.walkable(id, game.player_foot) and game.interaction_target().get("kind") == "interior", id + " 建筑门前可达且可交互")
	await tap(KEY_E)
	check(game.interiors.active and game._paused() and game.interiors.room == id, id + " E 进入室内并暂停室外")
	var view: Dictionary = root.get_node("AIPlayBridge")._observe()
	check(not game.hint.is_visible_in_tree() and not view.texts.has(game.hint.text) and view.buttons.is_empty(), id + " 进屋后不再读出室外提示或按钮")
	check(view.visible == [game.play_visible()] and view.visible[0].location == game.interiors.heading.text and view.texts.has(game.interiors.goal.text), id + " 只观察当前房间和可见目标")
	await capture("room_" + id)

func hold_key(code: Key, ms: int) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if pressed:
			for t in range(0, ms, 100):
				game.interiors._process(mini(100, ms - t) / 1000.0)

func use_spot(spot: String) -> void:
	# Traverse the actual collision mask without teleporting through furniture.
	var rooms = game.interiors
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 160, 72)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in 160:
		for y in range(32, 72):
			grid.set_point_solid(Vector2i(x, y), not rooms._walkable(Vector2(x, y) * 2))
	var target: Vector2 = rooms.POINTS[rooms.room][spot]
	var path := grid.get_id_path(Vector2i((rooms.foot / 2).round()), Vector2i((target / 2).round()))
	for cell: Vector2i in path:
		rooms._move(Vector2(cell) * 2 - rooms.foot, 0.02)
	check(not path.is_empty() and rooms.foot.distance_to(target) <= 2 and rooms._walkable(rooms.foot), rooms.room + " 步行至 " + spot)
	await tap(KEY_E)

func check_residents() -> void:
	for id: String in ["grove", "post", "quarry", "archive"]:
		await enter(id)
		await use_spot("resident")
		check(game.interiors.prompt.text.contains(game.interiors.RESIDENTS[id][1]) and game.interiors.state[id] == 0, id + " 居民给出提示，保留原机关")
		await tap(KEY_ESCAPE)

func check_halls() -> void:
	var rooms = game.interiors
	var legacy: Dictionary = game.persistence.capture()
	legacy.interiors = {"grove": 6, "post": 4, "quarry": 5, "archive": 3}
	var loaded: Dictionary = game.persistence.decode_snapshot({"version": Save.VERSION, "data": Save.encode(legacy)})
	check(loaded.interiors == rooms.state, "旧档保留四馆进度并开放六馆")
	for id: String in rooms.INNER:
		await enter(id)
		var steps: Array = rooms.STEPS[id]
		var reward: Array = rooms.REWARDS[id]
		var before: int = game.inventory[reward[0]]
		check(game.play_visible().objects.any(func(o): return o.kind == "resident"), id + " 可见居民")
		await use_spot("inside")
		check(rooms.room == id + "_inner" and rooms.heading.text.contains(rooms.INNER[id]), id + " 北门进入内室")
		await use_spot(steps[1])
		check(rooms.state[id] == 0, id + " 未接委托不能提前完成")
		await use_spot("outside")
		await use_spot("resident")
		check(rooms.state[id] == 1 and rooms.prompt.text.contains(rooms.RESIDENTS[id][1]), id + " 与主厅居民交谈接取")
		await use_spot("inside")
		if id in ["ruins", "causeway"]:
			await use_spot(steps[1])
			await use_spot(steps[1])
			check(rooms.state[id] == 1, id + " 操作失误可重试")
		for i in range(1, steps.size() - 1):
			await use_spot(steps[i])
			check(rooms.state[id] == i + 1, id + " 机关进度 " + str(i))
		await capture("room_" + id + "_inner")
		await use_spot("outside")
		check(rooms.room == id and game.inventory[reward[0]] == before, id + " 返回主厅等待交付")
		await use_spot("resident")
		await use_spot("resident")
		check(rooms._done() and game.inventory[reward[0]] == before + reward[1], id + " 当地委托完成只发一次")
		await tap(KEY_ESCAPE)
	var saved: Dictionary = rooms.state.duplicate()
	await open_game()
	check(game.interiors.state == saved and game.persistence.valid(game.persistence.capture()), "十馆进度可读回并再次保存")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.content_scale_size = Vector2i(1280, 720)
	await frames()
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	for bad: Variant in [null, {}, {"grove": 0, "post": 0, "quarry": -1, "archive": 0}, {"grove": 0, "post": 0, "quarry": 1.5, "archive": 0}, {"grove": 7, "post": 0, "quarry": 0, "archive": 0}]:
		check(not game.interiors.valid_state(bad), "拒绝错误建筑进度 " + str(bad))
	await check_residents()
	await enter("grove")
	var entrance: Vector2 = game.player_foot
	for key: Key in [KEY_C, KEY_M, KEY_B, KEY_V, KEY_F8, KEY_J]:
		await tap(key)
	check(not game.tools.is_open() and not game.equipment.is_open() and not game.journal.visible and not game.get_meta("fudi_gm_open", false) and game.effects.is_empty(), "室内阻止打开室外面板或出招")
	hold_key(KEY_W, 100)
	check(game.interiors.foot.y < 128 and game.player_foot == entrance, "W 只移动室内角色")
	await use_spot("green_guest")
	check(game.interiors.state.grove == 0, "未做菜不能完成订单")
	game.interiors._move(Vector2(0, -7), 0.1)
	check(game.interiors.foot.y >= 113, "桌子有碰撞")
	await use_spot("greens")
	await use_spot("stove")
	await tap(KEY_ESCAPE)
	check(not game._paused() and game.player_foot == entrance, "Esc 回到原入口")
	await open_game()
	check(not game.interiors.active and game.interiors.state.grove == 2 and game.player_foot.is_equal_approx(entrance), "读档后人在屋外，保留出锅状态")
	await tap(KEY_E)
	for spot: String in ["green_guest", "berry", "stove", "red_guest", "red_guest"]:
		await use_spot(spot)
	check(game.inventory.herb == 3 and game.interiors.state.grove == 6, "两桌上菜并只结算一次")
	await tap(KEY_ESCAPE)
	var safe := true
	var reached := false
	for i in 400:
		game.npcs.tick(0.1)
		var pos: Vector2 = game.npcs.position_of("ye-ting")
		safe = safe and Maps.walkable("grove", pos)
		if pos.distance_to(game.Routes.MARKET) < 130:
			reached = true
			break
	check(safe and reached, "开饭后叶汀沿可走路面送药到南市")
	game.player_foot = game.Routes.MARKET
	game.inventory.berry = 1
	await tap(KEY_E)
	check(game.inventory.berry_tonic == 1 and game.inventory.berry == 0, "食堂完工后开启摊位半价")
	await enter("post")
	check(game.play_visible().objects.size() == 4, "未开密室时不报告隐藏门")
	for spot: String in ["desk", "west", "east", "west", "door"]:
		await use_spot(spot)
	check(game.interiors.room == "chamber", "日出、日落印开密室")
	await capture("room_chamber")
	hold_key(KEY_W, 160)
	check(game.interiors._nearby() == "back", "密室信封与出口的交互区重叠时选最近的出口")
	await use_spot("letters")
	await use_spot("back")
	check(game.interiors.room == "post" and game.inventory.paper_ash == 2, "取信后能回到邮驿")
	await tap(KEY_ESCAPE)
	await enter("quarry")
	var view: Dictionary = game.play_visible()
	check(view.player_room == {"x": 160.0, "y": 128.0} and view.player_screen == {"x": 640.0, "y": 584.0}, "大殿出生点室内坐标与屏幕脚点一致")
	check(view.objects.size() == 4 and view.objects.any(func(o): return o.title == "汽阀" and o.x == 240 and o.y == 412), "大殿显示三处机关和汽阀实际位置")
	check(view.visible_terrain.size() == 4 and view.visible_terrain[0].visible_bounds == {"x": 168.0, "y": 304.0, "width": 148.0, "height": 100.0}, "机台矩形换算为屏幕坐标")
	await use_spot("lift")
	check(game.interiors.room == "quarry", "未开汽阀时升降梯不可用")
	await tap(KEY_ESCAPE)
	var outside: Dictionary = root.get_node("AIPlayBridge")._observe()
	check(game.hint.is_visible_in_tree() and outside.texts.has(game.hint.text) and not outside.buttons.is_empty() and not outside.visible[0].has("player_room"), "Esc 恢复室外提示、按钮和观察")
	await tap(KEY_E)
	hold_key(KEY_W, 810)
	hold_key(KEY_A, 1050)
	hold_key(KEY_A, 100)
	check(game.interiors._nearby().is_empty(), "机台右上方不能隔机台开阀")
	hold_key(KEY_S, 280)
	check(game.interiors.foot.distance_to(Vector2(79, 87)) < 1 and game.interiors.prompt.text.contains("扭转汽阀"), "按键重放走到机台右下角可操作汽阀")
	await capture("room_valve")
	await tap(KEY_E)
	check(game.interiors.state.quarry == 1 and game.interiors.goal.text.contains("升降梯"), "右下角按 E 开阀并引导上楼")
	await use_spot("lift")
	await capture("room_hoist")
	view = game.play_visible()
	var wheels: Array = view.objects.map(func(o): return o.title)
	check(wheels.has("升降梯") and wheels.has("左轮") and wheels.has("右轮"), "锻压层入场即展示升降梯与左右转轮")
	check(not game.interiors.fog.visible and view.visible_terrain.size() == 5, "锻压层无雾，完整显示五块机台与障碍")
	await use_spot("right")
	await tap(KEY_ESCAPE)
	await tap(KEY_E)
	check(game.interiors.state.quarry == 2 and game.interiors.goal.text.contains("上楼"), "中途回到底层保留锻压进度并提示上楼")
	await use_spot("lift")
	await use_spot("right")
	check(game.interiors.state.quarry == 1, "锻压顺序错误可重试")
	for spot: String in ["right", "left", "right", "lift", "forge"]:
		await use_spot(spot)
	await use_spot("forge")
	check(game.interiors.room == "quarry" and game.interiors.state.quarry == 5 and game.inventory.ore == 4, "升降梯往返完成锻压，只领取一次玄铁")
	await tap(KEY_ESCAPE)
	await enter("archive")
	check(game.play_visible().objects.all(func(o): return o.kind == "resident"), "档案馆不透露未点亮的印记位置")
	hold_key(KEY_W, 340)
	hold_key(KEY_A, 150)
	check(game.interiors._nearby().is_empty(), "距月印约 15 时仍在镜阵交互范围外")
	await use_spot("moon")
	check(game.interiors.hero.position.x + game.interiors.reflection.position.x == 1280 and game.interiors.reflection.visible, "镜像与本体左右对称")
	await use_spot("star")
	check(game.interiors.state.archive == 0, "镜印顺序错误可重试")
	for spot: String in ["moon", "sun", "star", "star"]:
		await use_spot(spot)
	check(game.inventory.crystal == 2, "三印合一只结算一次")
	await open_game()
	check(game.interiors.state == game.Interiors.INITIAL.merged({"grove": 6, "post": 4, "quarry": 5, "archive": 3}, true), "重载保留四处完整进度")
	await tap(KEY_E)
	await use_spot("star")
	check(game.inventory.crystal == 2, "读档后再进馆不重复领取奖励")
	await tap(KEY_ESCAPE)
	game.player_foot = game.Routes.MIRRORS[0]
	for dest: int in [1, 0]:
		await tap(KEY_E)
		check(game.player_foot.distance_to(game.Routes.MIRRORS[dest]) < 80 and Maps.walkable("archive", game.player_foot), "室内完成合印后可在南廊双向穿镜")
	await check_halls()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
