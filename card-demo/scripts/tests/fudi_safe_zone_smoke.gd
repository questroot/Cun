extends "res://scripts/tests/fudi_progress_smoke.gd"

var chests

func check_regions() -> void:
	var count := 0
	for id: String in Maps.IDS:
		game.enter_region(id)
		var enemies: Array = game.states[id].enemies
		var boxes: Array = chests.regions[id]
		count += enemies.size()
		if id in Maps.TOWNS:
			check(game.in_safe_zone() and enemies.is_empty() and game.combat_targets().is_empty(), id + " 城镇无自然敌人")
			check(boxes.size() == 2 and boxes.all(func(box): return not box.mutated), id + " 仅两只普通箱")
			game.hurt_timer = 0
			game.world_events.tick(180)
			check(game.take_enemy_hit(30) == 0 and game.health == 100 and game.world_events.elite.is_empty(), id + " 免伤且不刷新悬赏")
			check(not game.get_node("Traps").valid_point(id, Vector2(1800, 1300), 60), id + " 禁用陷阱")
			continue
		check(enemies.size() == game.Catalog.REGIONS[id].enemies and enemies.all(func(enemy): return not Maps.safe(id, enemy.home, 22)), id + " 全部守卫在野外")
		check(not game.world_events._lantern_points(id).is_empty(), id + " 野外有灯灵落点")
		if id in Maps.MIXED:
			check(game.in_safe_zone() and game.combat_targets().is_empty(), id + " 西侧休息点安全")
			if boxes.size() == 2: chests._add_chest(id, true)
			check(not Maps.safe(id, boxes[-1].position, 220), id + " 异变箱留出战斗空间")
		else:
			check(not game.in_safe_zone(), id + " 纯野外")
		game.player_foot = enemies[0].home
		check(not game.combat_targets().is_empty(), id + " 野外可以交战")
	check(count == 38, "六处野外共 38 名自然守卫")

func check_border() -> void:
	game.enter_region("quarry")
	game.player_foot = Vector2(1210, 1300)
	game.hurt_timer = 0
	check(game.take_enemy_hit(10) > 0, "边界外可以受击")
	var foot := Vector2(1240, 1300)
	check(game.move_enemy(foot, Vector2(-60, 0)) == foot, "敌人不能冲进城镇")
	game.show_player_ailment("status-burn", 3)
	game.projectiles.append({"life": 2.0})
	var guard: Dictionary = game.states.quarry.enemies[0]
	guard.guard_phase = "windup"
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	game._process(0.1)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	check(game.in_safe_zone() and game.combat_targets().is_empty() and guard.guard_phase == "idle", "入城脱战并取消蓄力")
	check(game.player_ailments.is_empty() and game.projectiles.is_empty(), "入城清除异常与飞弹")
	game.player_foot = Vector2(1210, 1300)
	game.show_player_ailment("status-burn", 3)
	game.projectiles.append({"life": 2.0})
	guard.guard_phase = "windup"
	game._request_attack("j", Vector2.LEFT)
	check(game.in_safe_zone() and guard.guard_phase == "idle", "首刀突进入城当场取消守卫蓄力")
	check(game.player_ailments.is_empty() and game.projectiles.is_empty(), "突进入城无需等移动帧即清除异常与飞弹")
	game.enter_region("post")
	game.states.post.visited[0] = true
	game.player_foot = Maps.site_position("post", 2)
	var before: int = game.health
	game.mailbox.tick(game, 3)
	check(game.health == before and game.mailbox.wave_time > 0, "城镇邮箱保留火焰动画且不灼伤")
	game.enter_region("grove")
	game.player_foot = game.get_node("Bosses").bosses.H02.home
	game.interact()
	game.hurt_timer = 0
	check(game.boss_room.active and game.take_enemy_hit(10) > 0, "城镇入口挑战鹿骑后可受伤")
	game.boss_room.leave()

func check_legacy() -> void:
	game.enter_region("quarry")
	var box: Dictionary = chests.regions.quarry[-1]
	game.player_foot = box.position
	chests.interact(box)
	box.mobs[0].hp -= 5
	var west := Vector2(650, 1300)
	game.world_events._new_elite("grove", west, "swift")
	var data: Dictionary = game.persistence.capture()
	var regions: Dictionary = data.regions
	var old_box: Dictionary = regions.quarry.chests[-1]
	old_box.position = west
	for fighter: Dictionary in old_box.mobs + [old_box.boss]:
		fighter.home = west
		fighter.position = west
	var guard: Dictionary = regions.quarry.enemies[0]
	guard.home = west
	guard.position = west
	regions.grove.enemies.append(guard.duplicate())
	regions.grove.chests.append(old_box.duplicate(true))
	var paid: Dictionary = old_box.duplicate(true)
	paid.state = "opened"
	paid.rewarded = true
	regions.post.chests.append(paid)
	check(game.persistence.valid(data), "接受旧档的城内守卫、悬赏及异变宝箱")
	game.persistence.apply(data)
	check(game.states.grove.enemies.is_empty() and not Maps.safe("quarry", game.states.quarry.enemies[0].position), "移除纯镇旧守卫，混合区旧守卫迁往野外")
	var elite: Dictionary = game.world_events.elite
	check(elite.region == "quarry" and not Maps.safe(elite.region, elite.position) and elite.affix == "swift", "旧城镇悬赏改在已开放的野外")
	var sealed: Dictionary = chests.regions.grove[-1]
	check(not sealed.mutated and sealed.state == "sealed" and sealed.boss.is_empty() and sealed.mobs.is_empty(), "旧城镇战斗箱转普通箱")
	check(chests.regions.post[-1].state == "opened" and chests.regions.post[-1].rewarded, "已领奖旧箱不补货")
	var moved: Dictionary = chests.regions.quarry[-1]
	check(moved.mobs[0].hp == 31 and moved.state == "guarding" and not Maps.safe("quarry", moved.position, 220), "异变战迁出保留伤势")
	check(chests.targets("quarry").all(func(enemy): return not Maps.safe("quarry", enemy.position, 22)), "守箱敌人全部迁出")
	check(game.persistence.valid(game.persistence.capture()), "迁移后的状态能重新保存")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	chests = game.get_node("Chests")
	check_regions()
	check_border()
	check_legacy()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
