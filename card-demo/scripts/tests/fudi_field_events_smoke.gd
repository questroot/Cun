extends "res://scripts/tests/fudi_progress_smoke.gd"

const Field = preload("res://scripts/scenes/fudi_field_events.gd")

func stand(point: Vector2) -> void:
	game.player_foot = point
	game.model.position = point
	game._update_camera()
	game.world_canvas.queue_redraw()

func activate(point: Vector2) -> void:
	stand(point)
	var action: Dictionary = game.interaction_target()
	check(Maps.walkable(game.region, point) and action.get("kind") == "event" and action.distance == 0, "可通行且就近交互 · %s %s" % [game.region, point])
	await tap(KEY_E)

func advance(seconds: int) -> void:
	for i in range(seconds * 10):
		game.hurt_timer = maxf(0, game.hurt_timer - 0.1)
		game.combat.tick_slow(0.1)
		game.field_events.tick(0.1)
	game.world_canvas.queue_redraw()

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var field = game.field_events
	for id: String in Field.FIXTURES:
		var grid: AStarGrid2D = game.npcs._grid(id)
		var start: Vector2i = game.npcs._cell(id, Maps.MAPS[id].spawn * Maps.MAPS[id].size)
		for point: Vector2 in Field.FIXTURES[id]:
			var goal: Vector2i = game.npcs._cell(id, point)
			check(grid.get_point_position(goal).distance_to(point) < 92 and not grid.get_id_path(start, goal).is_empty(), "%s 入口到场地有连续通路 %s" % [id, point])
	var invalid := Field.INITIAL.duplicate()
	invalid.soaked = 1
	check(field.valid_state(field.state) and not field.valid_state(invalid), "存档校验拒绝柴堆同时燃烧与浸湿")
	invalid = Field.INITIAL.duplicate()
	invalid.runes = 1.5
	check(not field.valid_state(invalid), "存档校验拒绝小数解谜进度")

	game.enter_region("ruins")
	await activate(Field.PILLARS[0])
	await activate(Field.PILLARS[2])
	check(field.state.runes == 0, "符柱次序错误可重解")
	await activate(Field.PILLARS[0])
	check(game.persistence.save_now(), "谜题中途存档")
	await open_game()
	field = game.field_events
	check(game.region == "ruins" and field.state.runes == 1, "读档后保留已点亮符柱")
	await activate(Field.PILLARS[1])
	stand(Field.PILLARS[1] + Vector2(0, 190))
	await capture("field_ruins")
	await activate(Field.PILLARS[2])
	check(field.markers("ruins") == [Field.RELIC], "三柱共鸣后目标变更为遗迹")
	await activate(Field.RELIC)
	await tap(KEY_E)
	check(field.state.runes == 4 and game.inventory.memory_sand == 2 and field.markers("ruins").is_empty(), "寻迹宝物只发放一次")

	game.enter_region("refuge")
	stand(Field.CAMP)
	check(field.target().is_empty(), "救人前不能开始防守")
	await activate(Field.SURVIVOR)
	await activate(Field.CAMP)
	check(field.targets().size() == 3 and game.combat_targets().has(field.targets()[0]), "三路追兵参与技能攻击判定")
	var start_point: Vector2 = field.targets()[0].position
	game.journal.show()
	game._process(0.1)
	check(field.targets()[0].position == start_point, "打开手记时防守暂停")
	game.journal.hide()
	game._process(0.1)
	check(field.targets()[0].position != start_point, "主场景逐帧推进进攻")
	var before_slow: Vector2 = field.targets()[0].position
	game.combat.trigger_slow(0.12, 0.25)
	game._process(0.1)
	check(absf(before_slow.distance_to(field.targets()[0].position) - 1.2) < 0.01, "破韧时守旗追兵按四分之一速度前进")
	game.enter_region("grove")
	check(field.targets().is_empty() and field.state.rescue == 1, "离场保留伤员且清除追兵")
	game.enter_region("refuge")
	await activate(Field.CAMP)
	advance(11)
	check(field.targets().is_empty() and field.camp_hp == 0 and field.state.rescue == 1, "放任追兵会失守，可重新迎敌")
	await activate(Field.CAMP)
	stand(Field.CAMP + Vector2(0, 105))
	advance(3)
	await capture("field_defense")
	stand(Field.CAMP)
	advance(2)
	check(game.attack("l") and field.targets()[0].hp < 60, "真实技能命中已逼近的追兵")
	for enemy: Dictionary in field.targets(): game._damage(enemy, 100)
	game._remove_dead()
	game._remove_dead()
	check(field.state.rescue == 2 and game.inventory.field_bandage == 2 and field.targets().is_empty(), "守旗成功只结算一次")

	game.enter_region("kilnwood")
	await activate(Field.PILES[0])
	check(field.state.fires == 9, "无水无法灭火")
	game.hurt_timer = 0
	advance(1)
	check(game.health < 100 and game.player_ailments.has("status-burn"), "贴近柴堆受到灼伤")
	await activate(Field.WELL)
	await activate(Field.PILES[1])
	stand(Field.PILES[1] + Vector2(0, 190))
	advance(5)
	check(field.state.fires == 25 and field.state.soaked == 2, "火势只蔓延至未被提前浸湿的邻堆")
	await activate(Field.PILES[0])
	await activate(Field.WELL)
	stand(Field.PILES[4] + Vector2(0, 190))
	advance(5)
	await capture("field_fire")
	for i in range(3, 6): await activate(Field.PILES[i])
	await tap(KEY_E)
	check(field.state.fires == 0 and game.inventory.wood == 4 and game.inventory.resin == 2, "扑灭两处火场后获得实际木料与松脂")

	game.enter_region("snowridge")
	var hp: int = game.health
	stand(Field.BRAZIERS[0] + Vector2(0, 140))
	advance(1)
	await capture("field_snow")
	stand(Field.BRAZIERS[0] + Vector2(330, 0))
	advance(3)
	check(game.health == hp, "在暴雪预警期间离圈可避险")
	stand(Field.BRAZIERS[0])
	advance(8)
	check(game.health < hp and game.player_ailments.has("status-freeze"), "留在风圈内受到冰冻伤害")
	for point: Vector2 in Field.BRAZIERS: await activate(point)
	var boss: Dictionary = game.get_node("Bosses").bosses.H04
	stand(boss.home)
	await tap(KEY_E)
	check(game.boss_room.id == "H04" and field.warmth > 0, "带暖意进入灰翼战场")
	stand(boss.home)
	hp = game.health
	boss.windup = 1.0
	advance(8)
	check(game.health == hp and boss.hp == boss.max_hp - 32 and boss.windup == 0, "暖意防冻并借风雪打断灰翼审判者")
	check(game.inventory.warmflower == 3 and field.state.braziers == 7, "三炉齐明结算")
	stand(game.boss_room.EXIT)
	await tap(KEY_E)
	var expected: Dictionary = field.state.duplicate()
	check(game.persistence.save_now(), "四域事件进度写入")
	await open_game()
	check(game.field_events.state == expected and game.field_events.warmth == 0, "重载保留四域进度，临时暖意重置")
	for id: String in ["ruins", "refuge", "kilnwood", "snowridge"]:
		check(game.states[id].visited == [false, false, false], id + " 不强制推进原主线调查")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
