extends SceneTree
const Rules = preload("res://scripts/scenes/chest_catalog.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Buildings = preload("res://scripts/scenes/building_catalog.gd")
const Bosses = preload("res://scripts/scenes/boss_catalog.gd")
const MaterialArt = preload("res://scripts/scenes/fudi_material_art.gd")
var game
var chests
var checks := 0
var failures := 0

func _initialize() -> void:
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s: %s" % ["PASS" if ok else "FAIL", message])

func frames() -> void:
	for i in range(3):
		await process_frame

func key(code: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func open_fudi(hard_mode := false) -> void:
	if current_scene != null:
		current_scene.free()
	game = load("res://scenes/Fudi.tscn").instantiate()
	game.hard_mode = hard_mode
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	await frames()
	chests = game.get_node("Chests")

func force_boss_roll(wanted: bool) -> void:
	var probe := RandomNumberGenerator.new()
	probe.seed = 102030
	for i in range(1000):
		var before := probe.state
		if (probe.randf() < Rules.BOSS_DROP_CHANCE) == wanted:
			# A six-item pool would yield a weapon here, catching an accidental region roll.
			if wanted and game.region in ["wetland", "kilnwood"] and probe.randi_range(0, 5) != 5: continue
			chests.rng.state = before
			return
	check(false, "找不到守箱首领掉落分支种子")

func force_chest_weapon(wanted: bool) -> void:
	var probe := RandomNumberGenerator.new()
	probe.seed = 405060
	var choices := Loot.pool(Loot.REGIONS[game.region])
	for i in range(100):
		var before := probe.state
		var item: String = choices[probe.randi_range(0, choices.size() - 1)]
		if Gear.WEAPONS.has(item) == wanted:
			chests.rng.state = before
			return
	check(false, "找不到宝箱护甲或武器掉落种子")

func enhanced_drops(id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for pickup: Dictionary in game.states[id].pickups:
		if pickup.get("chest_boss_drop", false):
			result.append(pickup)
	return result

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	game.model.position = game.player_foot
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await frames()
	await RenderingServer.frame_post_draw
	var path := "user://chests_%s.png" % label
	check(root.get_texture().get_image().save_png(path) == OK, "真实渲染截图 " + label)
	print("CHESTS_CAPTURE: " + ProjectSettings.globalize_path(path))

func run_checks() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Chests-"):
		printerr("Chest checks require an isolated Cun-Chests-* save directory.")
		quit(2)
		return
	await frames()
	var data = root.get_node("DataManager")
	data.write_save()
	var saved := FileAccess.get_file_as_string(data.SAVE_PATH)
	await open_fudi()
	check(chests.initialized and chests.remaining() == 0, "宝箱初始化且未开启不生成敌人")
	check(MaterialArt.CHESTS.size() == 6
		and MaterialArt.chest_texture(false, "sealed").resource_path.ends_with("normal_closed.png")
		and MaterialArt.chest_texture(false, "opened").resource_path.ends_with("normal_open.png")
		and MaterialArt.chest_texture(true, "sealed").resource_path.ends_with("mutated_closed.png")
		and MaterialArt.chest_texture(true, "guarding").resource_path.ends_with("mutated_guarding.png")
		and MaterialArt.chest_texture(true, "cleared").resource_path.ends_with("mutated_cleared.png")
		and MaterialArt.chest_texture(true, "opened").resource_path.ends_with("mutated_open.png"), "六张细绘宝箱按普通/异变与状态映射")
	var mutations := 0
	for id: String in Maps.IDS:
		var normal := 0
		var valid := true
		var clear_entry := true
		for chest: Dictionary in chests.regions[id]:
			normal += int(not chest.mutated)
			mutations += int(chest.mutated)
			valid = valid and Maps.walkable(id, chest.position, 28) and chest.position.distance_to(Maps.MAPS[id].spawn * Maps.MAPS[id].size) >= 400
			clear_entry = clear_entry and chest.position.distance_to(Buildings.entrance(id)) > chests.REACH + Buildings.DOOR_RADIUS and chest.position.distance_to(Buildings.altar_position(id)) > chests.REACH + Buildings.ALTAR_RADIUS
			for other: Dictionary in chests.regions[id]:
				if not is_same(chest, other):
					valid = valid and chest.position.distance_to(other.position) >= 240
		check(normal == 2 and valid, "地图两普通箱，落点合法并远离出生 " + id)
		check(clear_entry, "宝箱交互范围避开建筑入口和石碑 " + id)
	check(mutations >= 1 and mutations <= Maps.IDS.size(), "随机额外异变箱，整轮至少一处")
	# Normal chest through the actual E input; rewards remain visible pickups.
	game.inventory["w01-ashen-echo@mutated"] = 1
	var normal: Dictionary = chests.regions.grove[0]
	game.player_foot = normal.position
	await capture("normal_sealed")
	var count: int = game.states.grove.pickups.size()
	force_chest_weapon(false)
	key(KEY_E)
	check(normal.state == "opened" and normal.rewarded and game.states.grove.pickups.size() == count + 4, "E开启普通箱：一件装备与三份材料")
	check(Gear.slot(game.states.grove.pickups[count].item) != "weapon", "已有异变武器时灶街首箱沿用原随机护甲分支")
	var armor_boost: float = chests.weather_boost()
	var armor_shake: float = chests.opening_shakes[normal.position].strength
	check(armor_boost > 0, "护甲开箱启动箱体晃动与天气增强")
	key(KEY_E)
	chests.interact(normal)
	check(game.states.grove.pickups.size() == count + 4, "重复按E和调用不能重复发箱内奖励")
	var reward_points: Array[Vector2] = []
	for pickup: Dictionary in game.states.grove.pickups:
		if pickup.get("chest_drop", false):
			reward_points.append(pickup.position)
	var total: int = game._inventory_total()
	for point: Vector2 in reward_points:
		game.player_foot = point
		game._collect_nearby()
	check(game._inventory_total() >= total + 4, "宝箱奖励靠近实际入行囊")
	var weapon_box: Dictionary = chests.regions.grove[1]
	game.player_foot = weapon_box.position
	force_chest_weapon(true)
	chests.interact(weapon_box)
	check(chests.opening_shakes[weapon_box.position].strength > armor_shake and chests.weather_boost() > armor_boost, "实际抽到武器时，晃动和天气增强强于护甲")
	var marked_position: Vector2 = weapon_box.position
	chests.tick(0.045)
	game.player_foot = marked_position + Vector2(-130, 0)
	await capture("weapon_chest_shake")
	var fading_boost: float = chests.weather_boost()
	game.journal.show()
	chests.tick(0.3)
	check(chests.weather_boost() == fading_boost, "打开行囊暂停开箱晃动")
	game.journal.hide()
	chests.tick(0.7)
	check(chests.opening_shakes.is_empty() and chests.weather_boost() == 0.0 and weapon_box.position == marked_position, "开箱晃动和天气增强到期，箱体坐标保持原位")
	var upgraded_item := ""
	for index in range(Maps.IDS.size()):
		var id: String = Maps.IDS[index]
		game.enter_region(id)
		chests._add_chest(id, true)
		var chest: Dictionary = chests.regions[id][-1]
		game.player_foot = chest.position
		var before: int = game.states[id].pickups.size()
		key(KEY_E)
		check(chest.state == "guarding" and chests.targets(id).size() == 5 and game.states[id].pickups.size() == before, "E触发四小怪与一首领，奖励锁定 " + id)
		if chest.state != "guarding":
			continue
		var boss: Dictionary = chest.boss
		var base: Dictionary = Bosses.DEFINITIONS[boss.art]
		check(boss.max_hp == ceili(float(base.hp) * 0.60) and boss.damage == ceili(float(base.damage) * 0.60), "守箱首领生命与伤害削弱至60% " + id)
		var safe := true
		for guard: Dictionary in chests.targets(id):
			safe = safe and Maps.walkable(id, guard.position, 28) and guard.position.distance_to(game.player_foot) >= 125
		check(safe, "五名守卫落点可达且不贴脸 " + id)
		var health: int = game.health
		chests.tick(0.6)
		check(game.health == health and chest.warning > 0, "开箱留完整安全预警 " + id)
		if index == 0:
			await capture("mutated_encounter")
			for modal: Control in [game.dialogue, game.journal, game.equipment.modal, game.tools.atlas]:
				modal.show()
				var warning: float = chest.warning
				chests.tick(2)
				check(chest.warning == warning and game.health == health, "模态暂停宝箱守卫 " + modal.get_class())
				modal.hide()
			chest.warning = 0.0
			var mob: Dictionary = chest.mobs[0]
			mob.position = chest.position - Vector2(30, 0)
			mob.technique = 0
			for frame in [31, 41, 51]:
				game.hurt_timer = 0.0
				chests.tick(0.01)
				check(game.health < health and game.Guards.pose(mob, 0) == frame, "异变守卫轮换拳法，出击与判伤同帧 " + str(frame))
				game.health = health
			mob.position = mob.home
			game.hurt_timer = 0.0
			boss.position = chest.position + Vector2(80, 0)
			boss.skill_index = 0
			boss.cooldown = 0.0
			chests._tick_boss(chest, 0.01)
			check(boss.windup > 0 and game.health == health, "守箱首领先预警再攻击")
			game.player_foot = chest.position + Vector2(-220, 0)
			chests._tick_boss(chest, float(chests.Skills.current(boss).windup)+.01)
			check(game.health == health, "走出锁定圈可躲守箱首领伤害")
			game.player_foot = boss.position + Vector2(-65, 0)
			boss.skill_index = 0
			boss.cooldown = 0.0
			game.hurt_timer = 0.0
			chests._tick_boss(chest, 0.01)
			chests._tick_boss(chest, float(chests.Skills.current(boss).windup)+.01)
			check(game.health == health - int(boss.damage), "首领实际造成削弱后伤害")
			boss.hp -= 7
			var injured: int = boss.hp
			game.enter_region("post")
			chests.tick(5)
			game.enter_region(id)
			check(boss.hp == injured and boss.windup == 0 and boss.cooldown >= 1.8, "旅行保留守卫伤势并取消预警")
			game.get_node("Weather").tick(76)
			check(boss.hp == injured and boss.max_hp == ceili(float(base.hp) * 0.60), "天气不覆盖守箱首领")
			game.equipment.effects.secondary_damage(boss, 24, "测试追加伤害", Color.WHITE)
			check(boss.hp == injured - 24 and boss.hp_trail == injured, "守箱首领的追加伤害也触发血条拖尾")
			var bars = game.get_node("Bosses")
			bars.refresh()
			check(is_same(bars.focus, boss) and bars.banner.text.contains("守箱") and boss.bar_hit.total == 24, "守箱首领受击独立显示伤害与身份")
			game.player_foot = boss.position + Vector2(-150, 0)
			await capture("boss_health_bar_hit")
			var local_boss: Dictionary = bars.targets(id)[0]
			local_boss.position = game.player_foot + Vector2(0, -90)
			game._apply_enemy_damage(local_boss, 16)
			bars.refresh()
			check(is_same(bars.focus, local_boss) and bars.impacts.size() == 2, "同场两位首领分别保留拖尾，主条切换到最新受击者")
			game._apply_enemy_damage(boss, 5)
			bars.refresh()
			check(is_same(bars.focus, boss) and boss.bar_hit.total == 29 and local_boss.bar_hit.total == 16, "切换攻击目标不混算两位首领的伤害")
			local_boss.position = local_boss.home
			game.enter_region("post")
			check(bars.impacts.is_empty() and not boss.has("hp_trail") and not local_boss.has("bar_hit"), "切图清空两位首领的血条反馈")
			game.enter_region(id)
		# Kill the boss via real J input and prove the two loot branches.
		var wanted := index % 2 == 0 or id in ["wetland", "kilnwood"]
		force_boss_roll(wanted)
		var loot_before := enhanced_drops(id).size()
		boss.hp = 1
		game.player_foot = boss.position.move_toward(chest.position, 75)
		game.facing = game.player_foot.direction_to(boss.position)
		game.cooldowns.j = 0.0
		key(KEY_J)
		check(int(boss.hp) == 0 and boss.paid and enhanced_drops(id).size() == loot_before + int(wanted), "实际J击杀，守箱首领概率分支 " + str(wanted) + " " + id)
		if wanted:
			check(chests.opening_shakes[chest.position].strength == 1.0, "实际掉出异变装备时触发最强晃动 " + id)
		if id in ["wetland", "kilnwood"]:
			var pool: Array = Loot.SETS.s4 if id == "wetland" else Loot.SETS.s5
			var drop: String = enhanced_drops(id)[-1].item
			check(Loot.chest_boss_pool(id) == pool and drop.ends_with("@mutated") and Loot.base_item(drop) in pool, "守箱首领只从当地异变套装五件中抽取 " + id)
		else:
			check(Loot.chest_boss_pool(id) == Loot.pool(Loot.REGIONS[id]), "其他守箱首领保留含武器的区域池 " + id)
		game._remove_dead()
		check(enhanced_drops(id).size() == loot_before + int(wanted) and chest.state == "guarding", "首领不重复掉落且小怪存活仍锁箱 " + id)
		if wanted and upgraded_item.is_empty():
			var pickup: Dictionary = enhanced_drops(id)[-1]
			upgraded_item = pickup.item
			game.effects.clear()
			game.player_foot = pickup.position + Vector2(130, 0)
			await capture("rare_glint")
			game.player_foot = pickup.position
			game._collect_nearby()
			check(game.inventory[upgraded_item] == 1 and Loot.base_item(upgraded_item) != upgraded_item, "强化品质装备拾取且与普通副本分开计数")
		for mob: Dictionary in chest.mobs:
			game._damage(mob, 999)
		game._remove_dead()
		check(chest.state == "cleared" and chests.targets(id).is_empty(), "清空守卫后解锁箱内奖励 " + id)
		if index == 0:
			var deaths: Array = game.enemy_feedback.bursts.filter(func(effect: Dictionary) -> bool: return effect.fallen)
			check(deaths.size() == 5 and deaths[0].boss and deaths[0].id == boss.id and deaths[0].scale.abs() == Vector2.ONE * game.EnemyFeedback.CHEST_BOSS_SCALE, "清箱后四小怪和首领阵亡特效继续播放，首领保留原体型")
			game.enemy_feedback.tick(0.18)
			await capture("chest_guards_fallen")
		game.player_foot = chest.position
		var loot_count: int = game.states[id].pickups.size()
		key(KEY_E)
		check(chest.state == "opened" and game.states[id].pickups.size() == loot_count + 4, "清怪后E领取一件装备与三材料 " + id)
	# Verify the entire enhanced family without modifying any base item's stats.
	for id: String in Loot.BASE_ITEMS:
		var base := Gear.stats(id)
		var improved := Gear.stats(id + "@mutated")
		var valid := Gear.slot(id) == Gear.slot(id + "@mutated")
		for stat: String in base:
			valid = valid and improved[stat] == ceili(float(base[stat]) * 1.3)
		check(valid and Gear.stats(id) == base, "强化属性提升30%、原数值不变 " + id)
	check(not upgraded_item.is_empty() and game.equipment.equip_item(upgraded_item), "实际掉落的强化装备可穿戴")
	var expected := Gear.loadout_stats(game.equipment.equipped)
	check(game.equipment.bonuses() == expected and game.equipment.detail_stats.text.contains("+"), "强化属性进入人物面板及实际加成接口")
	# Keep original set/weapon effects when using upgraded copies.
	game.inventory["w05-bone-halberd@mutated"] = 1
	game.equipment.equip_item("w05-bone-halberd@mutated")
	check(game.equipment.effects.weapon() == "w05-bone-halberd" and game.equipment.effects.attack_radius("j", 112) == 182, "异变武器保留原武器特效")
	var target: Dictionary = game.Guards.create(game.player_foot + Vector2(80, 0), "melee").merged({"hp": 200, "max_hp": 200, "flash": 0.0}, true)
	game.states[game.region].enemies = [target]
	var damage: int = 26 + game.equipment.bonuses().attack
	game.cooldowns.j = 0.0
	game.facing = Vector2.RIGHT
	game.attack("j")
	check(target.hp == 200 - damage, "异变武器增加真实J伤害")
	for id: String in ["s1-top@mutated", "s1-legs@mutated"]:
		game.inventory[id] = 1
		game.equipment.equip_item(id)
	check(Gear.set_counts(game.equipment.equipped).s1 >= 2 and game.equipment.bonuses().speed >= 28, "异变防具继续计入原套装档位")
	game.equipment.open()
	game.equipment.selected = "w05-bone-halberd@mutated"
	game.equipment._refresh_detail()
	await capture("enhanced_equipment")
	game.equipment.close()
	game.open_journal()
	game.book.select_page(3)
	check(game.journal_text.text.contains("异变宝箱") and game.journal_text.text.contains("60%"), "B行囊展示宝箱状态与守卫掉率")
	game.journal.hide()
	game.tools.atlas.open(game.region)
	var text := ""
	for child in game.tools.atlas.detail.get_children():
		if child is Label:
			text += child.text
	check(text.contains("宝箱") and text.contains("30%"), "M地图展示宝箱剩余和强化说明")
	await capture("atlas")
	game.tools.atlas.close()
	# Unopened chests are optional; active guards prevent premature completion.
	await open_fudi(true)
	check(Rules.MUTATION_CHANCE == 0.35 and Rules.TRIAL_MUTATION_CHANCE == 0.60, "险境试炼将异变箱概率从35%提升至60%")
	game.inventory.wood = 1
	game.inventory.wakeleaf = 1
	for box_index in [1, 0]:
		var box: Dictionary = chests.regions.grove[box_index]
		game.player_foot = box.position
		count = game.states.grove.pickups.size()
		force_chest_weapon(false)
		key(KEY_E)
		chests.interact(box)
		var item: String = game.states.grove.pickups[count].item
		check(game.states.grove.pickups.size() == count + 5 and game.states.grove.pickups[-1].item == "crystal", "试炼普通箱仅额外掉落1灵晶，不能重复领取")
		if box_index == 0:
			check(item == "w05-bone-halberd", "仅持木料、醒神叶等材料时，灶街首箱保底骨枝长戟")
		else:
			check(Gear.slot(item) != "weapon", "零武器时灶街第二箱仍可随机掉落防具")
	chests._add_chest("grove", true)
	var encounter: Dictionary = chests.regions.grove[-1]
	game.player_foot = encounter.position
	chests.interact(encounter)
	for id: String in Maps.IDS:
		game.states[id].enemies.clear()
	for boss: Dictionary in game.get_node("Bosses").bosses.values():
		boss.hp = 0
	game._remove_dead()
	check(not game.finished and chests.remaining() == 5, "场景敌人清空仍须处理已触发的守箱战")
	var sentry: Dictionary = encounter.mobs[0]
	var leader: Dictionary = encounter.boss
	var leader_spawn: Vector2 = leader.position
	sentry.hp -= 10
	sentry.position = encounter.position
	game._apply_enemy_damage(leader, ceili(leader.max_hp * 0.5))
	check(not leader.get("enraged", false) and leader.max_hp == ceili(Bosses.DEFINITIONS[leader.art].hp * 0.60), "试炼守箱首领保持原削弱血量，半血不转阶段")
	leader.position = encounter.position
	leader.skill_index = 2
	encounter.warning = 0.0
	encounter.mobs[1].hp = 0
	game._remove_dead()
	var drops: int = game.states.grove.pickups.size()
	game.health = 0
	game._end_round(false)
	game.recover_from_defeat()
	check(leader.hp == leader.max_hp and leader.position == leader_spawn and leader.skill_index == 0, "重整时守箱首领满血回到初始位置并重置招式")
	check(sentry.hp == sentry.max_hp and sentry.position == sentry.home and encounter.warning > 0, "重整时存活守卫归位并恢复预警")
	check(chests.remaining() == 4 and encounter.mobs[1].paid and game.states.grove.pickups.size() == drops, "已击败守卫不复活且保留原掉落")
	for guard: Dictionary in chests.targets("grove"):
		guard.hp = 0
	force_boss_roll(false)
	game._remove_dead()
	game._remove_dead()
	var guardian_drops := enhanced_drops("grove")
	check(guardian_drops.size() == 1 and guardian_drops[0].item == "crystal", "试炼守箱首领未出异变装备也额外掉落1灵晶，仅结算一次")
	check(game.finished and game.round_cleared and encounter.state == "cleared", "已触发守卫清空后正常结算，未开箱不阻碍胜利")
	game.resume_exploration()
	game.player_foot = encounter.position
	count = game.states.grove.pickups.size()
	chests.interact(encounter)
	check(game.states.grove.pickups.size() == count + 5 and game.states.grove.pickups[-1].item == "crystal", "试炼异变箱另有1灵晶奖励")
	check(encounter.state == "opened", "胜后继续探索可领取已解锁宝箱")
	chests.reset_region_active("grove")
	check(encounter.state == "opened" and encounter.rewarded and chests.remaining() == 0, "重整保留已领取的宝箱")
	await open_fudi()
	check(game._inventory_total() == 0 and game.equipment.equipped.is_empty() and chests.remaining() == 0, "重开清空奖励、异变装备与战斗")
	check(FileAccess.get_file_as_string(data.SAVE_PATH) == saved, "全流程不修改灵伴隔离存档")
	print("CHESTS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.25).timeout
	quit(0 if failures == 0 else 1)
