extends "res://scripts/tests/fudi_progress_smoke.gd"

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	await open_game()
	var ally = game.companion
	var storage = game.persistence
	var fresh: Dictionary = storage.capture()
	for id: Variant in ["cat", "ye-ting", "luo-zhu", "cen-chi", "bad", 1]:
		var bad := fresh.duplicate(true)
		bad.companion = id
		check(not storage.valid(bad), "拒绝未解锁或非法伙伴 " + str(id))
	await tap(KEY_E)
	check(game.dialogue.visible and ally.buttons.cat.disabled, "休息点展示未解锁伙伴")
	game.field_events.state.beacon = 16
	for id: String in ["ye-ting", "luo-zhu", "cen-chi"]: game.npcs.tasks[id] = "complete"
	ally.refresh()
	await click(ally.buttons.cat)
	check(ally.active == "cat" and storage.valid(storage.capture()), "橘猫由归航转镜解锁")
	check(ally.description.is_visible_in_tree() and "96" in ally.description.text, "休息点显示当前同行效果")
	await capture("companion")
	await tap(KEY_ESCAPE)
	var foot: Vector2 = game.player_foot
	var wood: int = game.inventory.wood
	game.states.grove.pickups.append({"item": "wood", "position": foot + Vector2(90, 0)})
	game._collect_nearby()
	check(game.inventory.wood == wood + 1, "橘猫拾取 90 像素外物资")
	game.pots.targets.append({"position": foot + Vector2(100, 0), "pot_bit": 1, "hp": 1})
	ally.tick(0.1)
	check(ally.last_find != Vector2.INF and ally.cat.foot != foot, "橘猫奔向视野内陶罐")
	game.pots.targets.pop_back()
	var visible := []
	ally.describe(visible)
	check(visible.size() == 1, "仅报告可见同行")
	ally.cat.foot = Vector2(-999, -999)
	visible.clear()
	ally.describe(visible)
	check(visible.is_empty(), "屏外伙伴不暴露")
	await tap(KEY_E)
	await click(ally.buttons["ye-ting"])
	await tap(KEY_ESCAPE)
	var guard: Dictionary = game.states.grove.enemies[0]
	guard.position = foot + Vector2(90, 0)
	game.menu.show()
	ally.tick(25)
	check(ally.flower == Vector2.INF, "暂停不出药花")
	game.menu.hide()
	ally.tick(25)
	check(ally.flower != Vector2.INF and ally.active == "ye-ting", "战斗 25 秒出药花，替换上一名伙伴")
	game.health = 70
	game.mailbox.burn_left = 4
	game.player_foot = ally.flower
	ally.tick(0.1)
	check(game.health == 88 and game.mailbox.burn_left == 0 and ally.flower == Vector2.INF, "拾花恢复生命并解除灼烧")
	game.player_foot = foot
	await tap(KEY_E)
	await click(ally.buttons["luo-zhu"])
	await tap(KEY_ESCAPE)
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	var hp: int = boss.hp
	var poise: int = boss.poise
	ally.hammer(boss)
	check(boss.hp == hp - 24 and boss.poise == poise - 20, "飞锤命中且额外削韧")
	await tap(KEY_E)
	await click(ally.buttons["cen-chi"])
	check(game.fog.radius == 24, "岑尺扩大野外视野")
	await tap(KEY_ESCAPE)
	game.enter_region("post")
	check(ally.cat.foot == game.player_foot and ally.active == "cen-chi", "切图同行伙伴归位")
	await tap(KEY_E)
	await click(ally.buttons["cen-chi"])
	check(ally.active == "" and game.fog.radius == 19, "伙伴离队恢复视野")
	await click(ally.buttons["ye-ting"])
	await tap(KEY_ESCAPE)
	check(not ally.description.visible, "离开休息点隐藏同行提示")
	game.world_events._new_elite("post", game.player_foot + Vector2(140, 0), "thunder")
	game._damage(game.world_events.elite, 1)
	game.hurt_timer = 0
	game.health = 1
	ally.flower = game.player_foot
	game._process(1.0)
	check(game.finished and game.health == 0 and game.injuries == 1, "雷纹致命时先判定重伤，药花不会同帧复活")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
