extends "res://scripts/tests/fudi_progress_smoke.gd"

const ORIGIN := Vector2(2300, 900)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	ProjectSettings.set_setting("fudi/persistence_enabled", false)
	await open_game()
	game.enter_region("kilnwood")
	game.states.kilnwood.enemies.clear()
	game.player_foot = ORIGIN
	game.model.position = ORIGIN
	game._update_camera()
	await check_icons()
	check_cleanup()
	await close_game()
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check_icons() -> void:
	var supplies = game.supplies
	var status: Label = supplies.status
	for key: String in supplies.AILMENTS:
		game.hurt_timer = 0
		check(game.take_enemy_hit(1, key) == 1, "受击附加 " + key)
	game._refresh_ui()
	for key: String in supplies.AILMENTS:
		var symbol: Array = supplies.AILMENTS[key]
		var badge: TextureRect = supplies.icons[symbol[0]]
		check(badge.visible and badge.texture.atlas == supplies.STATUS_ICONS and badge.texture.region.position.x == symbol[0] * 24 and status.text.contains(symbol[1] + " 1.0s"), "图标和剩余时间 " + key)
	game.menu.show()
	game._process(2)
	game.menu.hide()
	check(status.text.contains("灼烧 1.0s"), "暂停时计时停止")
	game._process(0.4)
	check(status.text.contains("中毒 0.6s"), "剩余不足一秒时按十分之一秒显示")
	game.show_player_ailment("status-stun", 0.2)
	game.show_player_ailment("status-burn", 2.0)
	game.gate_boost_left = 12.0
	game.charms.shield = 30
	supplies.buffs = {"edge_balm": {"left": 42}, "focus_incense": {"left": 36}, "moss_powder": {"left": 52, "points": 24}}
	game.buildings.active = {"buff": {"effect": "vigor", "left": 57}, "debuff": {"effect": "fatigue", "left": 44}}
	game.companion.active = "cat"
	game._refresh_ui()
	game.buildings.refresh()
	await frames()
	check(status.text.contains("眩晕 0.6s") and status.text.contains("灼烧 2.0s"), "刷新同种状态保留较长的持续时间")
	check(status.text.contains("轻身 12s") and status.text.contains("热汤盾30") and status.text.contains("44s"), "增益与异常共存")
	check(status.get_rect().end.x < 350 and not status.get_rect().intersects(game.hud.companion_badge.get_rect()) and not status.get_rect().intersects(game.buildings.banner.get_parent().get_rect()), "同行、状态和建筑文字分行，避开右侧提示")
	check(supplies.icons.size() == 11, "七个增益位和四个异常位")
	for icon: TextureRect in supplies.icons:
		check(icon.visible and status.get_global_rect().encloses(icon.get_global_rect()), "图标在面板范围内 " + str(icon.get_index()))
	var enemy: Dictionary = game.Guards.create(ORIGIN + Vector2(150, 0), "melee")
	enemy.hp -= 1
	game.states.kilnwood.enemies.append(enemy)
	var fx = game.equipment.effects
	fx._ignite(enemy)
	fx._impair(enemy, "gear_slow_until", 2.0)
	fx._impair(enemy, "shock_until", 0.8)
	game.world_canvas.queue_redraw()
	check(fx._ailment_visible(enemy) and fx.enemy_speed_scale(enemy) < 1 and fx.paralyzed(enemy), "视野内显示敌人的真实灼烧、减速和感电")
	await capture("status_icons")
	enemy.hp = 0
	check(not fx._ailment_visible(enemy), "已死亡的敌人不显示图标")
	enemy.hp = 30
	var tile := Vector2i((enemy.position / game.fog.cell).floor())
	game.fog.mask.set_pixelv(tile, Color.GREEN)
	check(not fx._ailment_visible(enemy), "只探索过但不可见的敌人隐藏图标")
	game.fog.mask.set_pixelv(tile, Color.YELLOW)
	fx.tick(3.1)
	check(fx.burns.is_empty() and fx.impaired.is_empty(), "敌人状态到期移除")
	game.states.kilnwood.enemies.clear()
	game.companion.active = ""
	game.gate_boost_left = 0
	game.charms.shield = 0
	game.buildings.active.clear()
	supplies.buffs.clear()

func check_cleanup() -> void:
	var status: Label = game.supplies.status
	game._process(0.6)
	check(status.visible and status.text.strip_edges() == "灼烧 1.4s", "到期后仅保留尚未消失的图标")
	game.equipment._toggle_charm("kilnwood")
	check(not status.visible and status.text.is_empty() and game.player_ailments.is_empty(), "佩戴阻燃印当场解除灼烧")
	game.show_player_ailment("status-burn", 2)
	game._refresh_ui()
	check(not status.visible, "免疫灼烧时不出现图标")
	game.equipment._toggle_charm("kilnwood")
	game.player_foot = Maps.MAPS.kilnwood.spawn * Maps.MAPS.kilnwood.size
	game.show_player_ailment("status-poison", 3)
	game._refresh_ui()
	check(status.visible and game.focus.kind == "rest", "抵达休息点")
	game.interact()
	check(game.dialogue.visible and not status.visible and game.player_ailments.is_empty(), "休息清除异常")
	game.dialogue.hide()
	game.show_player_ailment("status-freeze", 3)
	game._refresh_ui()
	game.enter_region("quarry")
	check(not status.visible and game.player_ailments.is_empty(), "换图清除异常")
	game.player_foot = Vector2(1210, 1300)
	game.show_player_ailment("status-stun", 3)
	game._refresh_ui()
	var previous: Vector2 = game.player_foot
	game.player_foot = Vector2(1150, 1300)
	game.disengage_on_town_entry(previous)
	check(not status.visible and game.player_ailments.is_empty(), "入城即时清除异常")
