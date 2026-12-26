extends "res://scripts/tests/fudi_progress_smoke.gd"

const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")

func inspect_outfit(id: String) -> void:
	var gear = game.equipment
	for item: String in Loot.SETS[id]:
		game.inventory[item] = 1
		check(gear.equip_item(item), "独立穿戴 " + item)
	for actor: Hero in [game.model, game.interiors.hero, game.interiors.reflection, gear.equipped_portrait]:
		var dyes: PackedColorArray = actor.reward_material.get_shader_parameter("dyes")
		check(actor.mantle.visible and actor.mantle.frame_coords.y == Hero.MANTLES.find(id)
			and actor.material == actor.reward_material and dyes[0] == Color(Hero.DYES[id][0])
			and dyes[4] == Color(Hero.DYES[id][4]), "换装同步到地图、室内、倒影和装备栏 " + id)
	game.world_canvas.queue_redraw()
	await capture("gear_" + id)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var old: Dictionary = game.persistence.capture()
	for item: String in Loot.ITEMS:
		if item.begins_with("s4-") or item.begins_with("s5-"): old.inventory.erase(item)
	old.bosses.erase("H07")
	old.bosses.erase("H08")
	old.hard_mode = true
	old.cleared = true
	var legacy: Dictionary = game.persistence.decode_snapshot({"version":5, "data":Save.encode(old)})
	check(legacy.cleared and legacy.bosses.H07.hp == 5438 and legacy.bosses.H08.hp == 5000, "旧试炼档保留通关状态，按难度补两位首领")
	game.persistence.apply(legacy)
	check(game.inventory["s4-top"] == 0 and game.inventory["s5-ring@mutated"] == 0, "旧背包新部位从 0 开始")
	var hero: Hero = game.model
	var gear = game.equipment
	game.player_foot = Vector2(1220, 1670)
	game.model.position = game.player_foot
	game._update_camera()
	check(hero.texture == Hero.TRAVELER and not hero.mantle.visible and hero.material == null, "空手常服不带任何套装")
	check(hero.REGALIA.get_size() == Vector2(2880, 480), "五套贴肩披风，五个转面各六帧")
	await capture("gear_base")
	for id: String in Loot.SETS:
		await inspect_outfit(id)
		if id == "s4":
			check(gear.bonuses().defense == 14 and gear.effects.cooldown_scale() == 0.88 and gear.effects.set_damage("k") == 10 and gear.effects.set_damage("j") == 0, "覆潮双件防御、四件冷却与五件远程加成")
		if id == "s5":
			check(gear.bonuses().speed == 33 and gear.bonuses().attack == 16 and gear.effects.set_damage("u") == 10 and gear.effects.set_damage("o") == 0, "蚀月双件移速、四件攻击与五件近战加成")
			gear.open()
			await capture("gear_panel")
			gear.close()
	for sector in 8:
		hero.update_movement(Vector2.RIGHT.rotated(sector * TAU / 8), 0.1)
		check(hero.mantle.show_behind_parent == (sector < 5) and hero.mantle.flip_h == (sector in [3, 4, 5]), "披风随朝向切换遮挡 " + str(sector))
		if sector in [0, 5, 6]: await capture("cape_" + str(sector))
	hero.update_movement(Vector2.ZERO, 0.0)
	var weapon := "w03-prism-saber"
	game.inventory[weapon] = 1
	gear.equip_item(weapon)
	hero.strike("j", Vector2.RIGHT, 0)
	hero.update_movement(Vector2.ZERO, 0.045)
	var slash: int = hero.frame
	hero.set_reward_progress(0.37)
	var fusion: String = gear.fusion.register_item("s4-top@mutated", 3)
	game.inventory[fusion] = 1
	gear.equip_item(fusion)
	gear.equip_item("s2-boots")
	hero.set_reward_progress(1.0)
	check(hero.frame == slash and hero.mantle.frame_coords.y == 0 and hero.material != null and gear.effects.count("s4") == 1, "出招中替换异变融合护甲，流光结束仍显示混搭")
	await capture("gear_strike")
	hero.reset_strike()
	check(game.persistence.save_now(), "写入混搭")
	await open_game()
	hero = game.model
	gear = game.equipment
	check(gear.equipped.top == fusion and gear.equipped.boots == "s2-boots" and gear.effects.weapon() == weapon and hero.mantle.visible and hero.mantle.frame_coords.y == 0, "重新载入恢复外观与属性")
	await capture("gear_mix")
	for slot: String in Gear.SLOTS: gear.unequip_slot(slot)
	check(hero.material == null and not hero.mantle.visible and hero.texture == Hero.TRAVELER, "全部卸下还原常服")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	await create_timer(0.15).timeout
	quit(1 if failures else 0)
