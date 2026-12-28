extends SceneTree
const Skills = preload("res://scripts/scenes/boss_skills.gd")
const Catalog = preload("res://scripts/scenes/boss_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
var game
var bosses
var checks := 0
var failures := 0

func _initialize() -> void:
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s: %s" % ["PASS" if ok else "FAIL", message])

func frames() -> void:
	for i in range(3):
		await process_frame

func key(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func open_fudi(hard_mode := false) -> void:
	if current_scene != null:
		current_scene.free()
	game = load("res://scenes/Fudi.tscn").instantiate()
	game.hard_mode = hard_mode
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	await frames()
	bosses = game.get_node("Bosses")

func reachable_cells(id: String) -> Dictionary:
	var start := Vector2i((Maps.MAPS[id].spawn * Maps.MAPS[id].size / 64.0).floor())
	var seen := {start: true}
	var frontier: Array[Vector2i] = [start]
	var index := 0
	while index < frontier.size():
		var cell := frontier[index]
		index += 1
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + offset
			if not seen.has(next) and Maps.walkable(id, (Vector2(next) + Vector2(0.5, 0.5)) * 64, 28):
				seen[next] = true
				frontier.append(next)
	return seen

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	game.model.position = game.player_foot
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await frames()
	await RenderingServer.frame_post_draw
	var path := "user://boss_%s.png" % label
	check(root.get_texture().get_image().save_png(path) == OK, "真实渲染截图 " + label)
	print("BOSS_CAPTURE: " + ProjectSettings.globalize_path(path))

func verify_ranges(boss: Dictionary) -> void:
	var guard := {"id":boss.id, "art":boss.id, "position":boss.position}
	var config: Dictionary = Catalog.DEFINITIONS[boss.id]
	for i in 5:
		var move := Skills.regular(boss, i)
		var small := Skills.regular(guard, i)
		check(move.radius == roundf(small.radius * 1.3) and move.reach == roundf(small.reach * 1.3)
			and move.windup == small.windup and move.damage == small.damage, "战场扩大招式，守箱保留原范围 " + move.name)
		if i == 0:
			check(move.radius == config.radius and move.reach == config.reach, "首招范围与图鉴一致 " + boss.id)
		boss.skill_index = i
		guard.skill_index = i
		for actor: Dictionary in [boss, guard]:
			Skills.lock(actor, actor.position + Vector2(120, 0))
			var skill := Skills.current(actor)
			var end: Vector2 = actor.target
			match skill.shape:
				"ring":
					check(skill.inner == small.inner and not Skills.hits(actor, end + Vector2.RIGHT * (skill.inner - 1)), "保留内圈安全区 " + skill.name)
				"cross": end += Vector2.RIGHT * (180 if actor.has("art") else 234)
				"line": end += Vector2.RIGHT * skill.reach
				"multi":
					check(absf(actor.zones[1].y - end.y) == (130 if actor.has("art") else 169), "三点覆盖宽度 " + skill.name)
					end = actor.zones[1]
			var edge := end + Vector2.RIGHT * float(skill.radius)
			check(Skills.hits(actor, edge) and not Skills.hits(actor, edge + Vector2.RIGHT), "命中外缘与外侧一格 " + skill.name)
	boss.skill_index = 0

func verify_chains(boss: Dictionary, lane: Vector2) -> void:
	var id: String = boss.id
	check(Skills.choose(boss, 510) == -1, "无招可达时追击 " + id)
	for distance in [150, 175]:
		var weights := Skills.weights(boss, distance)
		for i in 5:
			var move := Skills.regular(boss, i)
			var close: bool = move.shape in ["circle", "sector", "ring"]
			var expected := 4 if close == (distance < 175) else 1
			if move.reach < distance or i == boss.last_skill: expected = 0
			check(weights[i] == expected, "距离权重与上一招排除 %s %d" % [move.name, distance])
	game.hurt_timer = 20.0
	check(Skills.CHAINS[id].size() == 2, "每位首领两组连携 " + id)
	for first: int in Skills.CHAINS[id]:
		var second: int = Skills.CHAINS[id][first]
		boss.position = boss.home
		game.player_foot = boss.home + lane * 125
		boss.ultimate_in = 5
		bosses.begin_move(boss, first)
		bosses.tick(boss.windup)
		var delay: float = Skills.regular(boss, first).cooldown * 0.85 * 0.55
		check(boss.get("follow_up") == second and is_equal_approx(boss.cooldown, delay), "半血二连间隔 " + id)
		boss.position = boss.home
		bosses.tick(delay - 0.02)
		check(boss.windup == 0 and bosses._caption(boss).contains("连携将至"), "二段前提示 " + id)
		bosses.tick(0.03)
		var move := Skills.regular(boss, second)
		check(boss.skill_index == second and boss.windup == move.windup, "二段完整预警 " + move.name)
		bosses.tick(boss.windup)
		check(not boss.has("follow_up") and boss.ultimate_in == 3 and is_equal_approx(boss.cooldown, move.cooldown * 0.85), "二连不递归且计两招 " + id)
	boss.follow_up = 0
	bosses.damage_poise(boss, boss.max_poise)
	check(not boss.has("follow_up") and boss.stagger_left > 0, "破防中断连携 " + id)
	boss.follow_up = 0
	bosses.enter_region()
	check(not boss.has("follow_up"), "切图中断连携 " + id)

func verify_enrage() -> void:
	await open_fudi(true)
	for id: String in Catalog.DEFINITIONS:
		var config: Dictionary = Catalog.DEFINITIONS[id]
		var boss: Dictionary = bosses.bosses[id]
		game.enter_region(config.region)
		game.boss_room.enter(id)
		check(boss.hp == boss.max_hp and boss.max_hp == ceili(config.hp * 1.25), "试炼首领初始生命和上限提升25% " + id)
		var lane := Vector2.RIGHT
		game.player_foot = boss.home + lane * 180
		boss.cooldown = 3.0
		game._apply_enemy_damage(boss, ceili(boss.max_hp * 0.5) - 1)
		check(not boss.enraged and game.rewards.pending.is_empty(), "半血以上未转阶段 " + id)
		game._apply_enemy_damage(boss, 1)
		check(boss.enraged and boss.cooldown == 0.8 and boss.phase_left > 0 and game.enemy_feedback.kick_left > 0, "越过半血触发震屏、徽纹脉冲和短冷却 " + id)
		game._apply_enemy_damage(boss, 1)
		check(game.rewards.pending.size() == 1 and game.rewards.pending[0].title == Catalog.PHASE_TITLES[id], "专属转阶段横幅仅播一次 " + id)
		game.journal.show()
		bosses.tick(1)
		game.journal.hide()
		check(boss.phase_left == bosses.PHASE_DURATION and boss.cooldown == 0.8, "暂停冻结脉冲和冷却 " + id)
		bosses.tick(0.1)
		check(absf(boss.position.distance_to(boss.home) - config.speed * 1.12 * 0.1) < 0.01, "半血后追踪速度提高12% " + id)
		if id == "H02":
			bosses.tick(0.2)
			game._update_camera()
			game.rewards.tick(game.model, game.world_to_screen(game.player_foot), 0.3)
			await capture("enraged")
		boss.cooldown = 0.0
		game.player_foot = boss.position + lane * 65
		var skill: Dictionary = bosses.Skills.current(boss)
		bosses.tick(0.01)
		check(boss.windup == skill.windup, "转阶段保留完整预警 " + id)
		bosses.tick(skill.windup + 0.01)
		check(is_equal_approx(boss.cooldown, skill.cooldown * 0.85), "转阶段技能冷却缩短15% " + id)
		verify_chains(boss, lane)
		game.health = 0
		game._end_round(false)
		game.recover_from_defeat()
		check(not boss.enraged and boss.hp == boss.max_hp and boss.position == boss.home, "重整后首领恢复一阶段 " + id)
		game.boss_room.enter(id)
		game._apply_enemy_damage(boss, boss.hp)
		check(not boss.enraged and game.rewards.pending.is_empty(), "直接击杀不触发转阶段 " + id)
		game._remove_dead()
		game._remove_dead()
		game.boss_room.leave()
		var drops: Array = game.states[config.region].pickups.filter(func(p): return p.get("boss_drop", false) and p.item == "crystal")
		check(drops.size() == 1, "试炼击败首领额外掉落1灵晶且不重复 " + id)

func run_checks() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Boss-"):
		printerr("Boss checks require an isolated Cun-Boss-* save directory.")
		quit(2)
		return
	await frames()
	var data = root.get_node("DataManager")
	data.write_save()
	var saved := FileAccess.get_file_as_string(data.SAVE_PATH)
	await open_fudi()
	check(bosses.remaining() == 8, "生成八位驻地首领，排除旧版H01")
	var occupied := {}
	var inner_count := 0
	var outer_count := 0
	for config: Dictionary in Catalog.DEFINITIONS.values():
		occupied[config.region] = true
		inner_count += 1 if config.region in Maps.INNER_RING else 0
		outer_count += 1 if config.region in Maps.OUTER_RING else 0
	check(occupied.size() == 8 and inner_count == 3 and outer_count == 5, "八首领分驻八地，内三外五")
	check(bosses.targets(game.region).is_empty(), "户外入口不直接刷出驻地首领")
	for id: String in Catalog.DEFINITIONS:
		var config: Dictionary = Catalog.DEFINITIONS[id]
		var boss: Dictionary = bosses.bosses[id]
		game.enter_region(config.region)
		var reachable := reachable_cells(config.region)
		check(Maps.walkable(config.region, boss.home, 65) and reachable.has(Vector2i((boss.home / 64).floor())), "首领出生可达且不在障碍内 " + id)
		check(boss.home.distance_to(Maps.MAPS[config.region].spawn * Maps.MAPS[config.region].size) > 650, "远离玩家出生点 " + id)
		var art: Texture2D = Catalog.ART[id]
		check(art.get_image().get_pixel(0, 0).a == 0 and art.get_height() > 150, "透明原图与尺寸 " + id)
		check(game.boss_room.entrance().id == id and not game.combat_targets().has(boss), "户外入口对应首领，野外招式不能打到首领 " + id)
		game.boss_room.enter(id)
		check(bosses.targets(config.region) == [boss] and boss.position == game.boss_room.HOME, "进入对应战场仅一位首领 " + id)
		verify_ranges(boss)
		var lane := Vector2.RIGHT
		game.player_foot = boss.home - lane * 180
		await capture(id)
		game.player_foot = boss.home + lane * 65
		game.health = 100
		game.hurt_timer = 0
		boss.cooldown = 0.0
		bosses.tick(0.01)
		check(boss.skill_index == 0 and boss.windup == config.windup and game.health == 100, "攻击先预警，无立即伤害 " + id)
		if id == "H06":
			await capture("telegraph")
		var windup: float = boss.windup
		game.journal.show()
		bosses.tick(3)
		check(boss.windup == windup and game.health == 100, "行囊暂停首领预警 " + id)
		game.journal.hide()
		game.player_foot = game.move_world(game.player_foot, lane * 250)
		check(game.boss_room.BOUNDS.has_point(game.player_foot) and game.player_foot.distance_to(boss.home + lane * 315) < 1, "战场内实际移出扩大后的预警圈 " + id)
		bosses.tick(float(config.windup) + 0.01)
		check(game.health == 100, "离开锁定预警圈成功闪避 " + id)
		game.player_foot = boss.home + lane * 65
		bosses.begin_move(boss, 0)
		bosses.tick(float(config.windup) + 0.01)
		check(game.health == 100 - int(config.damage), "预警结束圈内按本首领伤害命中 " + id)
		bosses.begin_move(boss, 0)
		game.hurt_timer = 1
		bosses.tick(float(config.windup) + 0.01)
		check(game.health == 100 - int(config.damage), "共享无敌时间防重叠伤害 " + id)
		boss.hp -= 17
		var hurt_hp: int = boss.hp
		game.get_node("Weather").tick(76)
		check(boss.hp == hurt_hp and boss.max_hp == config.hp, "天气不能覆盖首领美术和受伤血量 " + id)
		bosses.begin_move(boss, 0)
		game.boss_room.leave()
		var other := "post" if config.region != "post" else "grove"
		game.enter_region(other)
		game.enter_region(config.region)
		check(boss.hp == hurt_hp and boss.windup == 0 and boss.cooldown >= 1.8, "跨图保留伤势、取消旧预警并留缓冲 " + id)
	# Real action input reaches the same boss dictionary as the draw and attack systems.
	game.enter_region("grove")
	game.states.grove.enemies.clear()
	game.boss_room.enter("H02")
	var target: Dictionary = bosses.bosses.H02
	target.position = target.home
	game.player_foot = target.position + Vector2(-75, 0)
	game.facing = Vector2.RIGHT
	var before: int = target.hp
	key(KEY_J)
	check(target.hp == before - 26, "真实J键斩击首领")
	key(KEY_L)
	check(target.hp == before - 68, "真实L键震荡首领")
	check(target.hp_trail == before and target.flash > 0, "连续命中保留旧血量拖尾，实际扣血立即生效")
	bosses.refresh()
	check(target.bar_hit.total == 68 and bosses.impacts.size() == 1 and is_same(bosses.focus, target), "两击合并一处断点，底部血条跟随受击者")
	await capture("health_bar_hit")
	game.journal.show()
	bosses.tick(0.3)
	check(target.hp_trail == before and target.bar_hit.age == 0, "暂停时血条拖尾保持原位")
	game.journal.hide()
	key(KEY_K)
	game._tick_projectiles(0.2)
	check(target.hp == before - 88 and game.projectiles.is_empty(), "真实K键灵弹沿轨迹命中首领")
	var foot: Vector2 = target.position
	game.player_foot = foot + Vector2(-680, 0)
	target.cooldown = 2.0
	bosses.tick(0.1)
	check(target.position.distance_to(game.player_foot) < foot.distance_to(game.player_foot), "首领在旧感知范围之外也会追踪玩家")
	game.player_foot = target.home + Vector2(-950, 0)
	var home_distance: float = target.position.distance_to(target.home)
	bosses.tick(0.1)
	check(target.position.distance_to(target.home) > home_distance and target.hp == before - 88, "战场内远离首领仍被追击且首领不回血")
	game.player_foot = target.position + Vector2(-300, 0)
	game.health = 100
	game.hurt_timer = 1
	var before_frame: Vector2 = target.position
	game.set_process(true)
	await create_timer(0.3).timeout
	game.set_process(false)
	check(target.position != before_frame and game.health == 100, "真实逐帧运行推进首领追踪")
	check(not target.has("hp_trail"), "扣血拖尾收拢后只显示实际血量")
	game.tools.atlas.open("grove")
	var paused_position: Vector2 = target.position
	bosses.tick(5)
	check(target.position == paused_position, "地图暂停首领推进")
	await capture("atlas")
	game.tools.atlas.close()
	game.open_journal()
	game.book.select_page(3)
	check(game.journal_text.get_parsed_text().contains("荆冠鹿骑") and game.journal_text.get_parsed_text().contains("灰翼审判者"), "行囊展示全部首领与坐标掉落")
	game.journal.hide()
	for region: String in Maps.IDS:
		game.states[region].enemies.clear()
	game._remove_dead()
	check(not game.finished, "只清普通守卫不能提前获胜")
	var pickup_count: int = game.boss_room.pickups.size()
	target.hp = 1
	game._damage(target, 26)
	game._remove_dead()
	check(target.bar_hit.total == 1 and target.hp == 0 and bosses.meter.visible, "斩杀只显示实际损失，短暂保留归零血条")
	bosses.tick(0.26)
	check(target.hp_trail > 0.0 and target.hp_trail < 1.0, "归零后亮段收拢")
	bosses.tick(0.35)
	bosses.refresh()
	check(not target.has("bar_hit") and not target.has("hp_trail") and bosses.impacts.is_empty() and not bosses.meter.visible, "死亡尾帧释放首领引用和拖尾")
	check(bosses.targets("grove").is_empty() and game.boss_room.pickups.size() == pickup_count + 4, "首领死亡掉落三份材料和一件装备")
	bosses.reset_region_alive("grove")
	game._remove_dead()
	check(target.hp == 0 and target.paid and game.boss_room.pickups.size() == pickup_count + 4, "重整不会复活已击败首领或重复发奖")
	game.player_foot = target.position
	var resin: int = game.inventory.resin
	game._collect_nearby()
	check(game.inventory.resin >= resin + 3, "首领奖励实际进入行囊")
	game.boss_room.leave()
	game.enter_region("post")
	game.enter_region("grove")
	game.get_node("Weather").tick(76)
	check(bosses.targets("grove").is_empty(), "旅行与天气不会复活已击败首领")
	for boss: Dictionary in bosses.bosses.values():
		boss.hp = 0
	game._remove_dead()
	check(game.finished and game.round_cleared and bosses.remaining() == 0, "全部守卫与八首领击败后胜利")
	await capture("victory")
	game.resume_exploration()
	check(not game.finished and bosses.remaining() == 0, "胜后继续自由探索，首领保持死亡")
	await open_fudi()
	check(bosses.remaining() == 8 and bosses.bosses.H02.hp == 1900, "重开重置八首领与血量")
	game.enter_region("grove")
	game.boss_room.enter("H02")
	target = bosses.bosses.H02
	game.player_foot = target.home + Vector2(65, 0)
	target.hp -= 33
	target.position += Vector2(8, 0)
	var distant: Dictionary = bosses.bosses.H01
	distant.hp -= 7
	game.health = 1
	game.mana = 1
	game.inventory.field_bandage = 1
	game.inventory.dewleaf_potion = 1
	game._refresh_ui()
	game.hurt_timer = 0
	target.cooldown = 0.0
	bosses.tick(0.01)
	bosses.tick(2)
	check(game.health == 0 and game.finished and not game.continue_button.visible and game.recover_button.visible, "首领致死进入重伤结算")
	check(game.health_label.text == "生命 0 / 100" and game.health_bar.value == 0, "致命一击当帧更新生命文字和血条")
	check(game.potion_buttons.health.disabled and game.potion_buttons.mana.disabled, "首领致命一击当帧禁用快捷回血和回蓝")
	check(target.hp == target.max_hp - 33, "重整前首领仍保留伤势")
	game.recover_from_defeat()
	check(target.hp == target.max_hp and target.position == target.home and target.skill_index == 0 and bosses.casts.is_empty(), "重整恢复本区首领血量、位置和招式，清除攻击")
	check(distant.hp == distant.max_hp - 7 and game.inventory.crystal == 0, "重整不影响外区首领，灵晶不足不倒扣")
	await verify_enrage()
	check(FileAccess.get_file_as_string(data.SAVE_PATH) == saved, "灵伴实际隔离存档逐字不变")
	print("BOSS_RESULT: %d checks, %d failures" % [checks, failures])
	await finish_checks()

func finish_checks() -> void:
	current_scene.free()
	current_scene = null
	var until := Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(0 if failures == 0 else 1)
