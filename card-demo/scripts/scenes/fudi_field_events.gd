extends Node

const UI = preload("res://scripts/scenes/exploration_style.gd")
const VFX = preload("res://scripts/scenes/pixel_vfx.gd")
const Guards = preload("res://scripts/scenes/fudi_guards.gd")
const Feedback = preload("res://scripts/scenes/fudi_enemy_feedback.gd")
const GuideCat = preload("res://scripts/scenes/fudi_guide_cat.gd")

const RUNES := ["月", "泉", "雾"]
const PILLARS := [Vector2(2600, 1408), Vector2(2394, 1200), Vector2(2188, 1408)]
const RELIC := Vector2(1298, 1159)
const SURVIVOR := Vector2(2456, 874)
const CAMP := Vector2(1850, 2010)
const SHELTER := CAMP + Vector2(204, -98)
const LAMP := Vector2(2576, 2260)
const MIRROR := Vector2(3036, 2260)
const BEACON := Vector2(3036, 2028)
const AXIS := Vector2(0, 96)
const HEADINGS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
const ARROWS := ["→", "↓", "←", "↑"]
const MIRROR_STEPS := 12 # Frames per quarter turn.
const TURN_TIME := 0.42
# Clockwise dial positions, encoded as lamp * 4 + mirror.
const ALIGNED := 3 # East, north.
const CLAIMED := 16
const WELL := Vector2(2346, 1824)
# One spark at the start of each row. A soaked pile breaks the chain.
const PILES := [Vector2(1180, 1244), Vector2(1386, 1131), Vector2(1592, 1244),
	Vector2(3336, 1904), Vector2(3542, 1791), Vector2(3748, 1904)]
const BRAZIERS := [Vector2(1352, 1428), Vector2(2652, 952), Vector2(2704, 2550)]
const FIXTURES := {"ruins": PILLARS + [RELIC], "refuge": [SURVIVOR, CAMP, SHELTER, LAMP, MIRROR, BEACON], "kilnwood": PILES + [WELL], "snowridge": BRAZIERS}
const STORM_RADIUS := 310.0
const INITIAL := {"runes": 0, "rescue": 0, "fires": 0b001001, "soaked": 0, "water": 0, "braziers": 0}

var game
var state: Dictionary = INITIAL.duplicate(true)
var art := {}
var hint: Label
var message_left := 0.0
var raiders: Array[Dictionary] = []
var camp_hp := 0
var cat: GuideCat
var pending_turns := 0.0
var beacon: int:
	get: return state.get("beacon", 8) # West, east in an untouched expedition.
var spread_left := 5.0
var warmth := 0.0
var storm_left := 0.0
var storm_center := Vector2.ZERO
var storm_cooldown := 0.0

static func reserved(id: String, point: Vector2) -> bool:
	if not FIXTURES.has(id): return false
	for foot: Vector2 in FIXTURES[id]:
		if point.distance_squared_to(foot) < 145 * 145: return true
	return false

func _ready() -> void:
	game = get_parent()
	for key: String in ["totem", "cache", "survivor", "supplies", "well", "lumber", "brazier", "brazier-cold",
			"sunlight", "relay", "beacon", "beacon-lit"]:
		art[key] = load("res://assets/fudi/routes/%s.png" % key)
	game.world_canvas.draw.connect(_draw_world)
	var panel := PanelContainer.new()
	panel.z_index = 5
	panel.position = Vector2(380, 140)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.hud_panel(Color("#0e2636e6")))
	game.world_view.add_child(panel)
	hint = UI.label("", 15, Color("#ffdfa6"))
	panel.add_child(hint)
	panel.hide()

func valid_state(value: Variant) -> bool:
	if not value is Dictionary: return false
	var limits := {"runes": 4, "rescue": 2, "fires": 63, "soaked": 63, "water": 3, "braziers": 7}
	if value.has("beacon"): limits.beacon = CLAIMED
	if value.size() != limits.size(): return false
	for key: String in limits:
		var count: Variant = value.get(key)
		if not count is int or count < 0 or count > limits[key]: return false
	return (value.fires & value.soaked) == 0 and ((value.fires | value.soaked) & INITIAL.fires) == INITIAL.fires

func enter_region() -> void:
	# Rescue is a checkpoint. Only the current attack, not the rescue, restarts on travel.
	raiders.clear()
	pending_turns = 0.0
	if game.region == "refuge": cat = GuideCat.new()
	spread_left = 5.0
	warmth = 0.0
	storm_left = 0.0
	storm_cooldown = 0.0
	_message(summary(game.region))

func summary(id: String) -> String:
	match id:
		"ruins":
			if state.runes == 4: return "灵泉遗物已寻回"
			if state.runes == 3: return "三柱共鸣 · 循青光寻找遗物"
			return "灵泉石刻 · 月落入泉，泉上生雾  %d/3" % state.runes
		"refuge":
			if not raiders.is_empty(): return "守住补给旗 · 耐久 %d/6 · 来敌 %d" % [camp_hp, raiders.size()]
			var camp: String = ["中继塔东侧有伤员", "守住西南补给旗", "伤员归队"][state.rescue]
			var lead := "东南跟猫引灯"
			if beacon == CLAIMED: lead = "归航灯已亮"
			elif beacon == ALIGNED: lead = "去归航灯领取谢礼"
			elif beacon < 4: lead = "去东南高台转镜"
			return camp + " · " + lead
		"kilnwood":
			if not state.fires: return "山火已熄 · 柴场安全"
			return "中央井取水 · 扑火或淋湿邻堆阻燃 · 余水 %d" % state.water
		"snowridge":
			return "点燃暖炉抵御暴雪 · 将灰翼引入风圈"
	return ""

func markers(id: String) -> Array[Vector2]:
	var points: Array[Vector2] = []
	match id:
		"ruins":
			if state.runes < 3: points.append(PILLARS[1])
			elif state.runes == 3: points.append(RELIC)
		"refuge":
			if state.rescue < 2: points.append(SURVIVOR if not state.rescue else CAMP)
			if beacon != CLAIMED: points.append(_guide_target())
		"kilnwood":
			if state.fires and state.water < 3: points.append(WELL)
			if state.fires & 0b000111: points.append(PILES[1])
			if state.fires & 0b111000: points.append(PILES[4])
		"snowridge":
			points.assign(BRAZIERS)
	return points

func _near(point: Vector2, radius: float = 92) -> bool:
	return game.player_foot.distance_squared_to(point) <= radius * radius

func _action(point: Vector2, title: String, index := -1) -> Dictionary:
	return {"kind": "event", "point": point, "name": title, "index": index, "distance": game.player_foot.distance_to(point)}

func target() -> Dictionary:
	match game.region:
		"ruins":
			if state.runes < 3:
				for i in range(state.runes, 3):
					if _near(PILLARS[i]):
						return _action(PILLARS[i], "唤醒「%s」柱" % RUNES[i], i)
			elif state.runes == 3 and _near(RELIC):
				return _action(RELIC, "取回遗物")
		"refuge":
			if state.rescue == 0 and _near(SURVIVOR):
				return _action(SURVIVOR, "救助伤员")
			if state.rescue == 1 and raiders.is_empty() and _near(CAMP):
				return _action(CAMP, "守卫补给旗")
			if beacon not in [ALIGNED, CLAIMED]:
				if _near(LAMP): return _action(LAMP, "转灯座 · 转镜随之反转", 0)
				if _near(MIRROR): return _action(MIRROR, "顺时针转镜", 1)
			if beacon == ALIGNED and _near(BEACON): return _action(BEACON, "领取归航谢礼", 2)
		"kilnwood":
			if not state.fires: return {}
			if _near(WELL) and state.water < 3:
				return _action(WELL, "打满三桶水")
			for i in PILES.size():
				if _near(PILES[i]) and not state.soaked & (1 << i):
					var action := "扑灭火堆" if state.fires & (1 << i) else "淋湿阻燃"
					return _action(PILES[i], action if state.water else "查看取水点", i)
		"snowridge":
			for i in BRAZIERS.size():
				if _near(BRAZIERS[i]) and not state.braziers & (1 << i):
					return _action(BRAZIERS[i], "点燃暖炉", i)
	return {}

func interact() -> void:
	var action := target()
	match game.region:
		"ruins":
			if state.runes == 3:
				state.runes = 4
				game.inventory.memory_sand += 2
				game.inventory.crystal += 1
				game.rewards.announce("寻回遗物", "记忆晶砂 ×2 · 灵晶 ×1")
				_message("寻回遗物 · 记忆晶砂 +2  灵晶 +1")
			elif action.index == state.runes:
				state.runes += 1
				_message(summary("ruins"))
			else:
				state.runes = 0
				_message("共鸣中断 · 月落入泉，泉上生雾", "warning")
		"refuge":
			if action.index >= 0:
				_turn_beacon(action.index)
			elif state.rescue == 0:
				state.rescue = 1
				_message("伤员已送抵西南营地 · 去补给旗旁迎击追兵")
			else:
				camp_hp = 6
				for offset: Vector2 in [Vector2(-300, 55), Vector2(0, -310), Vector2(300, 55)]:
					raiders.append(Guards.create(CAMP + offset, "melee"))
				_message("三路来袭 · 击退石灵，守住补给旗", "warning")
		"kilnwood":
			if _near(WELL):
				state.water = 3
				_message("井水已满 · 靠近火堆按 E 扑灭")
			elif not state.water:
				_message("先到两处柴场之间的水井取水", "warning")
			else:
				var bit := 1 << int(action.index)
				state.water -= 1
				state.soaked |= bit
				state.fires &= ~bit
				if state.fires:
					_message("柴堆已淋湿 · 余水 %d 桶" % state.water)
				else:
					game.inventory.wood += 4
					game.inventory.resin += 2
					game.rewards.announce("山火已熄", "木料 ×4 · 松脂 ×2")
					_message("山火已熄 · 抢救木料 +4  松脂 +2", "pickup")
		"snowridge":
			state.braziers |= 1 << int(action.index)
			warmth = _warmth_duration()
			if state.braziers == 7:
				game.inventory.warmflower += 3
				game.rewards.announce("三炉齐明", "暖绒花 ×3")
				_message("三炉齐明 · 暖绒花 +3 · 靠近炉火恢复暖意", "pickup")
			else:
				_message("暖意抵御暴雪 45 秒 · 将灰翼引入风圈")
	game.persistence.request_save()
	game._refresh_ui()
	game.world_canvas.queue_redraw()

func _guide_target() -> Vector2:
	if beacon == ALIGNED: return BEACON
	return MIRROR if beacon < 4 else LAMP

func _beacon_hint() -> String:
	if beacon == ALIGNED: return "归航灯已亮 · 向北领取谢礼"
	if beacon < 4: return "灯光已上台 · 转镜将光送往北面的航灯"
	return "台下转灯引光上台 · 灯座每转一格，转镜反转一格"

func _turn_beacon(index: int) -> void:
	var lamp := beacon >> 2
	var mirror := beacon % 4
	match index:
		0:
			state.beacon = (lamp + 1) % 4 * 4 + (mirror + 3) % 4
			pending_turns -= 1.0
		1:
			state.beacon = lamp * 4 + (mirror + 1) % 4
			pending_turns += 1.0
		2:
			state.beacon = CLAIMED
			game.inventory.spirit_stone += 1
			game.inventory.copper += 3
			game.rewards.announce("归航引灯", "凝灵石 ×1 · 细铜丝 ×3")
			_message("远处传来三声回哨 · 队员找到了归路", "pickup")
	if beacon != CLAIMED: _message(_beacon_hint())
	game.minimap.queue_redraw()

func mirror_frame() -> int:
	# Save the final direction immediately. Ease only the visible part of each turn.
	var target := 3 if beacon == CLAIMED else beacon % 4
	var left := floorf(pending_turns) + smoothstep(0.0, 1.0, fposmod(pending_turns, 1.0))
	return posmod(roundi((target - left) * MIRROR_STEPS), 4 * MIRROR_STEPS)

func _message(text: String, sound: String = "discovery") -> void:
	message_left = 3.6
	hint.text = text
	hint.get_parent().visible = text != ""
	if text != "": game.sound_requested.emit(sound)

func tick(delta: float) -> void:
	message_left = maxf(0.0, message_left - delta)
	var status := ""
	match game.region:
		"ruins":
			if state.runes < 3 and _near(PILLARS[1], 495): status = summary("ruins")
		"refuge":
			pending_turns = move_toward(pending_turns, 0.0, delta * maxf(1.0, absf(pending_turns)) / TURN_TIME)
			if beacon != CLAIMED:
				cat.tick(game, delta, _guide_target())
				if _near(MIRROR, 575): status = _beacon_hint()
			if not raiders.is_empty():
				_defend(game.combat.enemy_step)
				status = summary("refuge")
		"kilnwood":
			if state.fires:
				_fire(delta)
				if _near(PILES[1], 600) or _near(PILES[4], 600): status = summary("kilnwood")
		"snowridge":
			_storm(delta)
			if warmth > 0: status = "暖意 %d 秒 · 引灰翼入风圈" % ceili(warmth)
			if storm_left > 0:
				status = "暴雪 %.1f 秒 · %s" % [storm_left, status if warmth > 0 else "退出冰圈或靠近炉火"]
				if warmth == 0: message_left = 0.0
	if message_left == 0:
		hint.text = status
		hint.get_parent().visible = status != ""

func targets() -> Array[Dictionary]:
	return raiders

func collect_defeated() -> void:
	if raiders.is_empty(): return
	for i in range(raiders.size() - 1, -1, -1):
		if raiders[i].hp <= 0: raiders.remove_at(i)
	if raiders.is_empty():
		state.rescue = 2
		game.inventory.field_bandage += 2
		game.inventory.spirit_stone += 1
		game.rewards.announce("救援成功", "止血绷带 ×2 · 凝灵石 ×1")
		_message("救援成功 · 止血绷带 +2  凝灵石 +1", "pickup")
		game.persistence.request_save()

func _defend(delta: float) -> void:
	for enemy: Dictionary in raiders:
		if game.equipment.effects.paralyzed(enemy): continue
		enemy.flash = maxf(0, enemy.flash - delta)
		enemy.attack_fx = maxf(0, enemy.attack_fx - delta)
		var start: Vector2 = enemy.position
		if start.distance_to(CAMP) > 70:
			var speed: float = 48 * game.equipment.effects.enemy_speed_scale(enemy)
			enemy.position = game.move_world(start, start.direction_to(CAMP) * speed * delta)
		else:
			enemy.guard_left -= delta
			if enemy.guard_left <= 0:
				enemy.guard_left = 2.5
				enemy.attack_fx = VFX.LIFETIME
				camp_hp -= 1
				game.sound_requested.emit("hit")
				if camp_hp == 0:
					# Cancel delayed burn and echo hits on retreating raiders.
					for raider: Dictionary in raiders: raider.hp = 0
					raiders.clear()
					_message("补给旗失守 · 回旗旁按 E 再战", "warning")
					return
		Guards.step(enemy, start)

func _fire(delta: float) -> void:
	for i in PILES.size():
		if state.fires & (1 << i) and _near(PILES[i], 60):
			game.take_enemy_hit(5, "status-burn")
	if not _near(PILES[1], 600) and not _near(PILES[4], 600): return
	spread_left -= delta
	if spread_left <= 0:
		spread_left = 5.0
		var ignition: int = (state.fires << 1) & 0b110110 & ~(state.soaked | state.fires)
		if ignition:
			state.fires |= ignition
			_message("火势顺风蔓延 · 淋湿下风处的柴堆", "warning")
			game.persistence.request_save()

func _warmth_duration() -> float:
	return 65.0 if game.charms.has("snowridge") else 45.0

func _storm(delta: float) -> void:
	warmth = maxf(0, warmth - delta)
	var boss: Dictionary = game.get_node("Bosses").bosses.H04
	if game.boss_room.active:
		if boss.hp <= 0:
			storm_left = 0.0
			return
	else:
		for i in BRAZIERS.size():
			if state.braziers & (1 << i) and _near(BRAZIERS[i], 118): warmth = _warmth_duration()
	storm_cooldown = maxf(0, storm_cooldown - delta)
	if storm_cooldown > 0: return
	if storm_left == 0:
		for center: Vector2 in ([boss.home] if game.boss_room.active else BRAZIERS):
			if _near(center, STORM_RADIUS):
				storm_center = center
				storm_left = 2.8
				game.sound_requested.emit("warning")
				break
		return
	storm_left = maxf(0, storm_left - delta)
	if storm_left > 0: return
	storm_cooldown = 5.0
	if warmth == 0 and _near(storm_center, STORM_RADIUS):
		game.take_enemy_hit(9, "status-freeze")
	elif game.boss_room.active and warmth > 0 and boss.hp > 0 and boss.position.distance_to(storm_center) <= STORM_RADIUS:
		game._apply_enemy_damage(boss, 32, "status-freeze")
		game.get_node("Bosses").damage_poise(boss, boss.max_poise)
		game._remove_dead()
		_message("风雪反噬 · 灰翼生命 −32", "hit")

func _fixture(key: String, point: Vector2, title: String, tint := Color.WHITE, frame := 0) -> void:
	var src := Rect2(Vector2(frame % MIRROR_STEPS, frame / MIRROR_STEPS) * 80, Vector2(80, 80))
	game.world_canvas.draw_texture_rect_region(art[key], Rect2(point - Vector2(80, 160), Vector2(160, 160)), src, tint)
	if not raiders.is_empty(): return
	game.draw_interaction(point, title, game.focus.get("kind") == "event" and game.focus.point == point)

func add_lights(lighting) -> void:
	match game.region:
		"ruins":
			for i in mini(state.runes, 3):
				lighting._light(PILLARS[i] - Vector2(0, 112), 250, -1.15)
			if state.runes == 3: lighting._light(RELIC - Vector2(0, 48), 275, -1.0)
		"refuge":
			lighting._light(CAMP - Vector2(0, 66), 300, 0.78)
			lighting._light(LAMP - AXIS, 240, 0.98)
			if beacon < 4 or beacon == CLAIMED: lighting._light(MIRROR - AXIS, 230, -0.91)
			if beacon in [ALIGNED, CLAIMED] and pending_turns == 0.0: lighting._light(BEACON - AXIS, 310, -1.1)
		"kilnwood":
			for i in PILES.size():
				if state.fires & (1 << i): lighting._light(PILES[i] - Vector2(0, 78), 250, 1.15)
		"snowridge":
			for i in BRAZIERS.size():
				if state.braziers & (1 << i): lighting._light(BRAZIERS[i] - Vector2(0, 90), 360, 1.3)

func _beam(start: Vector2, finish: Vector2, color: Color) -> void:
	var canvas: Control = game.world_canvas
	var a := start - AXIS
	var b := finish - AXIS
	canvas.draw_line(a, b, Color(color, 0.18), 14)
	canvas.draw_line(a, b, color, 5)
	canvas.draw_line(a, b, Color("#fffee4"), 2)
	for i in 3:
		var point := a.lerp(b, fmod(game.loot_glint_time * 0.8 + i / 3.0, 1.0)).round()
		canvas.draw_rect(Rect2(point - Vector2(4, 4), Vector2(8, 8)), Color("#ffffd9"))

func _draw_beacon() -> void:
	if beacon != CLAIMED: cat.draw(game)
	if not game.visible_world().grow(700).has_point(MIRROR): return
	var lit := beacon in [ALIGNED, CLAIMED] and pending_turns == 0.0
	var lamp := 0 if beacon == CLAIMED else beacon >> 2
	var frame := mirror_frame()
	var mirror := roundi(float(frame) / MIRROR_STEPS) % 4
	var gold := Color("#ffc048")
	var mint := Color("#62ffe0")
	_beam(LAMP, MIRROR if lamp == 0 else LAMP + HEADINGS[lamp] * 150, gold)
	if lamp == 0:
		var ray := Vector2.from_angle(frame * (PI * 0.5 / MIRROR_STEPS))
		var echo := MIRROR + Vector2.UP * 12 * smoothstep(0.94, 1.0, -ray.x)
		var reach := lerpf(140, MIRROR.distance_to(BEACON), smoothstep(0.86, 1.0, -ray.y))
		_beam(echo, echo + ray * reach, mint)
	_fixture("sunlight", LAMP, "灯座 " + ARROWS[lamp])
	_fixture("relay", MIRROR, "转镜 " + ARROWS[mirror], Color.WHITE, frame)
	_fixture("beacon-lit" if lit else "beacon", BEACON, "归航谢礼" if lit and beacon == ALIGNED else "归航灯")
	if lit: VFX.draw(game.world_canvas, "loot-glint", BEACON - AXIS, game.loot_glint_time, Vector2.ONE, 0, mint, true)

func _draw_world() -> void:
	if game.boss_room.active and game.region != "snowridge": return
	var canvas: Control = game.world_canvas
	var age: float = game.loot_glint_time
	match game.region:
		"ruins":
			for i in PILLARS.size():
				var point: Vector2 = PILLARS[i]
				var active: bool = state.runes > i
				_fixture("totem", point, RUNES[i] + (" · 已亮" if active else " · 灵柱"),
					Color.WHITE if active else Color("#948094"))
				if active:
					VFX.draw(canvas, "loot-glint", point - Vector2(0, 112), age, Vector2.ONE, 0, Color("#78ffff"), true)
			if state.runes == 3:
				_fixture("cache", RELIC, "灵泉遗物")
				VFX.draw_rare_drop(canvas, RELIC, age, Color("#78ffff"))
				var origin: Vector2 = game.player_foot
				for i in 3:
					var distance := 75 + 38 * i + 40 * age
					if origin.distance_to(RELIC) > distance:
						VFX.draw(canvas, "loot-glint", origin.move_toward(RELIC, distance), age + i * 0.2, Vector2.ONE, 0, Color("#78ffff"), true)
		"refuge":
			_draw_beacon()
			_fixture("supplies", CAMP, "补给旗 · 安全" if state.rescue == 2 else "救援补给旗")
			_fixture("survivor", SURVIVOR if state.rescue == 0 else SHELTER, "受伤的队员" if state.rescue == 0 else "获救的队员")
			for enemy: Dictionary in raiders:
				Feedback.draw_guard(canvas, enemy, CAMP, age, game.field_sun())
				var top: Vector2 = enemy.position - Guards.BAR_OFFSET
				canvas.draw_rect(Rect2(top, Vector2(56, 5)), Color("#18212b"))
				canvas.draw_rect(Rect2(top, Vector2(56.0 * enemy.hp / enemy.max_hp, 5)), Color("#ec976a"))
				if enemy.attack_fx > 0:
					VFX.draw(canvas, "guard-swipe", CAMP - Vector2(0, 54), VFX.LIFETIME - enemy.attack_fx)
		"kilnwood":
			_fixture("well", WELL, "林间水井")
			for i in PILES.size():
				var point: Vector2 = PILES[i]
				var burning: bool = state.fires & (1 << i) != 0
				var title := "已淋湿" if state.soaked & (1 << i) else "松柴堆"
				if burning:
					VFX.cue_circle(canvas, point, 60, Color("#ff6e3a69"))
				_fixture("lumber", point, "起火" if burning else title)
				if burning:
					VFX.draw(canvas, "stove-flame", point - Vector2(0, 121), age + i * 0.14, Vector2.ONE * 2, 0, Color.WHITE, true)
		"snowridge":
			if storm_left > 0:
				VFX.cue_circle(canvas, storm_center, STORM_RADIUS, Color("#84cfff3d"))
				VFX.cue_arc(canvas, storm_center, STORM_RADIUS, 0, TAU, 6, Color("#abe8ff"))
				VFX.cue_arc(canvas, storm_center, STORM_RADIUS - 10, 0, TAU * storm_left / 2.8, 6, Color.WHITE)
				for i in 18:
					var drift := Vector2.from_angle(i * 2.4 - storm_left) * (70 + i * 12)
					VFX.draw(canvas, "weather-snow", storm_center + drift, age + i * 0.18, Vector2.ONE * 2, 0, Color.WHITE, true)
			elif storm_cooldown > 5.0 - VFX.LIFETIME:
				VFX.draw(canvas, "boss-frost", storm_center, 5.0 - storm_cooldown, Vector2.ONE * 6)
			if game.boss_room.active: return
			for i in BRAZIERS.size():
				var point: Vector2 = BRAZIERS[i]
				var lit: bool = state.braziers & (1 << i) != 0
				if lit: VFX.cue_circle(canvas, point, 118, Color("#ffab6045"))
				_fixture("brazier" if lit else "brazier-cold", point, "炉火 · 取暖" if lit else "未燃的暖炉")
				if lit:
					VFX.draw(canvas, "stove-flame", point - Vector2(0, 100), age, Vector2.ONE, 0, Color.WHITE, true)
