extends "res://scripts/tests/fudi_progress_smoke.gd"

const Routes = preload("res://scripts/scenes/fudi_routes.gd")
const Field = preload("res://scripts/scenes/fudi_field_events.gd")
const Interiors = preload("res://scripts/scenes/fudi_interiors.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const BRANCHES := {
	"grove": [Vector2(864,1512), Vector2(1260,1704), Routes.MARKET, Vector2(2628,1944)],
	"post": [Vector2(1254,286), Vector2(1976,494), Vector2(684,2132)],
	"quarry": [Vector2(1880,1742), Vector2(2760,2200), Vector2(3120,1430)],
	"ruins": [Vector2(1302,448), Field.RELIC],
	"refuge": [Field.SURVIVOR, Field.CAMP, Vector2(1180,2580)],
	"wetland": [Routes.SLUICE, Vector2(1150,2190), Vector2(3496,2430)],
	"causeway": [Routes.TIMBER, Routes.CROSSING, Vector2(3648,1540)],
	"kilnwood": [Field.WELL, Vector2(828,2912), Vector2(3772,672)],
	"archive": [Vector2(1800,2470), Vector2(3200,2470), Vector2(2750,288)],
	"snowridge": [Vector2(3952,1836), Vector2(3848,306)],
}
const SAMPLE := {
	"grove": Vector2(1850,1770), "post": Vector2(1976,615), "quarry": Vector2(1970,1840),
	"ruins": Vector2(2394,1505), "refuge": Vector2(1130,2120), "wetland": Vector2(2285,680),
	"causeway": Vector2(2190,1380), "kilnwood": Vector2(1360,1370), "archive": Vector2(1890,2550),
	"snowridge": Vector2(3820,1900),
}

func stand(point: Vector2) -> void:
	game.player_foot = point
	game.model.position = point
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()

func action(point: Vector2) -> void:
	stand(point)
	check(game.interaction_target().get("kind") == "route", "按距离选择路线交互 " + str(point))
	await tap(KEY_E)

func verify_network(id: String) -> void:
	var map: Dictionary = Maps.MAPS[id]
	var targets: Array = BRANCHES[id].duplicate()
	targets.append(Buildings.entrance(id))
	targets.append_array(game.routes.markers(id))
	if id == "kilnwood": targets.append_array(Field.PILES)
	if id == "ruins": targets.append_array(Field.PILLARS)
	for npc: String in game.npcs.DEFINITIONS:
		if game.npcs.region_of(npc) == id: targets.append(game.npcs.position_of(npc))
	for exit: Array in map.exits: targets.append(exit[1] * map.size)
	for site: Array in map.sites: targets.append(site[1] * map.size)
	for chest: Dictionary in game.get_node("Chests").regions[id]: targets.append(chest.position)
	if Maps.Art.opened.get(id, false):
		targets.append(Routes.AMBUSH[id])
		for item: Dictionary in game.states[id].pickups: targets.append(item.position)
	var grid: AStarGrid2D = game.npcs._grid(id)
	var start: Vector2i = game.npcs._cell(id, map.spawn * map.size)
	var connected := true
	for point: Vector2 in targets:
		var dest: Vector2i = game.npcs._cell(id, point)
		if not Maps.walkable(id, point) or grid.get_point_position(dest).distance_to(point) > 90 or grid.get_id_path(start, dest).is_empty():
			print("UNREACHABLE ", id, point)
			connected = false
	check(connected, "支路、事件、NPC、建筑、宝箱与出口可达 " + id)

func verify_ambush(id: String) -> void:
	var center: Vector2 = Routes.AMBUSH[id]
	stand(center)
	game.routes.tick(0.1)
	var group: Array = game.routes.ambushers
	check(group.size() == 2 and game.combat_targets().has(group[0]) and Maps.walkable(id, group[0].position) and Maps.walkable(id, group[1].position), "双侧伏兵加入实战 " + id)
	game.guards.tick(0.1)
	await capture("ambush_" + id)
	game.enter_region("post")
	check(group.is_empty() and game.guards.shots.is_empty(), "切图撤走伏兵和飞弹 " + id)
	game.enter_region(id)
	game.routes.tick(0.1)
	var before: int = game.inventory.crystal
	for guard: Dictionary in group: game._damage(guard, 100)
	game._remove_dead()
	game.routes.tick(0.1)
	check(group.is_empty() and game.routes.state[id] == 3 and game.inventory.crystal == before + 2, "重返遭遇战，清场只结算一次 " + id)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var previous: Dictionary = game.persistence.capture()
	for id: String in Maps.IDS:
		game.enter_region(id)
		verify_network(id)
		stand(SAMPLE[id])
		await capture("paths_" + id)
		game.tools.open_map()
		await frames()
		var detail := ""
		for label: Label in game.tools.atlas.detail.get_children(): detail += label.text
		check(detail.contains(game.routes.summary(id)), "M 地图展示本地玩法 " + id)
		game.tools.atlas.close()
	game.enter_region("grove")
	game.inventory.berry = 2
	await action(Routes.MARKET)
	await action(Routes.MARKET)
	check(game.inventory.berry_tonic == 1 and game.inventory.berry == 0, "百味摊按库存交易")
	game.enter_region("wetland")
	var shallow: Vector2 = Routes.AMBUSH.wetland
	check(not Maps.walkable("wetland", shallow), "水闸关闭时浅滩不可通行")
	var initial: int = game.states.wetland.pickups.size()
	await action(Routes.SLUICE)
	check(Maps.walkable("wetland", shallow) and game.states.wetland.pickups.size() == initial + 4 and game.routes.target().is_empty(), "开闸退水，药草仅出现一次")
	verify_network("wetland")
	var foot := Routes.SLUICE
	for point: Vector2 in [Vector2(2346,1140), Vector2(2162,1830), Vector2(2576,1920), Vector2(3082,1560), Maps.site_position("wetland", 2)]:
		foot = game.move_world(foot, point - foot)
		check(foot.distance_to(point) < 1, "沿退水新路步行至长亭 " + str(point))
	stand(shallow)
	check(game.persistence.save_now(), "在退水后的河床存档")
	await open_game()
	check(game.player_foot == shallow and Maps.walkable("wetland", shallow) and game.ground.material.get_shader_parameter("open_path"), "读档同步恢复河床和小地图")
	await verify_ambush("wetland")
	game.enter_region("causeway")
	check(not Maps.walkable("causeway", Routes.AMBUSH.causeway), "悬崖断口不可直接穿越")
	await action(Routes.TIMBER)
	check(game.routes.state.causeway == 1 and not Maps.walkable("causeway", Routes.AMBUSH.causeway), "搬到桥材后仍须铺桥")
	await action(Routes.CROSSING)
	verify_network("causeway")
	check(game.move_world(Routes.CROSSING, Vector2(1120,0)).distance_to(Routes.CROSSING + Vector2(1120,0)) < 1, "新桥可以从西岸走到东岸")
	await verify_ambush("causeway")
	check(game.persistence.save_now(), "双路已通存档")
	await open_game()
	check(game.routes.state == {"wetland":3,"causeway":3} and Maps.Art.opened.wetland and Maps.Art.opened.causeway, "两地捷径和战果持续保留")
	var bad: Dictionary = game.persistence.capture()
	bad.routes.wetland = 1
	check(not game.persistence.valid(bad), "拒绝不存在的水位进度")
	for key: String in ["interiors","field_events","routes"]: previous.erase(key)
	for version in range(1, 5):
		var migrated: Dictionary = game.persistence.decode_snapshot({"version":version,"data":Save.encode(previous)})
		check(migrated.routes == Routes.INITIAL and migrated.field_events == Field.INITIAL and migrated.interiors == Interiors.INITIAL and migrated.inventory == previous.inventory, "旧档保留库存并独立初始化新事件 v%d" % version)
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	check(not Maps.walkable("wetland", shallow) and not Maps.walkable("causeway", Routes.AMBUSH.causeway), "新一轮恢复高水位与断口")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks,failures])
	await close_game()
	quit(1 if failures else 0)
