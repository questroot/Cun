extends "res://scripts/tests/fudi_progress_smoke.gd"

const Gear = preload("res://scripts/scenes/equipment_catalog.gd")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var hero = game.model
	var gear = game.equipment
	var idle: Texture2D = hero.texture
	var samples: Array[PackedByteArray] = []
	for item: String in Gear.WEAPONS:
		hero.reset_strike()
		game.inventory[item] = 1
		check(gear.equip_item(item), "装备 " + item)
		var sheet: Texture2D = hero.weapon_art
		check(hero.texture == sheet and sheet.resource_path.ends_with(item + ".png") and hero.frame == 0, "待机图切换 " + item)
		check(gear.equipped_portrait.texture == sheet and game.interiors.hero.texture == sheet and game.interiors.reflection.texture == sheet, "装备页、室内与镜像一致")
		var valid := true
		for sector in 8:
			var direction := Vector2.RIGHT.rotated(sector * TAU / 8)
			hero.reset_strike()
			for step in 8:
				var travel: float = hero.step_distance * (0.5 if step == 0 else 1.0)
				hero.update_movement(direction * travel, travel / 260.0)
				var index := 7 - step if sector in [3, 4, 5] else step
				valid = valid and hero.texture == sheet and hero.frame == 1 + sector * 8 + index
			for attack in 5:
				var kind: String = ["j", "j", "j", "l", "u"][attack]
				hero.strike(kind, direction, attack)
				var previous := 0.0
				for step in 6:
					var end: float = hero.FRAME_ENDS[kind][step]
					hero.update_movement(Vector2.ZERO, end - previous - (0.01 if step == 0 else 0.0))
					valid = valid and hero.texture == sheet and hero.frame == 65 + attack * 48 + sector * 6 + step
					previous = end
				hero.update_movement(Vector2.ZERO, 0.02)
				if sector == 2:
					valid = valid and hero.frame == 0 and hero.texture == sheet
				else:
					valid = valid and hero.frame == sector and hero.texture == hero.motion_art
		check(valid, "八向全步态与五组近战逐帧 " + item)
		for kind: String in ["i","k","o"]:
			hero.strike(kind, Vector2.LEFT, 0)
			check(hero.texture == hero.ATTACK_ART, "弓和施法保留专属动作 " + kind)
			hero.update_movement(Vector2.ZERO, 1.0)
		hero.reset_strike()
		if DisplayServer.get_name() != "headless":
			await capture("weapon_" + item)
			var centre: Vector2 = game.world_to_screen(game.player_foot)
			var shot := root.get_texture().get_image().get_region(Rect2i(centre - Vector2(48,112), Vector2(32,42)))
			check(not samples.has(shot.get_data()) and sheet.get_image().get_pixel(0,0).a == 0.0, "手持区实机外观变化且图集透明 " + item)
			samples.append(shot.get_data())
	hero.set_reward_progress(0.35)
	hero.strike("u", Vector2.RIGHT, 0)
	hero.update_movement(Vector2.ZERO, 0.10)
	var current: int = hero.frame
	var rare := "w03-prism-saber@mutated"
	game.inventory[rare] = 1
	gear.equip_item(rare)
	check(hero.frame == current and hero.texture.resource_path.ends_with("w03-prism-saber.png") and hero.material == hero.reward_material, "连招中切异变武器保留动作和流光")
	hero.update_movement(Vector2.ZERO, 1.0)
	game.enter_region("post")
	check(hero.texture == hero.weapon_art and hero.frame == 0 and hero.material == null, "换图保留武器并清除流光")
	game.inventory.ore = 1
	gear.open()
	var result: Dictionary = gear.fusion.fuse(rare, 1, "ore")
	check(result.ok and gear.effects.weapon() == "w03-prism-saber", "融合继承原武器")
	gear.close()
	check(game.persistence.save_now(), "保存当前武器")
	await open_game()
	hero = game.model
	gear = game.equipment
	check(hero.texture.resource_path.ends_with("w03-prism-saber.png") and gear.equipped.weapon == result.item, "独立存档重开恢复异变融合武器")
	check(gear.unequip_slot("weapon") and hero.texture == idle and game.interiors.hero.texture == idle and gear.equipped_portrait.texture == idle, "卸下还原空手常服")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	current_scene.free()
	current_scene = null
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
