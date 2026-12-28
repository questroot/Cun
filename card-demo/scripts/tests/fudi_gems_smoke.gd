extends "res://scripts/tests/fudi_progress_smoke.gd"

const Gems = preload("res://scripts/scenes/fudi_gems.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const Harvest = preload("res://scripts/scenes/fudi_harvest.gd")
var gems: Gems

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	gems = game.equipment.gems
	await check_mining()
	check_cut()
	check_slots()
	check_save()
	check_combat()
	check_arena()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

# Pick repeatable loot rolls on both sides of the 30% threshold.
func next_roll(drop: bool) -> void:
	game.loot_rng.seed = 173
	while true:
		var state: int = game.loot_rng.state
		if (game.loot_rng.randf() < 0.30) == drop:
			game.loot_rng.state = state
			return

func check_mining() -> void:
	var point: Vector2 = Harvest.SITES.grove.ore[0]
	game.player_foot = point - Vector2(92, 0)
	game.facing = Vector2.RIGHT
	next_roll(true)
	var state: int = game.loot_rng.state
	await tap(KEY_J)
	check(gems.rough == 0 and game.loot_rng.state == state, "未破碎不抽原石")
	game.cooldowns.j = 0
	await tap(KEY_J)
	check(gems.rough == 1 and game.inventory.ore == 0, "攻击击碎矿脉，原石入袋，玄铁留在地上")
	check(game.rewards.pending.back().title == "原石 ×1", "原石显示拾取提示")
	check(game.persistence.save_now(), "碎矿后写盘")
	game.persistence.apply(game.persistence.read_save())
	var loose: Dictionary = game.states.grove.pickups.filter(func(p): return p.position == point)[0]
	next_roll(true)
	game.harvest.hit(game, loose, 99, Vector2.RIGHT)
	game.player_foot = point
	game._collect_nearby()
	check(gems.rough == 1 and game.inventory.ore == 1, "读档后散矿不可重复结算原石，普通矿仍可拾取")
	for row in [["grove", "crystal"], ["ruins", "memory_sand"], ["refuge", "spirit_stone"]]:
		game.enter_region(row[0])
		game.player_foot = Harvest.SITES[row[0]][row[1]][0]
		var before := gems.rough
		next_roll(true)
		await tap(KEY_E)
		check(gems.rough == before + 1 and game.inventory[row[1]] == 1, "E 采集保留矿物并额外获得原石 " + row[1])
	game.enter_region("grove")
	game.player_foot = Harvest.SITES.grove.ore[1]
	next_roll(false)
	await tap(KEY_E)
	check(game.inventory.ore == 2 and gems.rough == 4, "未命中概率仍可开采普通矿物")
	game.player_foot = Harvest.SITES.grove.wood[4]
	next_roll(true)
	await tap(KEY_E)
	check(game.inventory.wood == 1 and gems.rough == 4, "伐木不掉原石")

func check_cut() -> void:
	var sample := Gems.new()
	check(sample.cut().is_empty() and sample.bag.is_empty(), "无原石不能切割")
	seed(131)
	sample.rough = 10000
	for i in 10000: sample.cut()
	check(sample.rough == 0 and sample.bag.values().reduce(func(a, b): return a + b) == 10000, "每份原石只产出一枚宝石")
	for id: String in Gems.TYPES:
		var chance := 26 if id in ["ruby", "jade", "wind"] else 11
		check(absf(sample.bag[id] / 100.0 - chance) < 1.5, "固定种子切割比例 " + id)

func check_slots() -> void:
	var gear = game.equipment
	gems.bag = {"ruby": 2, "jade": 1, "wind": 1, "tide": 2, "ember": 2}
	check(not gems.socket("weapon", "ruby", gear.equipped), "空部位不能镶嵌")
	for id: String in ["w02-ruinsplitter", "s2-top", "s3-legs", "s1-boots", "s1-ring", "s1-necklace"]:
		game.inventory[id] = 1
		gear.equip_item(id)
	check(not gems.socket("ring", "ruby", gear.equipped) and not gems.socket("necklace", "ruby", gear.equipped), "饰品无孔")
	var base := Gear.loadout_stats(gear.equipped)
	for i in 4:
		check(gems.socket(Gems.SLOTS[i], ["ruby", "ruby", "jade", "wind"][i], gear.equipped), "镶嵌 " + Gems.SLOTS[i])
	var stats: Dictionary = gear.bonuses()
	check(stats.attack == base.attack + 6 and stats.defense == base.defense + 2 and stats.speed == base.speed + 10, "同名普通石可叠加，保留装备和套装属性")
	check(not gems.socket("legs", "ruby", gear.equipped) and gems.sockets.legs == "jade", "缺石时保留原镶嵌")
	gear.unequip_slot("top")
	check(gear.bonuses().attack == Gear.loadout_stats(gear.equipped).attack + 3, "卸下装备后对应宝石失效")
	game.inventory["s1-top"] = 1
	gear.equip_item("s1-top")
	check(gear.bonuses().attack == Gear.loadout_stats(gear.equipped).attack + 6, "换装继承原孔")
	gear.unequip_slot("top")
	check(gems.unsocket("top") and not gems.unsocket("top") and gems.bag.ruby == 1, "空部位也能取回宝石且不能重复领取")
	gear.equip_item("s2-top")

func check_save() -> void:
	var expected := gems.capture()
	check(game.persistence.save_now(), "宝石袋与镶嵌写盘")
	gems.unsocket("weapon")
	gems.cut()
	var data: Dictionary = game.persistence.read_save()
	game.persistence.apply(data)
	check(gems.capture() == expected, "原石、余量和镶嵌按存档恢复")
	var legacy := data.duplicate(true)
	legacy.erase("gems")
	var decoded: Dictionary = game.persistence.decode_snapshot({"version": 6, "data": Save.encode(legacy)})
	game.persistence.apply(decoded)
	check(gems.rough == 0 and gems.bag.is_empty() and gems.sockets.is_empty(), "无宝石字段的 v6 存档默认空袋")
	game.persistence.apply(data)
	for pair in [["rough", -1], ["rough", 1.5], ["bag", {"glass": 1}], ["bag", {"jade": -1}], ["sockets", {"ring": "jade"}], ["sockets", {"weapon": "fake"}]]:
		data.gems = expected.duplicate(true)
		data.gems[pair[0]] = pair[1]
		check(not game.persistence.valid(data), "拒绝异常宝石存档 " + str(pair))

func check_combat() -> void:
	var gear = game.equipment
	game.boss_room.enter("H02")
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	boss.position = game.player_foot + Vector2.RIGHT * 110
	var base := Gear.loadout_stats(gear.equipped)
	var hp: int = boss.hp
	game._damage(boss, 10)
	check(hp - boss.hp == 10 + base.attack + 3, "赤焰石进入实战伤害")
	check(game.incoming_damage(30) == Armor.armor_damage(30, base.defense + 2), "青岚玉进入实战减伤")
	for slot: String in Gems.SLOTS:
		gems.socket(slot, "tide" if slot in ["weapon", "top"] else "ember", gear.equipped)
	check(gems.bag == {"ruby": 2, "jade": 1, "wind": 1}, "替换返还旧宝石")
	game.mana = 25
	game.facing = Vector2.RIGHT
	for i in 3:
		game.cooldowns.j = 0.0
		game.attack("j")
		check(game.mana == (37 if i == 2 else 25), "两枚回潮珠只在第三刀额外回蓝 4 · 第%d刀" % (i + 1))
	game.hurt_timer = 0.0
	game.health = 81
	game._dodge()
	game.take_enemy_hit(10)
	game.take_enemy_hit(10)
	check(game.health == 85, "两枚烬心石在一次闪避内仅回复 4 生命")
	game.boss_room.leave()

func check_arena() -> void:
	game.get_node("Bosses").bosses.H02.hp = 0
	game.player_foot = game.arena.MONUMENT
	game.arena.open()
	game.arena.start("H02")
	var fight = game.arena.match_game
	check(fight.equipment.gems.sockets == gems.sockets, "演武沿用镶嵌")
	fight.equipment.gems.unsocket("weapon")
	check(gems.sockets.weapon == "tide", "演武的镶嵌状态与探索独立")
	game.arena.finish(false)
