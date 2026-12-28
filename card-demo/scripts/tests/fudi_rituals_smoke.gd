extends "res://scripts/tests/fudi_progress_smoke.gd"

const Skills := preload("res://scripts/scenes/boss_skills.gd")
const SHAPES := ["ring", "cross", "multi"]
var bosses

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	bosses = game.get_node("Bosses")
	for id: String in Skills.MOVES:
		game.enter_region(bosses.Catalog.DEFINITIONS[id].region)
		game.boss_room.enter(id)
		var boss: Dictionary = bosses.bosses[id]
		for shape: String in SHAPES:
			begin_ritual(boss, shape)
			await check_cast(boss, shape)
		begin_ritual(boss, "ring")
		check(bosses.damage_poise(boss, boss.poise), id + " 蓄力期间可以破韧")
		bosses.tick(2.3)
		check(not boss.has("ritual") and boss.windup == 0 and bosses.casts.is_empty() and game.health == 100, id + " 打断后没有残留伤害")
		game.boss_room.leave()
		if id == "H01": check_escape(boss)
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

# Preserve the actual AI rotation. Recenter after a dash or pursuit so every cast begins at 240.
func begin_ritual(boss: Dictionary, shape: String) -> void:
	boss.position = boss.home
	game.health = 100
	game.player_foot = boss.home + (Vector2.DOWN if shape == "multi" else Vector2.RIGHT) * 240
	game._reset_arrival()
	bosses.tick(boss.cooldown + 0.01)
	check(boss.windup > 0 and Skills.current(boss) in Skills.MOVES[boss.id], boss.id + " 常规招式起手 → " + shape)
	bosses.tick(boss.windup)
	bosses.tick_effects(2.0)
	boss.position = boss.home
	game.hurt_timer = 0.0
	bosses.tick(boss.cooldown + 0.01)
	bosses.refresh()
	var skill := Skills.current(boss)
	check(boss.get("ritual") == skill and skill.shape == shape and boss.windup == skill.windup and bosses.banner.text.contains(skill.name), boss.id + " 自动轮换并提示 " + shape)

func check_geometry(boss: Dictionary, skill: Dictionary) -> void:
	var target: Vector2 = boss.target
	match skill.shape:
		"ring":
			check(target == boss.position and skill.reach == 450 and not Skills.hits(boss, target + Vector2(131, 0))
				and Skills.hits(boss, target + Vector2(132, 0)) and Skills.hits(boss, target + Vector2(450, 0))
				and not Skills.hits(boss, target + Vector2(451, 0)), boss.id + " 环形内外沿 132 / 450")
		"cross":
			check(target == game.player_foot and skill.arm == 510 and Skills.hits(boss, target + Vector2(510, 80))
				and Skills.hits(boss, target - Vector2(80, 510)) and not Skills.hits(boss, target + Vector2(295, 81))
				and not Skills.hits(boss, target - Vector2(81, 295)), boss.id + " 十字两轴长 510、半宽 80")
		"multi":
			var side := Vector2(280, 0)
			check(target == game.player_foot and boss.zones.size() == 3 and boss.zones.has(target)
				and boss.zones.has(target - side) and boss.zones.has(target + side), boss.id + " 三颗陨星间距 280")
			for zone: Vector2 in boss.zones:
				check(Skills.hits(boss, zone + Vector2(0, 148)) and not Skills.hits(boss, zone + Vector2(0, 149)), boss.id + " 独立落点半径 148")

func check_cast(boss: Dictionary, shape: String) -> void:
	var skill := Skills.current(boss)
	var label: String = boss.id + " " + skill.name
	var image := "ritual_%s_%s_" % [boss.id, shape]
	check_geometry(boss, skill)
	game.journal.show()
	bosses.tick(3.0)
	game.journal.hide()
	check(boss.windup == skill.windup and game.health == 100, label + " 暂停冻结预警")
	bosses.tick(boss.windup - 0.22)
	bosses.refresh()
	if boss.id == "H01": await capture(image + "warning")
	check(game.health == 100 and bosses.casts.is_empty(), label + " 预警结束前无伤害")
	bosses.tick(boss.windup)
	check(not boss.has("ritual") and bosses.casts.size() == 1 and bosses.casts[0].skill == skill
		and game.health == 100 - skill.damage, label + " 只结算一次并清除蓄力")
	bosses.tick(0.16)
	game._refresh_ui()
	bosses.refresh()
	if boss.id == "H01" or SHAPES.find(shape) == int(boss.id.right(1)) % 3:
		await capture(image + "impact")
	game.hurt_timer = 0
	bosses.tick(0.60)
	check(bosses.casts.is_empty() and game.health == 100 - skill.damage, label + " 余波清除且不重复扣血")

func check_escape(boss: Dictionary) -> void:
	game.boss_room.enter(boss.id)
	for shape: String in SHAPES:
		begin_ritual(boss, shape)
		var locked: Vector2 = boss.target
		match shape:
			"ring": game.player_foot = locked + Vector2(110, 0)
			"cross": game.player_foot = locked + Vector2(120, 120)
			"multi": game.player_foot = locked + Vector2(0, 160)
		bosses.tick(boss.windup)
		check(game.health == 100 and bosses.casts[0].target == locked, shape + " 可以走入安全区，落点不跟随玩家")
	begin_ritual(boss, "ring")
	game.boss_room.leave()
	bosses.tick(3.0)
	check(not boss.has("ritual") and boss.windup == 0 and bosses.casts.is_empty() and game.health == 100, "撤出战场取消预警和结算")
