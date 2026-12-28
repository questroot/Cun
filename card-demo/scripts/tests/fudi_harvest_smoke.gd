extends "res://scripts/tests/fudi_progress_smoke.gd"

const Harvest := preload("res://scripts/scenes/fudi_harvest.gd")
const Buildings := preload("res://scripts/scenes/building_catalog.gd")

func check_sites(id: String) -> void:
	var map: Dictionary = Maps.MAPS[id]
	var state: Dictionary = game.states[id]
	check(game.remaining_resources(id) == game.Catalog.REGIONS[id].resources and state.weather_plots.size() == 6, id + " 物料种类、数量和药圃数不变")
	var occupied: Array[Vector2] = []
	for chest: Dictionary in game.get_node("Chests").regions[id]: occupied.append(chest.position)
	var safe := 0
	var clear := true
	var closest_road := INF
	var nodes: Array = state.pickups + state.weather_plots
	for node: Dictionary in nodes:
		var point: Vector2 = node.position
		if Maps.safe(id, point): safe += 1
		for other: Vector2 in occupied:
			if point.distance_to(other) < 76: clear = false
		occupied.append(point)
		for road: Array in map.roads:
			for i in range(1, road.size()):
				var nearest := Geometry2D.get_closest_point_to_segment(point, road[i - 1] * map.size, road[i] * map.size)
				closest_road = minf(closest_road, point.distance_to(nearest))
		if not Maps.walkable(id, point, 55) or point.distance_to(map.spawn * map.size) < 400: clear = false
		if game.NPCs.reserved(id, point) or game.FieldEvents.reserved(id, point) or game.Pots.reserved(id, point) or game.Routes.reserved(id, point): clear = false
		if point.distance_to(Buildings.entrance(id)) < 160 or point.distance_to(Buildings.altar_position(id)) < 140: clear = false
	check(clear, id + " 采集点能站立，避开休息点、建筑、宝箱、人物和机关")
	check(closest_road > map.get("art_radius", 112) + 35, "%s 采集点在路肩外，距路心最近 %.1f" % [id, closest_road])
	if id in Maps.MIXED:
		check(safe > 0 and safe < nodes.size(), id + " 城镇和野外均有采集点")

func check_migration() -> void:
	var weather = game.get_node("Weather")
	weather.tick(30)
	var snapshot: Dictionary = game.persistence.capture()
	snapshot.erase("harvest_layout")
	var old: Dictionary = snapshot.regions.grove
	old.pickups.pop_front()
	snapshot.inventory.wood += 1
	var road: Vector2 = Maps.site_position("grove", 0)
	for item: Dictionary in old.pickups:
		item.erase("hp")
		if item.item == "wood": item.position = road
	var plot: Dictionary = old.plots[0]
	var index: int = old.pickups.find(plot.pickup)
	old.pickups[index].position = road
	plot.position = road
	plot.pickup.position = road
	old.pickups.erase(old.plots[1].pickup)
	var drops := [{"item": "wood", "position": road, "monster_drop": true},
		{"item": "resin", "position": road, "boss_drop": true},
		{"item": "herb", "position": game.Pots.POINTS.grove[0]},
		{"item": "herb", "position": old.chests[0].position}]
	old.pickups.append_array(drops)
	var herb := {"item": "herb", "position": game.Routes.SLUICE_HERBS[0]}
	snapshot.regions.wetland.pickups.append(herb)
	var loaded: Dictionary = game.persistence.decode_snapshot({"version": 6, "data": Save.encode(snapshot)})
	var region: Dictionary = loaded.regions.grove
	check(region.pickups.size() == old.pickups.size() and loaded.inventory.wood == 1, "旧档不补发已采资源，不改库存")
	var wood := 0
	for pickup: Dictionary in region.pickups:
		if pickup.item == "wood" and pickup.position in Harvest.SITES.grove.wood and pickup.get("hp") == Harvest.HARDNESS: wood += 1
	check(wood == 7, "七份未采木料迁为可砍伐的树木")
	check(region.pickups.slice(-4) == drops and loaded.regions.wetland.pickups.back() == herb, "战利品、秋收赠礼和开闸灵草原地保留")
	check(region.plots[0].position == Harvest.PLOTS.grove[0] and region.pickups.has(region.plots[0].pickup) and region.plots[0].pickup.position == Harvest.PLOTS.grove[0], "成熟药草随药圃移动")
	game.persistence.apply(loaded)
	weather.tick(1)
	check(weather.plots.grove[0].ripe and not weather.plots.grove[1].ripe and weather.plots.grove[1].harvests == 1, "采摘与生长结算之间的旧档不会复活刚采的草药")
	game.player_foot = Harvest.SITES.grove.wood[0]
	game.interact()
	var current: Dictionary = game.persistence.capture()
	var again: Dictionary = game.persistence.decode_snapshot({"version": Save.VERSION, "data": Save.encode(current)})
	check(again.regions.grove.pickups == current.regions.grove.pickups and again.inventory.wood == 2, "再次读档保留具体采集点的空缺")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	for id: String in Maps.IDS: check_sites(id)
	check_migration()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
