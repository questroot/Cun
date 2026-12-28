extends "res://scripts/tests/fudi_progress_smoke.gd"
var origin := Vector2.ZERO

func capture(label: String) -> void:
	game.model.position = game.player_foot
	game._update_camera()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	await super.capture(label)

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Refinements-"):
		quit(2)
		return
	await frames()
	root.content_scale_size = Vector2i(1280, 720)
	var spirit_path: String = root.get_node("DataManager").SAVE_PATH
	root.get_node("DataManager").write_save()
	var before := FileAccess.get_file_as_string(spirit_path)
	await open_game()
	if "--verify-relaunch" in OS.get_cmdline_user_args():
		check(game.hints_seen == 15 and not game.gear_hint, "四条引导完成记录跨进程保留")
		check(not game.mouse_combat and not game.smooth_graphics, "新会话默认标准画面和键盘出招")
		check(game.book.tracked == "stove" and game.inventory.field_bandage == 1, "新进程恢复追踪任务和使用后剩余的补给")
		check(game.states.refuge.enemies[0].behavior == "charger" and game.states.refuge.enemies[0].guard_phase == "idle" and game.guards.shots.is_empty(), "保存守卫角色，读档取消旧攻击与飞弹")
		check(game.states.grove.rested, "修补后再次使用的休息次数被保存")
		check(is_equal_approx(game.mana, 26.5) and game.inventory.wakeleaf_potion == 1, "新进程恢复法力和药水库存")
		var buffs: Dictionary = game.supplies.buffs
		check(buffs.moss_powder.left == 29 and buffs.moss_powder.points == 17 and buffs.focus_incense.left == 43 and buffs.edge_balm.left == 44, "跨进程只恢复剩余药效、护盾点数和时间")
		check(game.inventory.spirit_talisman == 0 and game.health == 45, "替身符消耗和保命结果同时存档")
		game.supplies.tick(29.0)
		check(game.incoming_damage(10) == 10 and game.supplies.multiplier("attack") == 1.2, "药盾按时消失，其他秘药仍生效")
		check(game.supplies.mana_bonus(15.0) == 56, "跨越到期时刻时只结算剩余14秒的凝神香")
		game.supplies.tick(15.0)
		check(game.supplies.buffs.is_empty() and game.supplies.multiplier("cooldown") == 1.0 and game.supplies.mana_bonus(1.0) == 0, "秘药到期恢复原数值")
	else:
		await check_controls()
		await check_guards()
		await check_enemy_feedback()
		await check_player_ailments()
		await check_book_and_supplies()
		await check_mana_supplies()
		await check_combat_supplies()
		await check_legacy_save()
	check(FileAccess.get_file_as_string(spirit_path) == before, "改进系统不修改灵伴存档")
	print("FUDI_REFINEMENTS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)

func mouse_at(point: Vector2, button: MouseButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
		await frames(2)

func check_controls() -> void:
	var point: Vector2 = game.world_to_screen(game.player_foot) + Vector2(150, -80)
	check(game.ARENA.has_point(point), "点击位置在地图内")
	await mouse_at(point, MOUSE_BUTTON_LEFT)
	await mouse_at(point, MOUSE_BUTTON_RIGHT)
	check(game.effects.is_empty() and game.dodge_age == game.DODGE_COOLDOWN, "默认鼠标不出招或闪避")
	await tap(KEY_ESCAPE)
	await click(game.graphics_button)
	await click(game.mouse_button)
	check(game.mouse_combat and game.smooth_graphics and game.menu.visible, "菜单可独立开启鼠标辅助和流畅档")
	await capture("control-menu")
	check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(game.menu_actions.get_parent().get_parent().get_global_rect()), "新增开关后探索菜单仍完整入屏")
	await mouse_at(point, MOUSE_BUTTON_LEFT)
	await mouse_at(point, MOUSE_BUTTON_RIGHT)
	check(game.effects.is_empty() and game.dodge_age == game.DODGE_COOLDOWN, "暂停时左右键不穿透菜单")
	await click(game.graphics_button)
	await tap(KEY_ESCAPE)
	await click(game.equipment.entry_button)
	check(game.equipment.is_open() and game.effects.is_empty(), "点击装备按钮只打开装备面板")
	await tap(KEY_ESCAPE)
	await mouse_at(point, MOUSE_BUTTON_LEFT)
	check(game.facing.is_equal_approx(Vector2(150, -80).normalized()) and game.cooldowns.j > 0 and game.slash_step == 0, "鼠标左键朝点击点起手斩击")
	game.cooldowns.j = 0.08
	var right := InputEventKey.new()
	right.physical_keycode = KEY_D
	right.pressed = true
	Input.parse_input_event(right)
	Input.flush_buffered_events()
	await mouse_at(game.world_to_screen(game.player_foot) + Vector2.LEFT * 140, MOUSE_BUTTON_LEFT)
	check(game.queued_skill == "j", "鼠标连击沿用斩击预输入")
	var start: Vector2 = game.player_foot
	game._process(0.1)
	check(game.slash_step == 1 and game.queued_skill == "", "预输入打出第二段")
	check(game.player_foot.x > start.x and game.effects.back().facing == Vector2.LEFT, "向右移动时，预输入仍朝左侧点击点出刀")
	await mouse_at(point, MOUSE_BUTTON_RIGHT)
	check(game.dodge_age == 0 and game.facing == Vector2.RIGHT, "右键按移动方向闪避")
	game.dodge_age = game.Hero.DODGE_DURATION - 0.06
	game.cooldowns.j = 0.05
	await mouse_at(game.world_to_screen(game.player_foot) + Vector2.UP * 100, MOUSE_BUTTON_LEFT)
	check(game.facing == Vector2.RIGHT and game.queued_skill == "j", "闪避末段预输入不改变位移方向")
	game._process(0.08)
	check(game.effects.back().facing == Vector2.UP, "闪避结束后按鼠标预输入的方向斩击")
	right.pressed = false
	Input.parse_input_event(right)
	Input.flush_buffered_events()
	game._tick_hints(0.1)
	check(game.tip.visible and game.tip.text.contains("看破反击"), "首次闪避提示反击")
	game._tick_hints(5.1)
	game._clear_combo()
	game._dodge()
	check(game.evade_hint_left == 0, "再次闪避不重复提示")
	await open_game()
	check(game.hints_seen == game.Hint.EQUIPMENT | game.Hint.EVADE, "开启装备面板和首次闪避会记入存档")
	game._tick_hints(0.1)
	check(game.tip.visible and game.tip.text.contains("按 V"), "首个武学点提示")
	await tap(KEY_V)
	await tap(KEY_ESCAPE)
	await tap(KEY_B)
	check(game.book.tabs.current_tab == 0 and game.book.repair_button.is_visible_in_tree(), "从武学按 Esc 退出后，B 直达物品页")
	await tap(KEY_B)
	game._tick_hints(0.1)
	check(not game.tip.visible and game.hints_seen & game.Hint.ARTS != 0, "看过武学后不再提示")
	game.enter_region("post")
	game._tick_hints(21.0)
	game.enter_region("grove")
	game._tick_hints(19.7)
	check(not game.tip.visible, "外区时间不计入灶街二十秒提示")
	game._tick_hints(0.2)
	check(game.tip.visible and game.tip.text.contains("旧灶台"), "灶台未交互满二十秒时指引方向")
	await capture("stove-hint")
	game.player_foot = Maps.site_position("grove", 0)
	await tap(KEY_E)
	await tap(KEY_ESCAPE)
	check(not game.tip.visible and game.hints_seen == 15, "与旧灶台交互后完成全部引导")
	await frames()
	var complete: Dictionary = game.persistence.capture()
	var first := complete.duplicate(true)
	first.hints_seen = 0
	game.persistence.apply(first)
	game.states.grove.pickups.append({"item": "s1-boots", "position": game.player_foot})
	game._collect_nearby()
	game._tick_hints(0.1)
	check(game.gear_hint, "首次拾取装备后提示装备按钮")
	await capture("gear-hint")
	await tap(KEY_C)
	check(not game.gear_hint and game.hints_seen == game.Hint.EQUIPMENT, "打开装备面板后停止脉冲")
	await tap(KEY_ESCAPE)
	game.persistence.apply(complete)
	game.persistence.save_now()
	await open_game()

func guard_fixture(kind: String, distance: float) -> Dictionary:
	var enemy: Dictionary = game.states.refuge.enemies[0]
	for other: Dictionary in game.states.refuge.enemies: other.position = origin + Vector2(900, 0)
	enemy.position = origin
	enemy.behavior = kind
	enemy.damage = 10
	enemy.speed = 76.0
	enemy.weather = "clear"
	game.Guards.reset(enemy)
	enemy.guard_left = 0.0
	game.player_foot = origin + Vector2(distance, 0)
	game.health = 100
	game.hurt_timer = 0
	game.guards.shots.clear()
	game.guards.shot_impacts.clear()
	game._update_camera()
	return enemy

func check_guards() -> void:
	game.enter_region("refuge")
	origin = Vector2(1800, 1200)
	game.player_foot = origin
	check(not game.in_safe_zone() and game.move_world(origin, Vector2.RIGHT * 400).distance_to(origin + Vector2.RIGHT * 400) < 1, "救援营野外存在无遮挡测试走廊")
	var kinds := {}
	for enemy: Dictionary in game.states.refuge.enemies: kinds[enemy.behavior] = true
	check(kinds.has_all(["melee", "ranged", "charger", "thorn"]), "归航救援营混编三类守卫和荆棘花妖")
	check(game.EnemyFeedback.GUARD_SHEET.get_size() == Vector2(64 * 28, 52 * 4), "守卫图集含三类石灵和异变守卫各28帧")
	var enemy := guard_fixture("melee", 240)
	check(game.Guards.pose(enemy, 0) < 6, "尚未移动时守卫待机")
	game.guards.tick(0.1)
	check(game.Guards.pose(enemy, 0) == 7, "守卫按追击的实际步距换帧")
	enemy = guard_fixture("melee", 60)
	game.guards.tick(0.01)
	check(game.Guards.pose(enemy, 0) == 14, "蓄力开始时抬拳")
	check(enemy.guard_phase == "windup" and game.health == 100, "贴近不再直接扣血，近战先完整蓄力")
	check(not game.guards.play_visible().is_empty(), "公开观察只返回实际绘制的攻击预警")
	var camera: Vector2 = game.camera_origin
	game.camera_origin = Vector2(9000, 9000)
	check(game.guards.play_visible().is_empty(), "屏外守卫预警不进入公开观察")
	game.camera_origin = camera
	await capture("melee-windup")
	var locked: Vector2 = enemy.guard_target
	game.player_foot += Vector2(0, 140)
	game.guards.tick(0.66)
	check(game.health == 100 and enemy.guard_target == locked, "离开锁定近战圈可闪避，蓄力不追踪位置")
	enemy = guard_fixture("melee", 60)
	game.guards.tick(0.01)
	game.guards.tick(0.66)
	check(game.health == 90 and enemy.guard_phase == "recover", "站在圈内只结算一次攻击并进入恢复")
	check(game.Guards.pose(enemy, 0) == 18, "落拳与近战伤害同帧")
	game.hurt_timer = 0
	game.guards.tick(0.1)
	check(game.health == 90, "攻击恢复期不会反复接触扣血")
	game.guards.tick(0.26)
	check(game.Guards.pose(enemy, 0) == 28, "落拳后收臂架拳")
	enemy = guard_fixture("melee", 60)
	game.guards.tick(0.01)
	var move := InputEventKey.new()
	move.physical_keycode = KEY_S
	move.pressed = true
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	for i in range(14): game._process(0.05)
	move = move.duplicate()
	move.pressed = false
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	check(game.health == 100 and game.player_foot.y > origin.y + 65, "真实S按键移动可在近战蓄力期间走出攻击圈")
	enemy = guard_fixture("ranged", 300)
	game.guards.tick(0.01)
	check(enemy.guard_phase == "windup", "投石守卫在远处停止追逐并预瞄")
	await capture("ranged-windup")
	game.guards.tick(0.66)
	check(game.guards.shots.size() == 1 and game.health == 100, "投石生成有飞行时间的实际弹体")
	check(game.Guards.pose(enemy, 0) == 18, "石块出手时切换投掷姿势")
	await capture("ranged-release")
	game.guards.tick(0.3)
	check(game.health == 90 and game.guards.shots.is_empty(), "飞石命中使用实际防御接口并销毁")
	var impact: Dictionary = game.guards.shot_impacts[0]
	check(impact.hit_player and Vector2(impact.position).distance_to(game.player_foot) <= game.Guards.SHOT_RADIUS, "碎石特效从真实接触点出现")
	await capture("ranged-impact")
	game.menu.show()
	game.guards.tick(0.3)
	check(impact.life == game.PixelVFX.LIFETIME, "菜单暂停碎石余光")
	game.menu.hide()
	game.guards.tick(0.06)
	check(game.Guards.pose(enemy, 0) == 28, "投石后弯身捡石")
	enemy = guard_fixture("ranged", 300)
	game.guards.release(enemy)
	var short_shot: Dictionary = game.guards.shots[0]
	short_shot.life = 0.02
	game.guards.tick(0.1)
	check(short_shot.position.distance_to(origin) <= 6.21 and game.guards.shots.is_empty(), "飞石最后一帧仅移动剩余寿命距离，不越出预警")
	enemy = guard_fixture("ranged", 300)
	game.guards.tick(0.01)
	game.player_foot += Vector2(0, 120)
	game.guards.tick(0.66)
	game.guards.tick(1.0)
	check(game.health == 100, "横移可躲开已锁定的投石方向")
	enemy = guard_fixture("charger", 180)
	game.guards.tick(0.01)
	check(enemy.guard_phase == "windup" and enemy.guard_left == 0.9, "冲锋提供0.9秒可见直道预警")
	await capture("charge-windup")
	game.guards.tick(0.91)
	game.guards.tick(0.12)
	check(game.Guards.pose(enemy, 0) == 20, "冲锋位移时四足守卫切换奔跑帧")
	await capture("charge-wake")
	game.guards.tick(0.24)
	check(game.health == 90 and enemy.position.x > origin.x + 170, "冲锋实际位移，扫过玩家时结算一次伤害")
	game.hurt_timer = 0
	game.guards.tick(0.1)
	check(game.health == 90, "一次冲锋不会重复命中")
	check(game.Guards.pose(enemy, 0) == 28, "冲锋结束四足滑停")
	await capture("charge-skid")
	enemy = guard_fixture("charger", 180)
	game.guards.tick(0.01)
	game.journal.show()
	var left: float = enemy.guard_left
	game.guards.tick(1)
	check(enemy.guard_left == left, "行囊打开暂停守卫预警")
	game.journal.hide()
	game.player_foot += Vector2(0, 140)
	game.guards.tick(0.91)
	game.guards.tick(0.36)
	check(game.health == 100, "侧移离开直道可躲冲锋")
	check(enemy.position.x <= origin.x + game.Guards.CHARGE_SPEED * game.Guards.CHARGE_TIME, "冲锋时间到期不会因最后一帧多走而超出预警距离")
	check_wall_collision()
	check_aim()
	enemy = guard_fixture("ranged", 300)
	game.guards.tick(0.01)
	game.guards.tick(0.66)
	enemy.hp = 0
	game.guards.tick(0.1)
	check(game.guards.shots.is_empty(), "击败投石者取消其未命中的飞石")
	enemy.hp = 60
	game.enter_region("post")
	check(game.guards.shots.is_empty() and game.guards.shot_impacts.is_empty(), "切图清除守卫弹体和撞击余光")
	game.enter_region("refuge")
	check(enemy.guard_phase == "idle" and enemy.guard_left >= 1, "回图取消旧攻击并保留反应时间")
	var bosses = game.get_node("Bosses")
	var boss: Dictionary = bosses.bosses.H02
	game.enter_region("grove")
	game.boss_room.enter("H02")
	game.player_foot = boss.home + Vector2(40, 0)
	boss.cooldown = 0
	bosses.tick(0.01)
	check(boss.windup > 0, "首领真实进入起手姿态")
	await capture("boss-windup")
	bosses.tick(boss.windup + 0.01)
	check(boss.attack_pose > 0, "首领结算技能时触发出招姿态")
	await capture("boss-strike")
	game._damage(boss, 1)
	check(boss.flash > 0, "首领受击姿态与真实受伤连接")
	await capture("boss-hurt")
	game.boss_room.leave()
	game.health = 100

func check_enemy_feedback() -> void:
	game.enter_region("refuge")
	game.player_foot = Vector2(1800, 2020)
	var enemy: Dictionary = game.Guards.create(game.player_foot + Vector2(80, 0), "melee")
	game.guards.recover(enemy)
	game.states.refuge.enemies[-1] = enemy
	var point: Vector2 = enemy.position
	game._damage(enemy, 1)
	var bursts: Array = game.enemy_feedback.bursts
	var blood: Array = game.enemy_feedback.splatters
	check(game.EnemyFeedback.BLOOD.get_size() == game.EnemyFeedback.BLOOD_CELL * Vector2(12, 10), "普通和重击溅血各有五组能左右镜像的十二帧动画")
	check(blood.size() == 1 and blood[0].foot == point and blood[0].row == 2 and blood[0].scale.x > 0, "守卫实际受伤从命中位置向右溅血")
	check(enemy.hp < 60 and enemy.flash > 0 and enemy.hit_direction == Vector2.RIGHT and enemy.position == point and not bursts[-1].fallen, "实际受伤触发方向性受击反馈，碰撞位置保持原位")
	await capture("guard-hit")
	game.journal.show()
	game._process(0.3)
	check(bursts.size() == 1 and bursts[0].age == 0.0, "行囊暂停受击火花")
	check(blood[0].age == 0.0, "行囊暂停空中血滴")
	game.journal.hide()
	game._process(0.09)
	await capture("guard-spray")
	game._process(0.22)
	check(bursts.is_empty() and enemy.position == point, "火花正常结束，守卫无击退位移")
	check(blood[0].age >= game.EnemyFeedback.BLOOD_FLIGHT and blood[0].foot == point, "火花消退后血点留在原地")
	game.equipment.effects.secondary_damage(enemy, 999, "测试追加伤害", Color.WHITE)
	game._remove_dead()
	check(not game.combat_targets().has(enemy) and bursts.size() == 1 and bursts[0].fallen, "追加伤害击杀后目标立即移除，原地保留阵亡特效")
	game._damage(enemy, 999)
	check(bursts.size() == 1, "死亡目标不会重复产生阵亡特效")
	check(blood.size() == 2 and blood[1].row == blood[0].row + 5, "致死追加伤害切换到重击溅血，死亡后重复攻击不再触发")
	check(blood[1].scale == blood[0].scale and blood[1].scale.y * game.WORLD_ZOOM == 2.0 and blood[1].height == blood[0].height, "重击保持命中高度和每格两屏幕像素")
	game.enemy_feedback.tick(0.15)
	await capture("guard-fallen")
	game._process(0.6)
	check(bursts.is_empty(), "阵亡特效播完自动清除")
	game._process(0.8)
	check(blood.is_empty(), "阵亡结束后地面血点仍会按时消退")
	var boss: Dictionary = game.get_node("Bosses").bosses.H02
	game.enter_region("grove")
	game.boss_room.enter("H02")
	game.player_foot = boss.position - Vector2(135, 0)
	game._damage(boss, 9999)
	check(blood.size() == 1 and blood[0].foot == boss.position, "首领受击也会溅血")
	game._remove_dead()
	check(not game.combat_targets().has(boss) and bursts.size() == 1 and bursts[0].fallen and bursts[0].boss, "地图首领阵亡特效与掉落同步触发")
	game.enemy_feedback.tick(0.20)
	await capture("boss-fallen")
	game.enter_region("post")
	check(bursts.is_empty(), "切图清除阵亡特效")
	check(blood.is_empty(), "切图清除飞溅与地面血点")
	for item: String in game.Loot.SETS.s3:
		game.equipment.equipped[game.equipment.Catalog.slot(item)] = item
	game.equipment.effects.shield_points = 18
	game.hurt_timer = 0.0
	check(game.take_enemy_hit(7) == 0 and blood.is_empty(), "镜潮完全吸收时主角不溅血")
	game.equipment.equipped.clear()
	game.equipment.effects.shield_points = 0
	game.enter_region("refuge")

func check_player_ailments() -> void:
	var ailments: Dictionary = game.player_ailments
	for weather: String in game.Guards.HIT_AILMENTS:
		var enemy := guard_fixture("melee", 60)
		enemy.weather = weather
		enemy.guard_target = game.player_foot
		game.guards.release(enemy)
		var key: String = game.Guards.HIT_AILMENTS[weather]
		check(game.health < 100 and ailments.has(key), "属性攻击造成伤害并附着对应特效 " + weather)
		if weather == "heat":
			await capture("player-burn")
		game.journal.show()
		game._process(0.5)
		check(ailments[key].age == 0.0, "暂停冻结角色异常特效 " + weather)
		game.journal.hide()
		game._process(1.0)
		check(ailments.is_empty(), "角色异常特效到期消失 " + weather)
	var thrower := guard_fixture("ranged", 150)
	thrower.weather = "storm"
	game.guards.release(thrower)
	thrower.weather = "clear"
	game.guards.tick(0.5)
	check(game.health < 100 and ailments.has("status-stun"), "飞石命中沿用出手时的雷属性")
	var blood: Array = game.enemy_feedback.splatters
	check(blood[-1].foot == game.player_foot and blood[-1].scale.x > 0, "主角按飞石来向受击溅血")
	var count := blood.size()
	game.take_enemy_hit(10, "status-freeze")
	check(blood.size() == count, "受伤保护期间不重复溅血")
	check(not ailments.has("status-freeze"), "受伤保护阻止异常伤害特效")
	game.enter_region("archive")
	check(ailments.is_empty(), "切图清除玩家异常特效")
	var bosses = game.get_node("Bosses")
	var frost_boss: Dictionary = bosses.bosses.H05
	game.boss_room.enter("H05")
	game.player_foot = frost_boss.position
	bosses.Skills.lock(frost_boss, game.player_foot)
	frost_boss.windup = 0.01
	game.hurt_timer = 0.0
	bosses.tick(0.02)
	check(ailments.has("status-freeze"), "霜典记录者的实际技能命中附着冰霜")
	game.enter_region("grove")
	game.health = 100

func check_wall_collision() -> void:
	var wall_start := Vector2.ZERO
	for y in range(100, 2800, 40):
		for x in range(1400, 4000, 20):
			var point := Vector2(x, y)
			if Maps.walkable("refuge", point, 30) and not Maps.walkable("refuge", point + Vector2(60, 0), 0) and Maps.walkable("refuge", point + Vector2(300, 0), 30):
				wall_start = point
				break
		if wall_start != Vector2.ZERO: break
	check(wall_start != Vector2.ZERO, "真实地图存在两侧可站立的墙体夹具")
	if wall_start == Vector2.ZERO: return
	var enemy := guard_fixture("ranged", 300)
	enemy.position = wall_start
	game.player_foot = wall_start + Vector2(300, 0)
	game.facing = Vector2.LEFT.rotated(0.15)
	check(game._aim_direction(700.0, 18.0) == game.facing, "墙后目标在瞄准锥内也不吸附")
	enemy.guard_phase = "recover"
	enemy.guard_left = 3
	game.guards.shots.append({"owner": enemy, "position": wall_start, "velocity": Vector2(310, 0), "damage": 10, "life": 2.0, "weather": enemy.weather})
	game.guards.tick(1.3)
	check(game.health == 100 and game.guards.shots.is_empty(), "高速飞石逐段先撞墙，不能穿墙命中玩家")
	check(not game.guards.shot_impacts[-1].hit_player, "飞石撞墙时显示碎石")
	game.projectiles.append({"position": wall_start, "velocity": Vector2(920, 0), "life": game.PROJECTILE_LIFETIME, "fx": "attack-arrow", "damage": game.ATTACKS.i.damage, "pierced": []})
	enemy.position = game.player_foot + Vector2(0, 30)
	var hp: int = enemy.hp
	game._tick_projectiles(0.4)
	check(game.projectiles.is_empty() and enemy.hp == hp, "穿云箭以大步长扫过墙体时也不会命中墙后敌人")
	enemy.position = wall_start
	enemy.behavior = "charger"
	game.Guards.reset(enemy)
	enemy.guard_phase = "charge"
	enemy.guard_direction = Vector2.RIGHT
	enemy.guard_left = 0.36
	game.guards.tick(0.36)
	check(Maps.walkable("refuge", enemy.position, 20) and enemy.position.x < wall_start.x + 60 and game.health == 100, "冲锋沿地图碰撞停止，不能穿透墙体")

func check_aim() -> void:
	var enemy := guard_fixture("ranged", 0)
	game.player_foot = origin
	game.facing = Vector2.RIGHT
	enemy.position = game.player_foot - Vector2(160, 0)
	check(game._aim_direction(500, 18) == game.facing, "背后敌人不改变朝向")
	enemy.position = game.player_foot + Vector2(200, 0)
	check(game._aim_direction(500, 18) == game.facing, "正前方保持原弹道")
	enemy.position = game.player_foot + Vector2(200, 0).rotated(deg_to_rad(25))
	check(game._aim_direction(500, 18) == game.facing, "偏离25度不吸附")
	enemy.position = game.player_foot + Vector2(220, 0).rotated(deg_to_rad(12))
	var hp: int = enemy.hp
	game.attack("k")
	game._tick_projectiles(0.4)
	check(enemy.hp == hp - game.ATTACKS.k.damage, "灵弹吸附并命中偏离12度的守卫")
	var guards: Array = game.states.refuge.enemies
	enemy.position = game.player_foot + Vector2(240, 0).rotated(deg_to_rad(5))
	guards[1].position = game.player_foot + Vector2(180, 0).rotated(deg_to_rad(5.8))
	guards[2].position = game.player_foot + Vector2(120, 0).rotated(deg_to_rad(6.6))
	check(game._aim_direction(500, 18).is_equal_approx(game.player_foot.direction_to(guards[1].position)), "最小夹角一度内选近者，不被更近但偏离更大的目标带偏")
	game.facing = Vector2.LEFT

func check_book_and_supplies() -> void:
	await tap(KEY_B)
	check(game.journal.visible and game.book.tabs.get_tab_count() == 6 and game.book.tabs.get_tab_title(4) == "武学" and game.book.tabs.get_tab_title(5) == "山海图鉴", "真实B打开物品、委托、见闻、帮助、武学和山海图鉴六页")
	check(not game.book.texts[0].text.contains("首领 · 小地图"), "物品页不混入百科规则")
	check(not game.book.texts[2].text.contains(str(Maps.MAPS.archive.sites[2][2])), "未调查的剧情不会在见闻页泄露")
	game.inventory.bloodgrass = 4
	game.inventory.fiber = 2
	game.inventory.herb = 2
	game.inventory.dewleaf = 1
	game.inventory.berry = 2
	game.inventory.mint = 1
	game.book.refresh()
	await click(game.book.item_buttons.bloodgrass)
	check(game.book.selected_item == "bloodgrass" and game.book.preview.texture == game.book.item_buttons.bloodgrass.icon and game.journal_text.text.contains("止血绷带"), "点选草药格显示图标、数量和制作用途")
	await click(game.book.craft_buttons.field_bandage)
	check(game.book.item_buttons.bloodgrass.get_child(0).text == "2" and game.book.item_buttons.field_bandage.icon is AtlasTexture, "制药后同步材料角标与新补给图标")
	check(game.inventory.field_bandage == 1 and game.inventory.bloodgrass == 2 and game.inventory.fiber == 1, "真实制作按钮精确扣除止血草2与纤维1")
	await click(game.book.craft_buttons.field_bandage)
	check(game.inventory.field_bandage == 2 and not game.supplies.craft("field_bandage"), "不足材料不额外制作或扣料")
	for id: String in ["herbal_draught", "berry_tonic"]:
		await click(game.book.craft_buttons[id])
		check(game.inventory[id] == 1, "实际制作恢复品 " + id)
	game.health = 90
	game.book.refresh()
	await click(game.book.use_buttons.herbal_draught)
	check(game.health == 100 and game.inventory.herbal_draught == 0, "使用药饮精确扣一份且生命封顶")
	check(not game.supplies.use("berry_tonic") and game.inventory.berry_tonic == 1, "满血不消耗恢复品")
	game.health = 40
	game.book.refresh()
	await click(game.book.use_buttons.berry_tonic)
	check(game.health == 85 and game.inventory.berry_tonic == 0, "不同配方拥有实际45点恢复效果")
	game.inventory.wood = 6
	game.inventory.resin = 2
	game.states.grove.rested = true
	game.player_foot = origin
	check(not game.supplies.repair(), "远离休息点不能远程修补")
	game.player_foot = Maps.MAPS.grove.spawn * Maps.MAPS.grove.size
	game.book.refresh()
	await click(game.book.repair_button)
	check(not game.states.grove.rested and game.inventory.wood == 3 and game.inventory.resin == 1, "修补精确消耗木料3松脂1并恢复休息机会")
	check(not game.supplies.repair(), "未使用的休息点不重复扣料")
	await capture("items")
	game.book.select_page(1)
	await click(game.book.task_buttons.stove)
	check(game.book.task_buttons.stove.disabled and game.book.tracked.is_empty() and game.book.target().is_empty(), "未接灶台支线可读简介，点击不出现信标")
	game.story.state.stage = 1
	game.book.refresh_tasks()
	await click(game.book.task_buttons.stove)
	check(game.book.tracked == "stove" and game.book.task_buttons.stove.text.begins_with("追踪中"), "点击委托卡立即追踪")
	await click(game.book.task_buttons.stove)
	check(game.book.tracked == "" and game.book.target().is_empty(), "再次点击同一卡片取消追踪")
	await click(game.book.task_buttons.stove)
	check(game.book.target().region == "grove" and game.book.track_label.text.contains("药圃"), "追踪祝婶显示实际目标区域和地点")
	check(game.book.target().point == Maps.site_position("grove", 1), "接取后追踪自动推进到药圃")
	game.states.grove.visited[0] = true
	game.states.grove.visited[1] = true
	game.book.update_tracking()
	check(game.book.target().point == Maps.site_position("grove", 0), "调查完成后追踪自动返回交料地点")
	await frames()
	check(game.journal.get_global_rect().end.y <= 700 and game.book.repair_button.get_global_rect().end.y < 650, "720p物品与制作操作完整落在屏内")
	game.npcs.tasks["ye-ting"] = "active"
	game.book.refresh()
	await click(game.book.task_buttons["ye-ting"])
	check(game.book.tracked == "ye-ting" and game.book.target().region in Maps.IDS, "可改为追踪已接NPC委托，只保留一个目标")
	game.book.set_tracked("stove")
	await capture("tasks")
	game.book.select_page(2)
	check(game.journal_text.text.contains(Maps.MAPS.grove.sites[1][2]) and not game.journal_text.text.contains("小怪35%"), "见闻只显示已调查正文")
	await capture("lore")
	game.book.select_page(3)
	check(game.journal_text.text.contains("投石守卫") and game.journal_text.text.contains("首领"), "详细战斗与资源规则单独进入帮助页")
	await capture("help")
	game.journal.hide()
	check(not game.supplies.craft("field_bandage"), "关闭行囊不允许后台制作")
	game.health = 50
	game.interact()
	check(game.health > 50 and game.states.grove.rested, "修补后可以通过真实休息接口再次回血")
	game.dialogue.hide()
	game.tools.open_map()
	await capture("tracked-map")
	check(game.tools.atlas.get_meta("task_provider").call() == game.book.target(), "舆图与小地图追踪目标一致")
	game.tools.atlas.close()

func check_mana_supplies() -> void:
	game.enter_region("grove")
	game.facing = Vector2.RIGHT
	game.mana = 20
	game.cooldowns = {"j": 0.0, "k": 0.0, "l": 0.0}
	check(game.attack("j") and game.mana == 20, "斩击免费")
	check(game.attack("k") and game.mana == 12, "灵弹实际消耗8法力")
	check(not game.attack("l") and game.mana == 12 and game.cooldowns.l == 0, "法力不足不释放震荡也不触发冷却")
	game._process(1.0)
	check(game.mana == 16 and game.attack("l") and game.mana == 0, "自然回蓝每秒4点，震荡消耗16法力")
	game.open_journal()
	game._process(1.0)
	check(game.mana == 0, "行囊暂停自然回蓝")
	game.journal.hide()
	game.inventory.dewleaf = 1
	game.inventory.herb = 1
	for pickup: Dictionary in game.states.grove.pickups:
		if pickup.item == "dewleaf":
			game.player_foot = pickup.position
			game._collect_nearby()
			break
	check(game.inventory.dewleaf >= 2, "采集青露叶进入制作材料库存")
	var leaves: int = game.inventory.dewleaf
	game.open_journal()
	game.book.select_page(0)
	await click(game.book.craft_buttons.dewleaf_potion)
	check(game.inventory.dewleaf == leaves - 2 and game.inventory.herb == 0 and game.inventory.dewleaf_potion == 1, "真实制作按钮用采集植物制作青露灵液")
	game.inventory.wakeleaf = 2
	game.inventory.mint = 1
	game.book.refresh()
	await click(game.book.craft_buttons.wakeleaf_potion)
	check(game.inventory.wakeleaf == 0 and game.inventory.mint == 0 and game.inventory.wakeleaf_potion == 1, "醒神灵液配方精确扣除醒神叶和薄荷")
	game.inventory.field_bandage += 1
	game.inventory.dewleaf_potion += 1
	game.inventory.berry_tonic = 1
	game.health = 75
	game.mana = 70
	await tap(KEY_1)
	await tap(KEY_2)
	check(game.health == 75 and game.mana == 70, "行囊暂停时数字键不使用补给")
	game.journal.hide()
	await tap(KEY_1)
	await tap(KEY_2)
	check(game.health == 100 and game.mana == 100 and game.inventory.berry_tonic == 1 and game.inventory.wakeleaf_potion == 1, "按1和2优先使用低恢复量补给")
	await tap(KEY_1)
	await tap(KEY_2)
	check(game.inventory.field_bandage == 2 and game.inventory.dewleaf_potion == 1, "满血满蓝按数字键不消耗补给")
	game.health = 60
	game.mana = 80
	game._refresh_ui()
	await click(game.potion_buttons.mana)
	check(game.mana == 100 and game.health == 60 and game.inventory.dewleaf_potion == 0 and game.inventory.wakeleaf_potion == 1, "回蓝按钮优先消耗青露灵液，只补法力并封顶")
	check(game.potion_buttons.mana.disabled and game.skills.get_global_rect().encloses(game.potion_buttons.mana.get_global_rect()) and not game.potion_buttons.mana.get_global_rect().intersects(game.hud_actions.get_global_rect()), "满蓝禁用药水按钮，补给位于技能栏内且不与主导航重叠")
	await click(game.potion_buttons.health)
	check(game.health == 85 and game.mana == 100 and game.inventory.field_bandage == 1, "回血按钮只补生命并扣除一份绷带")
	await capture("quick-potions")
	game.mana = 26.5

func check_combat_supplies() -> void:
	game.inventory.merge({"warmflower": 4, "sand": 2, "restflower": 2, "rush": 1, "moss": 4, "bitterroot": 2, "spirit_stone": 1, "paper_ash": 2}, true)
	game.open_journal()
	game.book.select_page(0)
	for id: String in ["edge_balm", "edge_balm", "focus_incense", "moss_powder", "moss_powder", "spirit_talisman"]:
		await click(game.book.craft_buttons[id])
	for material: String in ["warmflower", "sand", "restflower", "rush", "moss", "bitterroot", "spirit_stone", "paper_ash"]:
		check(game.inventory[material] == 0, "战斗配方实际扣料 " + material)
	check(not game.book.use_buttons.has("spirit_talisman") and not game.supplies.use("spirit_talisman") and game.inventory.spirit_talisman == 1, "替身符仅自动消耗")
	check(game.journal.get_global_rect().encloses(game.book.craft_buttons.spirit_talisman.get_global_rect()) and game.journal.get_global_rect().end.x <= 1280, "战斗秘药栏完整可见")
	await capture("combat-supplies")
	for id: String in ["edge_balm", "focus_incense", "moss_powder"]:
		await click(game.book.use_buttons[id])
	game._process(10.0)
	check(game.supplies.buffs.edge_balm.left == 45 and game.supplies.buffs.moss_powder.left == 30, "行囊暂停药效")
	game.journal.hide()
	game.enter_region("post")
	var enemy: Dictionary = game.Guards.create(game.player_foot + Vector2(64, 0), "melee")
	var hp: int = enemy.hp
	game._damage(enemy, 20, "i")
	check(enemy.hp == hp - 24, "切图保留锐锋膏，穿云箭直伤增加20%")
	game.buildings.states.post.effect = "fatigue"
	game.buildings.activate("post")
	game.cooldowns.k = 0.0
	check(game.attack("k") and is_equal_approx(game.cooldowns.k, 0.85 * 1.25 * 0.85), "契约与凝神香按倍率结算冷却")
	game.mana = 0
	game._process(1.0)
	check(game.mana == 12 and game.supplies.status.text.contains("44s"), "灵滞与凝神香每秒回蓝12点，状态栏显示倒计时")
	game.buildings.active.clear()
	game.enter_region("quarry")
	game.player_foot = Vector2(1800, 1200)
	game.open_journal()
	await click(game.book.use_buttons.edge_balm)
	check(game.supplies.buffs.edge_balm.left == 45 and game.supplies.multiplier("attack") == 1.2, "重复用药只刷新持续时间")
	game.journal.hide()
	for item: String in ["s3-top", "s3-legs", "s3-boots", "s3-necklace", "s3-ring"]:
		game.equipment.equipped[game.equipment.Catalog.slot(item)] = item
	game.equipment.effects.shield_points = 18
	check(game.incoming_damage(10) == 0 and game.equipment.effects.shield_points < 18 and game.supplies.buffs.moss_powder.points == 24, "镜潮盾先吸收，药盾独立保留")
	game.equipment.equipped.clear()
	game.equipment.effects.shield_points = 0
	game.hurt_timer = 0
	game.health = 1
	game.take_enemy_hit(24)
	check(game.health == 1 and not game.supplies.buffs.has("moss_powder") and game.inventory.spirit_talisman == 1, "药盾吸收致命伤时不消耗符")
	game.hurt_timer = 0
	game.take_enemy_hit(10)
	game.take_enemy_hit(100)
	check(game.health == 45 and game.hurt_timer == 2 and not game.finished and game.inventory.spirit_talisman == 0, "打破护盾后的致命伤消耗一符并立即保护")
	game.open_journal()
	await click(game.book.use_buttons.moss_powder)
	game.journal.hide()
	game.supplies.tick(1.0)
	game.incoming_damage(7)
	game.mana = 26.5
	await capture("combat-status")

func check_legacy_save() -> void:
	game.states.refuge.enemies[0].behavior = "charger"
	check(game.persistence.save_now(), "新补给、任务追踪、守卫角色通过存档校验")
	var snapshot: Dictionary = game.persistence.capture()
	var legacy := snapshot.duplicate(true)
	legacy.erase("supply_buffs")
	legacy.erase("hard_mode")
	legacy.erase("stats")
	legacy.erase("boss_cards")
	legacy.erase("craft_bonus_counter")
	legacy.erase("hints_seen")
	for value: Variant in [-1, 16, 1.5, "1"]:
		var invalid_hint := snapshot.duplicate(true)
		invalid_hint.hints_seen = value
		check(not game.persistence.valid(invalid_hint), "拒绝非法引导位 " + str(value))
	for boss: Dictionary in legacy.bosses.values(): boss.erase("enraged")
	legacy.bosses.H02.max_hp = 220
	legacy.bosses.H02.hp = 110
	check(game.persistence.valid(legacy), "旧 v5 缺少药效、试炼、成绩和制作计数字段仍可读取")
	for invalid: Dictionary in [{"unknown": {"left": 1}}, {"moss_powder": {"left": 22, "points": 25}}, {"focus_incense": {"left": 46}}]:
		var damaged := snapshot.duplicate(true)
		damaged.supply_buffs = invalid
		check(not game.persistence.valid(damaged), "损坏的秘药字段被拒绝")
	legacy.erase("mana")
	legacy.inventory.erase("wakeleaf_potion")
	legacy.inventory.erase("dewleaf_potion")
	var v2 := {"version": 2, "data": Save.encode(legacy)}
	var migrated: Dictionary = game.persistence.decode_snapshot(v2)
	check(migrated.mana == 100 and migrated.inventory.field_bandage == 1, "v2旧档补入满法力并保留原补给")
	legacy.erase("tracked_task")
	for item: String in game.Catalog.SUPPLIES: legacy.inventory.erase(item)
	for region: Dictionary in legacy.regions.values():
		for actor: Dictionary in region.enemies: actor.erase("behavior")
	var bad := snapshot.duplicate(true)
	bad.inventory.erase("herb")
	check(not game.persistence.valid(bad), "边界拒绝缺失必需材料键的损坏库存")
	bad = snapshot.duplicate(true)
	bad.tracked_task = "not-a-task"
	check(not game.persistence.valid(bad), "边界拒绝不存在的追踪任务")
	var file := FileAccess.open(Save.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "data": Save.encode(legacy)}, "", false, true))
	file.close()
	await open_game()
	check(game.supplies.buffs.is_empty(), "旧档不凭空获得药效")
	check(game.hints_seen & game.Hint.STOVE != 0 and game.hints_seen & game.Hint.EVADE != 0, "旧档缺引导字段时跳过已调查灶台和受击提示")
	check(not game.hard_mode and game.injuries == 0 and game.supplies.craft_bonus_counter == 0, "旧档默认普通局且计数为零")
	var old_boss: Dictionary = game.get_node("Bosses").bosses.H02
	check(old_boss.hp == 110 and old_boss.max_hp == 220 and old_boss.enraged and old_boss.phase_left == 0, "旧档半血首领自动进入二阶段，不重复播放转场")
	check(game.book.tracked == "" and game.states.refuge.enemies[0].guard_phase == "idle" and game.mana == 100, "真实v1旧档补上守卫角色和法力，缺省不追踪任务")
	check(Save.parse_text(FileAccess.get_file_as_string(Save.PATH)).version == Save.VERSION, "真实v1文件加载后升级到当前版本")
	game.persistence.apply(snapshot)
	check(game.persistence.save_now(), "保留新功能跨进程复验存档")
