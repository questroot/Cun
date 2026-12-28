extends "res://scripts/tests/fudi_progress_smoke.gd"

const Guards = preload("res://scripts/scenes/fudi_guards.gd")
const FIELD := Vector2(2300, 900)

func fixture(kind: String, distance: float) -> Dictionary:
	var enemy := Guards.create(FIELD, kind)
	game.states.quarry.enemies.assign([enemy])
	game.guards.enter_region()
	enemy.guard_left = 0
	enemy.name = Guards.NAMES[kind]
	game.health = 100
	game.hurt_timer = 0
	game.enemy_feedback.clear()
	game.player_foot = FIELD + Vector2(distance, 0)
	game.model.position = game.player_foot
	game._update_camera()
	return enemy

func check_reach() -> void:
	var distances := {"melee": 112, "ranged": 398, "charger": 298, "thorn": 340, "moth": 365,
		"crab": 171, "jelly": 200, "wolf": 245, "drake": 310}
	for kind: String in distances:
		var guard := fixture(kind, distances[kind])
		game.guards.tick(0.01)
		check(guard.guard_phase == "windup" and not guard.quake and game.guards.play_visible().size() == 1,
			guard.name + "在扩展范围先预警普通招式")
		game.guards.tick(Guards.WINDUP[kind] + 0.01)
		game.guards.tick(0.75)
		check(game.health == 90 and guard.quake_ready, guard.name + "攻击命中后可以衔接裂地震")
	game.states.quarry.enemies.clear()
	game.world_events._new_elite("quarry", FIELD, "swift")
	var elite: Dictionary = game.world_events.elite
	elite.guard_left = 0
	game.player_foot = FIELD + Vector2(110, 0)
	game.guards.tick(0.01)
	check(elite.guard_phase == "idle", "精英保留原有起手距离")
	game.player_foot = FIELD + Vector2(80, 0)
	game.guards.tick(0.01)
	game.player_foot = FIELD + Vector2(117, 0)
	game.hurt_timer = 0
	game.health = 100
	game.guards.tick(0.7)
	check(game.health == 100 and not elite.quake_ready, "精英保留原有判定半径且不触发裂地震")
	game.world_events.elite = {}

func begin_quake() -> Dictionary:
	var guard := fixture("melee", 90)
	game.guards.tick(0.01)
	game.player_foot = FIELD + Vector2(218, 0)
	game.guards.tick(0.7)
	game.guards.tick(Guards.RECOVERY)
	game.guards.tick(0.01)
	game.model.position = game.player_foot
	game._update_camera()
	return guard

func check_quake() -> void:
	var guard := begin_quake()
	var center: Vector2 = game.player_foot
	var warning: Dictionary = game.guards.play_visible()[0]
	check(guard.quake and guard.guard_target == center and guard.guard_left == Guards.QUAKE_WINDUP and game.health == 100, "首招落空后才锁定脚下并完整预警")
	check(warning.appearance.contains("裂地震") and is_equal_approx(warning.visible_bounds.width, Guards.QUAKE_RADIUS * 2 * game.WORLD_ZOOM), "公开观察与伤害圈等宽")
	game.journal.show()
	game.guards.tick(1.5)
	check(guard.guard_left == Guards.QUAKE_WINDUP and game.guards.quake_cooldown == Guards.QUAKE_COOLDOWN and game.guards.play_visible().is_empty(), "暂停冻结蓄力与共用冷却")
	game.journal.hide()
	game.guards.tick(0.79)
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await capture("guard_quake_windup")
	game.guards.tick(0.4)
	check(game.health == 100 and Guards.pose(guard, 0) == 17, "出手前一帧不判伤")
	game.guards.tick(0.02)
	check(game.health == 90 and guard.guard_phase == "recover" and Guards.pose(guard, 0) == 18, "落地帧在圈内只结算普通伤害一次")
	game.guards.tick(0.16)
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await capture("guard_quake_impact")
	game.hurt_timer = 0
	game.guards.tick(0.3)
	check(game.health == 90 and game.guards.play_visible().is_empty(), "冲击余光不再判伤")
	guard = begin_quake()
	game.player_foot = game.move_world(center, Vector2(0, Guards.QUAKE_RADIUS + 1))
	game.guards.tick(Guards.QUAKE_WINDUP)
	check(game.health == 100 and guard.guard_target == center and guard.guard_phase == "recover", "走出红圈一像素即躲开，落点不追踪")
	guard = begin_quake()
	game.player_foot += Vector2(0, Guards.QUAKE_RADIUS)
	game.guards.tick(Guards.QUAKE_WINDUP)
	check(game.health == 90, "边界以内含边缘受伤")
	guard = begin_quake()
	var other := Guards.create(FIELD + Vector2(0, 70), "melee")
	other.guard_left = 0
	other.quake_ready = true
	game.states.quarry.enemies.append(other)
	game.guards.tick(0.1)
	check(not other.quake and game.guards.play_visible().size() == 1, "同批小怪只能有一只蓄力裂地震")
	game._damage(guard, 2, "l")
	game.guards.tick(1.5)
	check(not guard.quake and game.health == 100 and not other.quake, "强打断立即取消旧圈且同伴仍受共用冷却约束")
	guard.hp = 0
	game.guards.tick(4.5)
	check(other.quake and other.guard_left == Guards.QUAKE_WINDUP, "共用冷却结束后同伴可重新预警")
	other.hp = 0
	game.guards.tick(2)
	check(game.health == 100 and game.guards.play_visible().is_empty(), "击败施法者撤销预警和伤害")

func check_reset() -> void:
	var guard := begin_quake()
	game.player_foot = Vector2(1190, 1300)
	game.disengage_on_town_entry(Vector2(1210, 1300))
	check(game.in_safe_zone() and not guard.quake and not guard.quake_ready, "踏入城镇撤销裂地震")
	guard = begin_quake()
	game.enter_region("post")
	game.enter_region("quarry")
	check(not guard.quake and not guard.quake_ready and game.guards.quake_cooldown == 0, "往返地图取消旧圈及蓄力资格")
	guard = begin_quake()
	check(game.persistence.save_now(), "蓄力时可以保存")
	await open_game()
	guard = game.states.quarry.enemies[0]
	game.guards.tick(0.25)
	check(guard.guard_phase == "idle" and not guard.quake and not guard.quake_ready and game.health == 100, "读档保留反应时间，不补结算旧圈")

func check_chest() -> void:
	var chests = game.get_node("Chests")
	if chests.regions.quarry.size() == 2: chests._add_chest("quarry", true)
	var chest: Dictionary = chests.regions.quarry[-1]
	game.player_foot = chest.position
	chests.interact(chest)
	chest.warning = 0.0
	chest.boss.cooldown = 5.0
	var mob: Dictionary = chest.mobs[0]
	mob.position = chest.position - Vector2(38, 0)
	game.hurt_timer = 0
	chests.tick(0.01)
	check(game.health == 94 and not mob.quake and mob.quake_ready, "异变守卫拓宽拳距，首拳不放大圈")
	game.player_foot = mob.home
	game._update_camera()
	chests.tick(0.71)
	check(mob.quake and chests.play_visible_encounters().warnings.size() == 1, "异变守卫拳后锁定脚下")
	game.hurt_timer = 0
	chests.tick(Guards.QUAKE_WINDUP)
	check(game.health == 88 and mob.attack_fx > 0, "异变裂地震沿用守箱小怪伤害")
	game.enter_region("post")
	check(not mob.quake and not mob.quake_ready, "切图清理异变守卫状态")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	game.enter_region("quarry")
	check_reach()
	await check_quake()
	await check_reset()
	check_chest()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
