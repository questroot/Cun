extends "res://scripts/tests/fudi_progress_smoke.gd"

const Field = preload("res://scripts/scenes/fudi_field_events.gd")
const Landscape = preload("res://scripts/scenes/fudi_landscape.gd")

func check_stairs() -> void:
	var origin: Vector2 = Landscape.TERRACES.refuge[0]
	var art: Image = Landscape.TERRACES.refuge[1].get_image()
	for i in 8:
		var x := 38 + i * 10
		var north := art.get_height()
		var south := 0
		var covered := true
		for y in range(0, art.get_height(), 2):
			var full := true
			for u in range(x, x + 10, 2):
				var foot := origin + Vector2(u + 1, y + 1) * 2.5
				if not Maps.walkable("refuge", foot, 0): full = false
				if Maps.walkable("refuge", foot) and art.get_pixel(u, y).a < 1.0: covered = false
			if full:
				north = mini(north, y)
				south = y + 2
		# Both parapets have a one-pixel gold lip four pixels above the footing.
		var lip := Color("#ffe5ac")
		check(covered and north < south and art.get_pixel(x + 4, north - 4).is_equal_approx(lip)
			and art.get_pixel(x + 4, south - 4).is_equal_approx(lip), "石阶踏面与南北栏基对齐通行网格 %d" % (i + 1))
	var solid := 0
	var soft := 0
	for y in range(12, 178):
		for x in range(118, 240):
			var alpha := art.get_pixel(x, y).a
			if alpha == 1.0: solid += 1
			elif alpha > 0.0: soft += 1
	check(solid > 0 and soft == 0, "归航灯与转镜前整石硬边")

func check_mirror() -> void:
	var sheet: Image = game.field_events.art.relay.get_image()
	check(sheet.get_size() == Vector2i(960, 320), "转镜四向各有十二帧")
	var base := sheet.get_region(Rect2i(0, 58, 80, 22)).get_data()
	var fixed := true
	var faces: Array[Image] = []
	for frame in 48:
		var origin := Vector2i(frame % 12, frame / 12) * 80
		var sprite := sheet.get_region(Rect2i(origin, Vector2i(80, 80)))
		if sprite.get_region(Rect2i(0, 58, 80, 22)).get_data() != base: fixed = false
		faces.append(sprite.get_region(Rect2i(0, 0, 80, 50)))
	check(fixed, "转镜整圈石座保持不动")
	var side := faces[6].get_used_rect().size.x
	check(side >= 9 and side < faces[42].get_used_rect().size.x / 2, "镜框侧身显出铜边厚度")
	check(faces[18].get_data() != faces[42].get_data(), "镜背铜纹与正面琉璃有别")

func stand(foot: Vector2) -> void:
	game.player_foot = foot
	game.model.position = foot
	game._update_camera()
	game.world_canvas.queue_redraw()

func approach(foot: Vector2) -> void:
	stand(game.move_world(game.player_foot, foot - game.player_foot))
	check(game.player_foot.distance_to(foot) < 1.0 and game.interaction_target().get("kind") == "event", "能走到机关并交互 " + str(foot))

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	game.enter_region("refuge")
	check_stairs()
	check_mirror()
	var field = game.field_events
	var old: Dictionary = game.persistence.capture()
	old.field_events.erase("beacon")
	check(game.persistence.valid(old) and field.markers("refuge").has(Field.LAMP), "原版 v5 可继续，救援与引灯同时可见")
	for invalid: Variant in [-1, 17, 3.5, "3"]:
		old.field_events.beacon = invalid
		check(not game.persistence.valid(old), "拒绝无效灯座状态 %s" % invalid)
	stand(Field.BEACON)
	check(field.target().is_empty(), "引光前不能直接领奖")
	stand(Field.LAMP + Vector2(-68, 0))
	var begin: Vector2 = field.cat.foot
	field.tick(0.25)
	check(field.cat.foot != begin, "沿台下支路跟猫找灯座")
	game.menu.show()
	var paused: Vector2 = field.cat.foot
	game._process(0.1)
	await tap(KEY_E)
	check(field.beacon == 8 and field.cat.foot == paused, "菜单中引路和转动均暂停")
	game.menu.hide()
	await tap(KEY_E)
	check(field.beacon == 15, "灯座从西转向北，转镜从东反转向北")
	field.tick(Field.TURN_TIME * 0.5)
	check(field.mirror_frame() == 42, "反转中途经过琉璃正面")
	game.menu.show()
	game._process(0.12)
	game.menu.hide()
	check(field.mirror_frame() == 42, "菜单中转镜停在原帧")
	await tap(KEY_E)
	check(field.mirror_frame() == 42, "连按灯座从当前角度续转")
	check(field.beacon == 2 and field.markers("refuge").has(Field.MIRROR), "光线越过石阶，目标变为转镜")
	var clear := true
	for i in 20:
		field.tick(0.1)
		if not Maps.walkable("refuge", field.cat.foot) or field.cat.foot.y < Field.LAMP.y + 70: clear = false
	check(clear and field.cat.foot.x > Field.LAMP.x, "猫沿石阶跑过台下灯座，避开灯座和朝向标签")
	check(field.mirror_frame() == 24, "两次反转后停在西向")
	check(game.persistence.save_now(), "保存两座机关方位")
	await open_game()
	field = game.field_events
	check(game.region == "refuge" and field.beacon == 2 and field.mirror_frame() == 24, "读档保留引灯进度与镜面朝向")
	approach(Field.MIRROR + Vector2(-68, 0))
	await tap(KEY_E)
	check(field.beacon == Field.ALIGNED and field.markers("refuge").has(Field.BEACON), "光线向北折向归航灯")
	check(field.mirror_frame() == 24, "顺转从西向起步")
	field.tick(Field.TURN_TIME * 0.5)
	check(field.mirror_frame() == 30, "顺转中途经过镜框侧面")
	await tap(KEY_E)
	check(field.beacon == Field.ALIGNED and field.target().is_empty(), "光路锁定，无法误转或隔空领奖")
	field.tick(4.0)
	check(field.mirror_frame() == 36 and field.pending_turns == 0.0, "转镜向北停稳后亮灯")
	check(field.cat.foot.distance_to(Field.BEACON) < 140 and field.cat.foot.x < Field.BEACON.x, "引路猫停在航灯西侧，避开东侧陶罐")
	game.world_canvas.queue_redraw()
	await capture("terrace_linked")
	approach(Field.BEACON + Vector2(-68, 0))
	var stones: int = game.inventory.spirit_stone
	var copper: int = game.inventory.copper
	await tap(KEY_E)
	check(field.beacon == Field.CLAIMED and field.markers("refuge") == [Field.SURVIVOR], "收下谢礼，不影响伤员标记")
	check(field.state.rescue == 0 and game.states.refuge.visited == [false, false, false], "独立于守旗与主线")
	check(game.persistence.save_now(), "存档保留归航灯")
	await open_game()
	await tap(KEY_E)
	check(game.field_events.mirror_frame() == 36, "领奖后读档仍朝向北面的归航灯")
	check(game.field_events.beacon == Field.CLAIMED and game.inventory.spirit_stone == stones + 1 and game.inventory.copper == copper + 3, "重载后不能重复领奖")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await frames()
	quit(1 if failures else 0)
