extends "res://scripts/tests/fudi_progress_smoke.gd"

const Skills := preload("res://scripts/scenes/boss_skills.gd")
var bosses

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	await check_dragon()
	for id: String in Skills.MOVES:
		await check_ultimate(id)
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

func stand(point: Vector2) -> void:
	game.player_foot = point
	game.model.position = point
	game._update_camera()

func check_dragon() -> void:
	await tap(KEY_P)
	var arts = game.martial_arts
	check(arts.is_visible_in_tree() and not arts.buttons.p.disabled, "未学习时 P 打开武学，开局即可选万影化龙")
	await click(arts.buttons.p)
	await tap(KEY_V)
	check(game.cooldowns.has("p") and game.skills.text.contains("万影化龙"), "点选后新增 P")
	for region: String in Maps.IDS.slice(0, 3):
		game.states[region].visited.fill(true)
	await tap(KEY_V)
	for key: String in ["u", "i", "o"]: await click(arts.buttons[key])
	await tap(KEY_V)
	check(game.cooldowns.size() == 7 and arts.points(9, 7) == 0 and arts.points(8, 7) < 0, "九处地标可集齐四招，八处不能")
	check(game.skills.get_global_rect().end.x < game.hint.position.x, "七招共存不遮挡交互栏")
	game.mana = 31
	check(not game.attack("p") and game.mana == 31 and game.cooldowns.p == 0, "法力不足不发动")
	game.mana = 100
	await tap(KEY_P)
	check(game.model.action == "p" and game.mana == 68 and game.cooldowns.p == 8, "P 独立动作与消耗")
	game._process(0.25)
	check(game.persistence.save_now(), "施法途中存档")
	await open_game()
	check(game.cooldowns.size() == 7 and game.cooldowns.p > 7 and game.effects.is_empty(), "读档保留七招及冷却，不重放伤害")
	bosses = game.get_node("Bosses")
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies.clear()
	var boss: Dictionary = bosses.bosses.H08
	stand(boss.home - Vector2(300, 0))
	game.facing = Vector2.RIGHT
	game.cooldowns.p = 0.0
	game.mana = 100
	game.rewards.clear(game.model)
	await tap(KEY_P)
	game.menu.show()
	game._process(2)
	game.menu.hide()
	check(game.model.elapsed == 0 and not game.attack("j"), "菜单冻结聚影，普通攻击无法覆盖")
	var before: int = boss.hp
	var previous := 0.0
	for t: float in [0.16, 0.32, 0.50, 0.67, 0.82, 0.87, 0.95, 1.01, 1.065, 1.115, 1.15]:
		game._process(t - previous)
		previous = t
		if t == 0.82: check(not game.effects.back().has("origin"), "出指前群影仍环绕主角")
		if t == 0.87: check(game.effects.back().position == boss.home, "出指锁定面前清晰可见的狩主")
		await capture("dragon_%04d" % roundi(t * 1000))
	check(boss.hp == before, "龙口尚未合拢时无伤害")
	game._process(0.02)
	check(boss.hp == before - 108 and game.enemy_feedback.hitstop > 0.0, "咬合帧仅扣一次 108 并停顿")
	await capture("dragon_1170")
	game._process(0.26)
	await capture("dragon_1430")
	game._process(0.8)
	check(game.effects.is_empty() and boss.hp == before - 108 and not game.attack("p"), "收势清理且不会连扣，冷却中无法再放")
	game.cooldowns.p = 0
	game.attack("p")
	game._process(0.9)
	boss.position += Vector2(0, 155)
	game._process(0.30)
	check(boss.hp == before - 108 and game.effects.back().position == boss.home, "目标躲开后龙影不会改道追踪")
	boss.position = boss.home
	game.cooldowns.p = 0
	game.mana = 100
	check(game.attack("p"), "重新起手")
	game._process(0.9)
	game.enter_region("grove")
	game._process(0.6)
	check(game.effects.is_empty() and boss.hp == before - 108, "换图取消飞行中的龙影")

func check_ultimate(id: String) -> void:
	var boss: Dictionary = bosses.bosses[id]
	var region: String = bosses.Catalog.DEFINITIONS[id].region
	game.enter_region(region)
	game.states[region].enemies.clear()
	game.health = 100
	game._refresh_ui()
	game.hurt_timer = 4.0
	stand(boss.home - Vector2(52, 0))
	game._apply_enemy_damage(boss, boss.hp - boss.max_hp / 2)
	game.enemy_feedback.clear()
	bosses.tick(0.81)
	check(boss.enraged and not boss.has("ultimate") and boss.windup > 0, id + " 半血保留常规起手")
	bosses.tick(boss.windup)
	var next: int = boss.skill_index
	var offset := Vector2.LEFT * 270
	for i in 16:
		if bosses.visible_path(boss.home, boss.home + offset): break
		offset = offset.rotated(TAU / 16)
	stand(boss.home + offset)
	bosses.tick(boss.cooldown + 0.01)
	bosses.refresh()
	var skill := Skills.current(boss)
	check(skill.name == Skills.Ultimate.NAMES[id] and boss.windup == 2.0 and bosses.banner.text.contains(skill.name), id + " 绝技完整预警和招名")
	var target: Vector2 = game.player_foot
	check(boss.target == target and Skills.hits(boss, target + Vector2.RIGHT * 164) and not Skills.hits(boss, target + Vector2.RIGHT * 165), id + " 锁定圈与判定边界")
	game.journal.show()
	bosses.tick(0.6)
	game.journal.hide()
	check(boss.windup == 2.0, id + " 行囊暂停绝技")
	game.hurt_timer = 0
	bosses.tick(0.64)
	if id == "H08": await capture("ult_gather")
	bosses.tick(1.22)
	bosses.refresh()
	await capture("ult_" + id)
	check(game.health == 100 and boss.target == target, id + " 巨像落地前无伤害")
	bosses.tick(0.15)
	check(game.health == 70 and boss.skill_index == next and not boss.has("hunt_left") and boss.ultimate_in == 5, id + " 绝技只结算一次，不跳招或挂猎印")
	if id in ["H01", "H07", "H08"]: await capture("ult_hit_" + id)
	bosses.tick(0.75)
	check(bosses.casts.is_empty() and game.health == 70, id + " 余波无重复伤害")
	game.hurt_timer = 4.0
	for i in 5:
		stand(boss.position + Vector2.LEFT * 35)
		bosses.tick(boss.cooldown + 0.01)
		check(not boss.has("ultimate") and boss.windup > 0, "%s 常规第 %d 招" % [id, i + 1])
		bosses.tick(boss.windup)
	stand(target)
	bosses.tick(boss.cooldown + 0.01)
	check(boss.has("ultimate") and boss.skill_index == next, id + " 完整五招后再次施展绝技")
	game.hurt_timer = 0
	stand(target + Vector2.DOWN * 180)
	bosses.tick(2.0)
	check(boss.target == target and game.health == 70, id + " 移出锁定点避开绝技")
	boss.ultimate_in = 0
	boss.cooldown = 0.0
	stand(target)
	bosses.tick(0.01)
	check(boss.has("ultimate"), id + " 绝技预警中准备切图")
	game.enter_region(region)
	check(not boss.has("ultimate") and boss.ultimate_in == 1 and bosses.casts.is_empty(), id + " 切图清理")
