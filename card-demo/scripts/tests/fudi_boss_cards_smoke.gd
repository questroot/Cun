extends "res://scripts/tests/fudi_progress_smoke.gd"

const Cards = preload("res://scripts/scenes/fudi_boss_cards.gd")
const Catalog = preload("res://scripts/scenes/boss_catalog.gd")
var cards: Cards
var bosses

func stand(foot: Vector2) -> void:
	game.player_foot = foot
	game.model.position = foot
	game.facing = Vector2.RIGHT
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()

func challenge(id: String) -> void:
	game.enter_region(Catalog.DEFINITIONS[id].region)
	game.boss_room.enter(id)
	var boss: Dictionary = bosses.bosses[id]
	stand(boss.home - Vector2(300, 0))
	if not cards.owned.is_empty():
		var previous := cards.selected
		var before: int = boss.hp
		await tap(KEY_G)
		check(cards.casting == previous and cards.target == boss.position and cards.cooldown == Cards.COOLDOWN, previous + " 锁定下一座战场的首领")
		game.menu.show()
		game._process(2)
		game.menu.hide()
		check(cards.age == -Cards.WINDUP and cards.cooldown == 18 and cards.casting == previous, "暂停冻结蓄势和冷却")
		game._process(0.79)
		check(boss.hp == before, previous + " 蓄势阶段不扣血")
		if previous == "H08": await capture("boss_card_windup")
		game._process(0.02)
		check(boss.hp == before - Cards.DAMAGE and game.health == 100, previous + " 伤害只结算给敌人")
		if previous in ["H08", "H02"]: await capture("boss_card_" + previous)
		game._process(0.6)
		await tap(KEY_G)
		check(cards.casting.is_empty() and boss.hp == before - Cards.DAMAGE, "切卡共用冷却，收势不重复伤害")
		cards.tick(Cards.COOLDOWN)
	var count := cards.owned.size()
	game._damage(boss, boss.hp)
	game._remove_dead()
	game._remove_dead()
	check(cards.visible and cards.selected == id and cards.owned.size() == count + 1, id + " 专属卡只获得一次，新卡自动选中")
	check(cards.drop == id and cards.flight_left == Cards.FLIGHT and game.play_visible().boss_card.name == Cards.Ultimate.NAMES[id], id + " 卡牌飞出并在技能栏显示")
	if id == "H02":
		game._process(0.32)
		await capture("boss_card_drop")
	game.boss_room.leave()
	check(cards.flight_left == 0.0 and cards.casting.is_empty() and cards.selected == id, "离开战场保留卡片，清理场景特效")

func check_save() -> void:
	game.enter_region("kilnwood")
	await tap(KEY_X)
	var selected := cards.selected
	await tap(KEY_G)
	cards.tick(0.15)
	var remaining := cards.cooldown
	check(remaining > 17 and game.persistence.save_now(), "卡牌蓄势中保存")
	game.persistence.apply(game.persistence.read_save())
	check(cards.selected == selected and is_equal_approx(cards.cooldown, remaining) and cards.casting.is_empty(), "读档恢复选择和共冷，不重复发动")
	var snapshot: Dictionary = game.persistence.capture()
	snapshot.erase("boss_cards")
	check(game.persistence.valid(snapshot), "旧档缺少卡片字段仍有效")
	game.persistence.apply(snapshot)
	check(cards.owned.size() == 8 and cards.cooldown == 0 and cards.flight_left == 0.0, "按旧档已击败首领恢复卡片，不重复发奖")
	for state in [{"selected": "H09", "cooldown": 0}, {"selected": "H01", "cooldown": 18.1}, {"selected": "H01", "cooldown": -1}]:
		snapshot.boss_cards = state
		check(not game.persistence.valid(snapshot), "拒绝非法卡片状态 " + str(state))

func check_radius() -> void:
	stand(Maps.MAPS.kilnwood.spawn * Maps.MAPS.kilnwood.size)
	var pivot: Vector2 = game.player_foot + Vector2(150, 0)
	var enemies: Array = game.states.kilnwood.enemies
	enemies.clear()
	for x: int in [0, 230, 231]:
		var foot := pivot + Vector2(x, 0)
		enemies.append(game.Guards.create(foot, "melee").merged({"hp": 500, "max_hp": 500}, true))
	for i in 6: await tap(KEY_X)
	await tap(KEY_G)
	var first := cards.casting
	check(first == "H07" and cards.target == pivot, "野外优先锁定前方最近目标")
	await tap(KEY_X)
	check(cards.selected == "H08" and cards.casting == first, "卡片按编号轮转，已发出绝技保留原卡")
	cards.tick(0.81)
	check(enemies[0].hp == 360 and enemies[1].hp == 360 and enemies[2].hp == 500 and game.health == 100, "半径230内群体命中，圈外和自身不受伤")
	cards.tick(18)
	enemies.clear()
	await tap(KEY_G)
	check(cards.target.x > game.player_foot.x and cards.target.y == game.player_foot.y, "无目标向前施放")
	game.enter_region("grove")
	check(cards.casting.is_empty() and cards.cooldown == Cards.COOLDOWN, "切区取消未落地绝技，共冷保留")

func check_arena() -> void:
	cards.tick(Cards.COOLDOWN)
	await tap(KEY_G)
	check(cards.cooldown == 0 and cards.casting.is_empty(), "安全区禁止施放")
	game.player_foot = game.arena.MONUMENT
	game.arena.open()
	game.arena.start("H02")
	var fight = game.arena.match_game
	fight.set_process(false)
	var previous := cards.selected
	await tap(KEY_X)
	await tap(KEY_G)
	check(fight.boss_cards == null and not cards.is_visible_in_tree() and cards.selected == previous and cards.cooldown == 0, "演武隐藏卡牌且不能借用探索卡")
	fight._damage(fight.bosses.bosses.H02, 9999)
	fight._remove_dead()
	check(cards.owned.size() == 8 and cards.selected == previous and cards.flight_left == 0, "演武不会重复发卡")
	game.arena.finish(false)
	await tap(KEY_ESCAPE)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	cards = game.boss_cards
	bosses = game.get_node("Bosses")
	game.enter_region("kilnwood")
	await tap(KEY_G)
	check(not cards.visible and cards.owned.is_empty() and cards.cooldown == 0, "零卡无入口，不可施放")
	var forged: Dictionary = game.persistence.capture()
	forged.boss_cards.selected = "H01"
	check(not game.persistence.valid(forged), "不可伪造未击败的首领卡")
	for id: String in ["H02", "H08", "H01", "H03", "H04", "H05", "H06", "H07"]:
		await challenge(id)
	check(cards.owned.size() == 8 and not cards.get_global_rect().intersects(game.skills.get_global_rect()) and cards.get_global_rect().end.x < 1125, "八张首领卡不占武学槽，不遮挡奔跑")
	await check_save()
	await check_radius()
	await check_arena()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
