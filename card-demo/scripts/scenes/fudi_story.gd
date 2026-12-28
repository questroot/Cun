extends Node
## One playable local story: preparation, safety, repair and a usable shared stove.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
const LANTERN := preload("res://assets/fudi/lantern.png")
const UI = preload("res://scripts/scenes/exploration_style.gd")
var game
var state := {"stage": 0, "meals": 0}
var action: Button

func _ready() -> void:
	game = get_parent()
	action = UI.button("", perform)
	action.name = "StoveStoryAction"
	game.dialogue.get_child(0).add_child(action)
	action.hide()
	game.dialogue.visibility_changed.connect(func() -> void:
		if not game.dialogue.visible: action.hide())
	game.world_canvas.draw.connect(draw_world)

func valid_state(value: Variant) -> bool:
	return value is Dictionary and value.size() == 2 and _count(value.get("stage"), 3) and _count(value.get("meals"), 1000000) and (value.stage == 3 or value.meals == 0)

func _count(value: Variant, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == floor(float(value)) and value >= 0 and value <= maximum

func near_stove() -> bool:
	return game.region == "grove" and game.player_foot.distance_to(Maps.site_position("grove", 0)) <= 100

func safe_street() -> bool:
	return int(game.get_node("Bosses").bosses.H02.hp) <= 0

func summary() -> String:
	match int(state.stage):
		0: return "祝婶 · 今天几个人吃饭：到青岚灶街旧灶台听听她的打算。"
		1: return "祝婶 · 备料：核对街坊药圃，带灵草2份、木料2份回旧灶台交付（现有灵草%d、木料%d）。" % [game.inventory.get("herb", 0), game.inventory.get("wood", 0)]
		2: return "祝婶 · 安灶：调查迁灶落脚点，从战场入口挑战荆冠鹿骑，再回旧灶台摆桌。鹿骑%s。" % ("已击败" if safe_street() else "尚未击败")
		_: return "祝婶 · 灶火已恢复：已获灵晶3、追归上衣1。旧灶台可消耗灵草1份做热汤，恢复30生命（满血不消耗），已做%d碗。" % state.meals

func present() -> void:
	if not near_stove() or game.finished: return
	var words: String = [
		"水退了，灶底下的木架一碰就掉渣。往常这时候，门口都有人探头问汤了。搭把手，咱把灶支起来？",
		"药圃里有叶汀抄的忌口单，劳你核对一遍。灵草煮汤，木料垫灶脚。院外系红绳的树能砍。",
		"木架钉好了。祸根还在外头，荆棘一夜能爬满两条桌腿。等鹿骑退了，咱把落脚点那张宽桌抬回来。",
		"来，替我尝口咸淡。汤锅里我没撒葱花，想吃的自个儿往碗里添。门口那张桌子，晚来的人也坐得下。"
	][int(state.stage)]
	if state.stage == 2 and safe_street():
		words = "鹿骑退了，荆棘也清干净了。核对过落脚点那张桌子没？抬的时候慢点儿，桌腿上钉着块铜皮。"
	if state.stage == 3 and game.main_quest.step == game.main_quest.COMPLETE:
		words = "今儿我问几个人吃饭，拾一伸手就比了个二。我说还有谁呀？他说，还有你呀，祝婶。嘿，头一回有人把掌勺的也数进去了。"
	elif state.stage == 3 and game.main_quest.step >= 15:
		words = "阿缄送来封信，落款是个小方印。灯我挑亮了，汤也留了一份。等敲门声响了，你替我照看一下锅。"
	game.dialogue_text.text = "支线 · 祝婶的灶台《今天几个人吃饭》\n“%s”" % words
	game.dialogue_text.text += "\n\n" + ("备料需要灵草 2 份和木料 2 份。修灶和主线可以一起做。" if state.stage == 0 else summary())
	action.text = ["接取支线 · 帮祝婶修灶", "交付灵草 ×2、木料 ×2", "帮祝婶修灶并摆好餐桌", "煮一碗热汤 · 灵草 ×1，恢复30生命"][int(state.stage)]
	action.disabled = (state.stage == 1 and (not game.states.grove.visited[1] or int(game.inventory.get("herb", 0)) < 2 or int(game.inventory.get("wood", 0)) < 2)) or (state.stage == 2 and (not safe_street() or not game.states.grove.visited[2])) or (state.stage == 3 and (game.health >= 100 or int(game.inventory.get("herb", 0)) < 1))
	action.show()
	game.dialogue.show()

func perform() -> void:
	if not near_stove() or not game.dialogue.visible or game.finished: return
	match int(state.stage):
		0:
			state.stage = 1
		1:
			if not game.states.grove.visited[1] or int(game.inventory.get("herb", 0)) < 2 or int(game.inventory.get("wood", 0)) < 2: return
			game.inventory.herb -= 2
			game.inventory.wood -= 2
			state.stage = 2
		2:
			if not safe_street() or not game.states.grove.visited[2]: return
			state.stage = 3
			game.inventory.crystal = int(game.inventory.get("crystal", 0)) + 3
			game.inventory["s1-top"] = int(game.inventory.get("s1-top", 0)) + 1
			game.rewards.announce("灶火重燃", "追归上衣 · 灵晶 ×3")
		3:
			if game.health >= 100 or int(game.inventory.get("herb", 0)) < 1: return
			game.inventory.herb -= 1
			game.health = mini(100, int(game.health) + 30)
			state.meals += 1
	game.sound_requested.emit("discovery")
	game.persistence.request_save()
	refresh()
	present()
	game._refresh_ui()

func refresh() -> void:
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func draw_world() -> void:
	if game.boss_room.active: return
	if game.region != "grove": return
	var point := Maps.site_position("grove", 0)
	if not game.visible_world().grow(180).has_point(point): return
	var canvas: Control = game.world_canvas
	var time: float = game.get_node("Weather").elapsed
	if game.main_quest.step >= 15:
		_draw_table(canvas, point, time)
	if state.stage != 3: return
	# Crop the flame above the logs to fit the brick firebox below the pot.
	var frame := floori(game.loot_glint_time * 8.0 / 1.25)
	var flame := Rect2(frame * VFX.SIZE + 33, 43, 32, 32)
	canvas.draw_texture_rect_region(VFX.texture("stove-flame"), Rect2(point - Vector2(15, 19), Vector2(20, 20)), flame)
	for x: int in [-32, 32]:
		var bowl := point + Vector2(x, -30)
		canvas.draw_rect(Rect2(bowl - Vector2(5, 0), Vector2(10, 5)), Color("#9fbab0"))
		canvas.draw_rect(Rect2(bowl - Vector2(7.5, 2.5), Vector2(15, 5)), Color("#fff1c2"))
		canvas.draw_rect(Rect2(bowl - Vector2(5, 2.5), Vector2(10, 2.5)), Color("#da9753"))
		for i in (2 if game.smooth_graphics else 4):
			var age := fposmod(time * 0.86 + i * 0.25 + x * 0.01, 1.0)
			var steam := Vector2(sin(age * 8 + x) * 4, -6 - age * 28).snapped(Vector2.ONE * 2.5)
			canvas.draw_rect(Rect2(bowl + steam, Vector2(2.5, 5)), Color("#fff0cf", 0.86 * (1 - age)))
	# Two staggered curls rise from the pot and spread as they cool.
	for i in range(0, 16, 2 if game.smooth_graphics else 1):
		var age := fposmod(time * 0.38 + float(i) / 16, 1.0)
		var drift := sin(time * 2.2 - age * 9) * (4 + age * 14) + age * 14
		var smoke := Vector2(drift, -43 - age * 112).snapped(Vector2.ONE * 2.5)
		var width := 5.0 + snappedf(age * 14, 2.5)
		var fade := smoothstep(0, 0.12, age) * (1 - age)
		canvas.draw_rect(Rect2(point + smoke - Vector2(width, 0), Vector2(width * 2, 12.5)), Color("#ffba84", 0.26 * fade))
		canvas.draw_rect(Rect2(point + smoke - Vector2(5, 2.5), Vector2(width + 2.5, 7.5)), Color("#fff0d0", 0.64 * fade))

func _draw_table(canvas: Control, point: Vector2, time: float) -> void:
	canvas.draw_texture_rect(LANTERN, Rect2(point - Vector2(94, 76), Vector2(48, 72)), false)
	# Match the 2.5 world units per pixel of the stove sprite.
	canvas.draw_set_transform(point + Vector2(50, -30), 0, Vector2.ONE * 2.5)
	canvas.draw_rect(Rect2(-1, 10, 34, 3), Color("#211b29a0"))
	for x in [2, 27]:
		canvas.draw_rect(Rect2(x, 4, 4, 8), Color("#3d242e"))
		canvas.draw_rect(Rect2(x, 5, 2, 6), Color("#865042"))
	canvas.draw_rect(Rect2(-1, -3, 34, 11), Color("#38242c"))
	canvas.draw_rect(Rect2(0, -2, 32, 9), Color("#85432b"))
	canvas.draw_rect(Rect2(0, -2, 32, 6), Color("#bc7849"))
	canvas.draw_rect(Rect2(0, 4, 32, 1), Color("#edb565"))
	# Folded letter with a red seal.
	canvas.draw_rect(Rect2(3, -3, 13, 7), Color("#764134"))
	canvas.draw_rect(Rect2(3, -4, 13, 7), Color("#ffedbf"))
	canvas.draw_line(Vector2(3, -4), Vector2(9, 0), Color("#cd8749"))
	canvas.draw_line(Vector2(9, 0), Vector2(15, -4), Color("#cd8749"))
	canvas.draw_rect(Rect2(8, -1, 3, 2), Color("#c33729"))
	# The last pair, bound with red thread, joins the bamboo holder.
	if game.main_quest.step == game.main_quest.COMPLETE:
		var glow := 0.16 + 0.04 * sin(time * 3)
		canvas.draw_circle(Vector2(23, -8), 14, Color("#ffc13e", glow))
		canvas.draw_circle(Vector2(23, -8), 9, Color("#ffda6b", glow))
		for x in [22, 25]:
			canvas.draw_rect(Rect2(x - 1, -16, 3, 15), Color("#783630"))
			canvas.draw_rect(Rect2(x, -16, 1, 15), Color("#ffe497"))
			canvas.draw_rect(Rect2(x, -16, 1, 2), Color("#fffad6"))
		canvas.draw_rect(Rect2(21, -13, 6, 3), Color("#d73121"))
		canvas.draw_rect(Rect2(22, -13, 4, 1), Color("#ff7960"))
		canvas.draw_rect(Rect2(26, -12, 2, 5), Color("#ff5036"))
	canvas.draw_rect(Rect2(19, -7, 10, 11), Color("#472f29"))
	canvas.draw_rect(Rect2(20, -6, 8, 9), Color("#9e5230"))
	canvas.draw_rect(Rect2(21, -6, 3, 9), Color("#d1833f"))
	for y in [-6, 1]:
		canvas.draw_rect(Rect2(19, y, 10, 1), Color("#eab159"))
	canvas.draw_set_transform(Vector2.ZERO)
