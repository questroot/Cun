extends "res://scripts/tests/fudi_progress_smoke.gd"

const Routes = preload("res://scripts/scenes/fudi_routes.gd")
const Field = preload("res://scripts/scenes/fudi_field_events.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Paths = preload("res://scripts/tests/fudi_routes_smoke.gd")
const STEP := 5

func cell(foot: Vector2, width: int) -> int:
	return floori(foot.y / STEP) * width + floori(foot.x / STEP)

func verify_region(id: String) -> int:
	var map: Dictionary = Maps.MAPS[id]
	var size := Vector2i(map.size / STEP)
	var spawn: Vector2 = map.spawn * map.size
	var label := id + (" 开通后" if Maps.Art.opened.get(id, false) else "")
	# Use the actual player clearance on the same five-unit centres as the path image.
	var cells := PackedByteArray()
	cells.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			if Maps.walkable(id, Vector2(x + 0.5, y + 0.5) * STEP):
				cells[y * size.x + x] = 1
	var start := cell(spawn, size.x)
	check(Maps.walkable(id, spawn) and cells[start] == 1, label + " 出生点可站立")
	# The 22-unit border is solid. A 4-neighbour step never cuts a blocked corner.
	var offsets := [-size.x, -1, 1, size.x]
	var queue := PackedInt32Array([start])
	cells[start] = 2
	var cursor := 0
	while cursor < queue.size():
		var here := queue[cursor]
		cursor += 1
		for offset: int in offsets:
			var next := here + offset
			if cells[next] == 1:
				cells[next] = 2
				queue.append(next)
	var island := cells.find(1)
	if island >= 0:
		print("ISOLATED ", label, " count ", cells.count(1), " first ", Vector2(island % size.x + 0.5, floorf(float(island) / size.x) + 0.5) * STEP)
	check(island < 0, "%s 四向连通 %d 格" % [label, queue.size()])
	check(queue.size() * 2 > cells.size(), label + " 可达地面超过地图一半")

	var goals: Array = Paths.BRANCHES[id].duplicate()
	goals.append(Buildings.entrance(id))
	goals.append(Buildings.altar_position(id))
	if Field.FIXTURES.has(id): goals.append_array(Field.FIXTURES[id])
	if Routes.SIGNS.has(id): goals.append(Routes.SIGNS[id][0])
	if Maps.Art.opened.get(id, false): goals.append(Routes.AMBUSH[id])
	for road: Array in map.roads:
		for vertex: Vector2 in road: goals.append(vertex * map.size)
	for site: Array in map.sites: goals.append(site[1] * map.size)
	for gate: Array in map.exits:
		goals.append(gate[1] * map.size)
		goals.append(Maps.arrival_point(id, gate[0]))
	var blocked := []
	for point: Vector2 in goals:
		if not Maps.walkable(id, point) or cells[cell(point, size.x)] != 2:
			blocked.append(point)
	if not blocked.is_empty(): print("BLOCKED ", label, " ", blocked)
	check(blocked.is_empty(), "%s 入口、支路、机关与地标可达" % label)
	return queue.size()

func verify_exits() -> void:
	var seen := {"grove": true}
	var pending := ["grove"]
	while not pending.is_empty():
		var id: String = pending.pop_back()
		var destinations := {}
		for gate: Array in Maps.MAPS[id].exits:
			var target: String = gate[0]
			destinations[target] = true
			check(Maps.MAPS[target].exits.any(func(back: Array) -> bool: return back[0] == id), "%s ↔ %s 可往返" % [id, target])
			if not seen.has(target):
				seen[target] = true
				pending.append(target)
		check(Maps.MAPS[id].exits.size() == 3 and destinations.size() == 3 and not destinations.has(id), id + " 三个出口指向不同区域")
	check(seen.size() == 10 and seen.has_all(Maps.IDS), "从青岚灶街可遍历十域")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	verify_exits()
	var tested_gates := 0
	for id: String in Maps.IDS:
		var before := verify_region(id)
		game.enter_region(id)
		var gate: Dictionary = game.boss_room.entrance()
		if not gate.is_empty():
			tested_gates += 1
			for i in 8:
				var dash: Vector2 = Vector2.from_angle(i * TAU / 8) * game.DODGE_DISTANCE
				check(game.move_world(gate.position, dash).distance_to(gate.position + dash) < 1, "%s 挑战入口可完整闪避方向 %d" % [id, i])
		if not Routes.AMBUSH.has(id): continue
		check(not Maps.walkable(id, Routes.AMBUSH[id]), id + " 初始锁闭")
		for point: Vector2 in ([Routes.SLUICE] if id == "wetland" else [Routes.TIMBER, Routes.CROSSING]):
			game.player_foot = point
			game.interact()
		check(verify_region(id) > before, id + " 开通后可达范围扩大")
	check(tested_gates == 8, "八座挑战入口均覆盖八向闪避测试")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
