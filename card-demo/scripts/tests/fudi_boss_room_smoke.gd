extends "res://scripts/tests/fudi_progress_smoke.gd"

const Room = preload("res://scripts/scenes/fudi_boss_room.gd")
var room
var bosses

func stand(foot: Vector2) -> void:
	game.player_foot = foot
	game.model.position = foot
	game._update_camera()
	game._refresh_ui()

func roundtrip() -> void:
	var snapshot: Dictionary = game.persistence.capture()
	var raw: Variant = JSON.parse_string(JSON.stringify({"version": Save.VERSION, "data": Save.encode(snapshot)}))
	var data: Dictionary = game.persistence.decode_snapshot(raw)
	check(not data.is_empty(), "战场进度通过存档校验")
	if not data.is_empty(): game.persistence.apply(data)

func check_room(id: String) -> void:
	var config: Dictionary = Room.Catalog.DEFINITIONS[id]
	game.enter_region(config.region)
	var gate: Vector2 = config.point * Maps.MAPS[config.region].size
	var boss: Dictionary = bosses.bosses[id]
	stand(gate)
	check(bosses.targets(game.region).is_empty() and boss not in game.combat_targets(), id + " 原野无活动首领")
	check(game.focus.get("kind") == "boss_enter" and Maps.walkable(game.region, gate), id + " 驻地可站立且优先挑战")
	var guards: Array = game.current_guards()
	var before := guards.map(func(guard): return guard.position)
	var loot: int = game.states[game.region].pickups.size()
	game.projectiles.append({"life": 0.1})
	await tap(KEY_E)
	check(room.id == id and game.world_canvas.size == Room.SIZE, id + " E 进入独立地图")
	if not room.active: return
	check(game.player_foot == Room.SPAWN and boss.position == Room.HOME, id + " 双方落位")
	check(not game.fog.visible and not game.minimap.visible and not game.can_fast_travel("grove"), id + " 不揭开原野迷雾，关闭传送")
	check(game.combat_targets() == [boss] and game._attack_targets() == [boss] and game.current_guards().is_empty(), id + " 仅挑战本区首领")
	check(game.projectiles.is_empty() and game.pots.targets.is_empty() and game.get_node("Traps").hazards.is_empty(), id + " 不带入飞弹、陶罐和陷阱")
	check(game.move_world(Room.SPAWN, Vector2(-3000,-3000)) == Vector2(187,187)
		and game.move_world(Room.SPAWN, Vector2(3000,3000)) == Vector2(2213,1413), id + " 四边留墙和角色半径")
	check(game.move_world(Room.SPAWN, Vector2(-840,-720)) == Vector2(360,400)
		and bosses.visible_path(Vector2(360,400), Vector2(2100,1260)), id + " 场内可自由横移、斜穿")
	stand(Vector2(2080, 1340))
	bosses.tick(0.1)
	game._process(0.1)
	check(boss.position != Room.HOME and bosses.focus == boss and guards.map(func(guard): return guard.position) == before, id + " 远处仍追击且野外不动")
	if id == "H04": check_storm(boss)
	if id == "H02": check_resume(boss, gate)
	game._damage(boss, boss.hp)
	game._remove_dead()
	var count: int = room.pickups.size()
	game._remove_dead()
	check(boss.paid and boss.equipment_paid and count >= config.count and count == room.pickups.size(), id + " 击败只结算一次")
	check(game.states[game.region].pickups.size() == loot, id + " 两张地图掉落互不混入")
	if id == "H02":
		roundtrip()
		check(room.id == id and room.pickups.size() == count and boss.hp == 0, "掉落未拾取可读回，不复活")
		var item: String = config.drop
		var held: int = game.inventory[item]
		stand(boss.position)
		game._collect_nearby()
		check(game.inventory[item] == held + config.count, "就地拾取首领材料")
	var unclaimed: int = room.pickups.size()
	stand(Room.EXIT)
	await tap(KEY_E)
	check(not room.active and game.region == config.region and game.player_foot == gate and game.ground.visible, id + " 南门返回原进入位置")
	check(room.entrance().is_empty() and game.states[game.region].pickups.size() == loot + unclaimed, id + " 驻地关闭，遗漏掉落带回原野")
	check(game.persistence.valid(game.persistence.capture()), id + " 退出后原野进度有效")

func check_resume(boss: Dictionary, gate: Vector2) -> void:
	game._damage(boss, 55)
	var hp: int = boss.hp
	var point: Vector2 = boss.position
	var foot: Vector2 = game.player_foot
	var data: Dictionary = game.persistence.capture()
	check(data.regions.grove.foot == gate, "战场坐标不覆盖原野落脚点")
	data.boss_room.foot = Vector2.ZERO
	check(not game.persistence.valid(data), "拒绝战场墙外坐标")
	roundtrip()
	check(room.id == "H02" and game.player_foot == foot and boss.position == point and boss.hp == hp, "读档恢复首领战、坐标与生命")
	stand(Room.EXIT)
	game.interact()
	check(not room.active and game.player_foot == gate and boss.hp == hp, "中途撤退保留伤势")
	game.interact()
	check(room.active and boss.position == Room.HOME and boss.hp == hp, "再次挑战从出生点开战")
	game.health = 0
	game._end_round(false)
	roundtrip()
	game.recover_from_defeat()
	check(not room.active and game.health == 60 and boss.hp == boss.max_hp, "战败重整返回野外，首领回满")
	check(game.player_foot == Maps.MAPS.grove.spawn * Maps.MAPS.grove.size, "战败撤回原区休息点")
	stand(gate)
	game.interact()

func check_storm(boss: Dictionary) -> void:
	var field = game.field_events
	field.warmth = 15.0
	stand(Room.HOME)
	var hp: int = boss.hp
	field.tick(0.1)
	field.tick(2.9)
	check(boss.hp == hp - 32 and boss.stagger_left > 0, "灰翼战场引风雪破防")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	room = game.boss_room
	bosses = game.get_node("Bosses")
	var legacy: Dictionary = game.persistence.capture()
	legacy.erase("boss_room")
	check(game.persistence.valid(legacy), "旧存档无需战场字段")
	for id: String in Room.Catalog.DEFINITIONS:
		await check_room(id)
	check(bosses.remaining() == 0, "八座独立战场全部攻克")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
