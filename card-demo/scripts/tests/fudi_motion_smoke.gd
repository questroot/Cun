extends "res://scripts/tests/fudi_progress_smoke.gd"

const Hero := preload("res://scripts/scenes/fudi_hero.gd")

func check_stride(hero: Hero, rate: int) -> void:
	var delta := 1.0 / rate
	for sector in 8:
		var step := Vector2.RIGHT.rotated(sector * TAU / 8) * 260.0 * delta
		hero.reset_strike()
		for tick in rate / 2: hero.update_movement(step, delta)
		var valid := hero.walking and hero.heading == sector
		var stance := hero.support
		hero.update_movement(Vector2.ZERO, delta)
		valid = valid and not hero.walking and hero.texture == hero.motion_art and hero.frame_coords == Vector2i(sector, 1 + stance * 2)
		var frame := hero.frame
		var time := hero.stop_left
		hero.update_movement(Vector2.ZERO, 0.0)
		valid = valid and frame == hero.frame and time == hero.stop_left
		for tick in ceili(0.06 * rate) - 1: hero.update_movement(Vector2.ZERO, delta)
		valid = valid and hero.frame_coords == Vector2i(sector, 2 + stance * 2)
		for tick in ceili(0.08 * rate): hero.update_movement(Vector2.ZERO, delta)
		valid = valid and hero.stop_left == 0.0 and hero.heading == sector
		if sector == 2:
			valid = valid and hero.frame == 0 and hero.texture == hero.weapon_art
		else:
			valid = valid and hero.frame == sector and hero.texture == hero.motion_art
		check(valid, "%d 帧每秒，按支撑脚收步、暂停冻结、定向站立 %s" % [rate, hero.facing])

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	var hero: Hero = game.model
	var gear = game.equipment
	var point: Vector2 = game.player_foot
	hero.update_movement(Vector2.UP * 4, 0.02)
	hero.update_movement(Vector2.ZERO, 0.20)
	for item: String in ["", "w01-ashen-echo", "w02-ruinsplitter", "w03-prism-saber", "w06-falling-crag", "w05-bone-halberd"]:
		if item != "":
			game.inventory[item] = 1
			gear.equip_item(item)
		var id := "base" if item == "" else item.left(3)
		var sheet := hero.motion_art
		check(sheet.resource_path.ends_with("fudi-motion-%s.png" % id) and sheet.get_size() == Vector2(1792, 3808)
			and hero.texture == sheet and hero.frame_coords == Vector2i(6, 0)
			and gear.equipped_portrait.frame == 0, "背身站姿切换武器，面板正面 " + id)
		hero.reset_strike()
		hero.update_movement(Vector2.ZERO, 1.22)
		check(hero.texture == sheet and hero.frame_coords == Vector2i(2, 15), "待机眨眼 " + id)
		var sprint := true
		for direction in 8:
			hero.reset_strike()
			hero.running = true
			var shift := Vector2.RIGHT.rotated(direction * TAU / 8) * hero.step_distance * 1.36
			var used := {}
			for step in 8:
				hero.update_movement(shift * (0.5 if step == 0 else 1.0), 0.065)
				sprint = sprint and hero.texture == sheet and hero.frame_coords.x == direction and hero.frame_coords.y in range(7, 15)
				sprint = sprint and hero.ANCHORS.data.feet[direction * 8 + int(hero.walk_phase)][hero.support][2] and not used.has(hero.frame)
				used[hero.frame] = true
		check(sprint, "八向各八帧奔跑，支撑脚落地 " + id)
		hero.reset_strike()
		hero.update_movement(Vector2.UP * 4, 0.02)
		hero.update_movement(Vector2.ZERO, 0.20)
	game.inventory["s4-top"] = 1
	gear.equip_item("s4-top")
	for rate in [30, 60, 120]: check_stride(hero, rate)
	for turn in range(1, 8):
		hero.reset_strike()
		hero.update_movement(Vector2.RIGHT * 25.0, 0.10)
		var support := hero.support
		var step := Vector2.RIGHT.rotated(turn * TAU / 8) * 2.0
		hero.update_movement(step, 0.01)
		var valid := hero.heading == turn and hero.support == support
		if turn in [1, 7]:
			valid = valid and hero.texture == hero.weapon_art
		else:
			valid = valid and hero.texture == hero.motion_art and hero.frame_coords.y in [5, 6]
		hero.update_movement(step, 0.10)
		check(valid and hero.texture == hero.weapon_art and hero.frame == 1 + turn * 8 + int(hero.walk_phase), "转向保持支撑脚并跟上目标 " + hero.facing)
	hero.reset_strike()
	hero.update_movement(Vector2.RIGHT * 5, 0.1)
	hero.update_movement(Vector2.RIGHT.rotated(deg_to_rad(24)) * 5, 0.1)
	check(hero.facing == "E" and is_equal_approx(hero.walk_phase, 10.0 / hero.step_distance), "方向边界小幅抖动，按实际位移走步")
	hero.update_movement(Vector2.ZERO, 0.01)
	hero.update_movement(Vector2.LEFT * 3, 0.01)
	hero.update_movement(Vector2.RIGHT * 3, 0.01)
	check(hero.walking and hero.stop_left == 0 and hero.heading == 0, "收步中反向连点立即起步")
	for kind: String in ["j", "dodge"]:
		hero.update_movement(Vector2.UP * 4, 0.01)
		hero.update_movement(Vector2.ZERO, 0.01)
		hero.strike(kind, Vector2.LEFT, 0)
		var expected := 89 if kind == "j" else 144
		check(hero.action == kind and hero.frame == expected and hero.stop_left == 0, "收步立即打断并播放首帧 " + kind)
		hero.update_movement(Vector2.ZERO, 0.4)
		check(hero.texture == hero.motion_art and hero.frame == 4 and game.player_foot == point, "回正保持攻击方向，脚点不变 " + kind)
	var room = game.interiors
	room._open("archive", Vector2(75, 128))
	room._move(Vector2.UP * 9, 0.12)
	check(room.hero.frame == 50 and room.reflection.frame == 50, "室内按逻辑步距推进，倒影与本体同相")
	room._move(Vector2.ZERO, 0.20)
	check(room.hero.frame == 6 and room.reflection.frame == 6 and room.hero.flip_h != room.reflection.flip_h,
		"室内收步朝北，人物镜像翻转")
	room._open("post", Vector2(160, 128))
	check(room.hero.frame == 0 and not room.hero.walking, "换室不继承旧步态")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
