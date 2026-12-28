extends CanvasLayer
## One reward per expedition. Track each finished game separately for the codex.
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Art = preload("res://scripts/scenes/fudi_material_art.gd")
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const GOLD := Color("#ffda87")
const MINT := Color("#82e2c7")
const PAPER := Color("#f6f1da")
const DIM := Color("#a3bfbd")
const REWARD := 2
const POINTS := [1, 5, 10, 20, 50, 100, 200, 300, 400, 500, 750, 1000, 2500,
	5000, 7500, 10000, 15000, 25000, 50000, 75000, 100000, 200000, 300000, 500000, 750000, 1000000]
const OPEN_COUNTS := [6, 5, 4, 3, 2, 1, 1, 1, 1]
const TEAMS := ["青竹行", "鸣铁坊", "流萤社", "琉璃阁", "归帆号"]
const HOUSES := ["grove", "quarry", "post", "archive", "wetland"]
const SPECIALS := [0, 2, 6, 3, 9]
const PRICES := [85, 15, 90, 110, 20, 65, 90, 10, 45, 95, 300]
const ROUNDS := 3

var game
var board := Control.new()
var rewarded := false
enum Game { BOXES = 1, TEAMS = 2 }
var completed := 0
var actions: Array[Button] = []
var boxes: Array
var held := -1
var opened: Array[int] = []
var round_no: int
var left: int
var offer: int
var team: int
var totals: Array[int] = []
var lots: Array[Dictionary] = []
var revealed: int

func _init() -> void:
	hide()

func _ready() -> void:
	game = get_parent()
	layer = 120
	var shade := ColorRect.new()
	shade.color = Color("#06101dda")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	board.position = Vector2(60, 36)
	board.size = Vector2(1160, 648)
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shade.add_child(board)

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey: return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo: return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_ESCAPE:
		hide()
		return
	var focus := board.get_viewport().gui_get_focus_owner()
	if focus not in actions: focus = actions[1]
	match key:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			focus.pressed.emit()
		KEY_TAB:
			var step := -1 if event.shift_pressed else 1
			actions[posmod(actions.find(focus) + step, actions.size())].grab_focus()
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			const DIRECTIONS := {KEY_LEFT: SIDE_LEFT, KEY_RIGHT: SIDE_RIGHT, KEY_UP: SIDE_TOP, KEY_DOWN: SIDE_BOTTOM}
			var next := focus.find_valid_focus_neighbor(DIRECTIONS[key])
			if next in actions: next.grab_focus()

func _panel(rect: Rect2, fill: Color, border: Color) -> void:
	var node := Panel.new()
	var style := UI.hud_panel(fill)
	style.border_color = border
	node.add_theme_stylebox_override("panel", style)
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(node)

func _text(rect: Rect2, value: String, font: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var node := UI.label(value, font, color)
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.position = rect.position
	node.size = rect.size
	board.add_child(node)

func _button(rect: Rect2, value: String, action: Callable, gold := false) -> void:
	var node := Button.new()
	node.text = value
	node.add_theme_font_size_override("font_size", 18)
	node.pressed.connect(action)
	node.position = rect.position
	node.size = rect.size
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := UI.hud_panel(Color("#224348") if gold else Color("#1b333d"))
		style.border_color = Color("#d6a85e") if gold else Color("#40656b")
		if state == "hover" or state == "pressed": style.bg_color = Color("#335e5c")
		if state == "focus":
			style.draw_center = false
			style.border_color = MINT
			style.set_border_width_all(2)
		node.add_theme_stylebox_override(state, style)
	node.add_theme_color_override("font_color", GOLD if gold else PAPER)
	board.add_child(node)
	actions.append(node)
	if actions.size() == 2: node.grab_focus()

func _picture(texture: Texture2D, rect: Rect2, pop := false) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	board.add_child(node)
	if pop:
		node.pivot_offset = rect.size * 0.5
		node.scale = Vector2.ONE * 0.6
		node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return node

func _prop(index: int, rect: Rect2, pop := false) -> void:
	var icon := AtlasTexture.new()
	icon.atlas = Art.PROPS
	icon.region = Rect2(index * 48, 0, 48, 48)
	_picture(icon, rect, pop)

func _page(title: String, hint: String) -> void:
	for child in board.get_children():
		child.hide()
		child.queue_free()
	actions.clear()
	_panel(Rect2(0, 0, 1160, 648), Color("#10232d"), Color("#bb9863"))
	_panel(Rect2(8, 8, 1144, 632), Color("#00000000"), Color("#385157"))
	_prop(Art.Prop.CAMP, Rect2(20, 10, 68, 68))
	_text(Rect2(94, 20, 260, 44), title, 29, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Rect2(94, 61, 760, 28), hint, 17, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Rect2(700, 26, 265, 34), "本轮首奖已领  ·  仅计分" if rewarded else "本轮首次完成  +%d 灵晶" % REWARD, 17, MINT)
	_button(Rect2(982, 25, 148, 48), "离开  Esc", hide)

func open() -> void:
	game.dialogue.hide()
	show()
	_page("篝火游局", "休息点小游戏   /   十域共用一份首奖，任选一局完成即可。")
	_button(Rect2(34, 110, 532, 434), "", _start_boxes)
	_button(Rect2(594, 110, 532, 434), "", _choose_team)
	_picture(Art.BUILDINGS.refuge, Rect2(105, 128, 390, 200)).modulate = Color("#9da9a9")
	_picture(Art.CHESTS.normal_closed, Rect2(143, 200, 132, 132))
	_picture(Art.CHESTS.normal_closed, Rect2(325, 200, 132, 132))
	_picture(Art.CHESTS.mutated_cleared, Rect2(210, 178, 180, 180), true)
	_picture(Art.BUILDINGS.wetland, Rect2(662, 127, 396, 207))
	_picture(Art.CHESTS.normal_open, Rect2(789, 207, 142, 142), true)
	for i in 4: _prop([0, 3, 9, 2][i], Rect2([663, 729, 899, 968][i], 253, 88, 88))
	for side in 2:
		var x := 34 + side * 560
		_text(Rect2(x, 359, 532, 46), ["二十六匣", "开箱大乱斗"][side], 31, GOLD)
		_text(Rect2(x, 409, 532, 34), ["保留一箱，逐轮开箱，争取百万高分。", "选商队，看货挑仓，三轮比净收益。"][side], 19, PAPER)
		_text(Rect2(x, 466, 532, 36), ["选箱入局   ›", "选择商队   ›"][side], 20, MINT)
	_text(Rect2(24, 566, 1112, 48), "点击选择，或用方向键和回车操作    ·    不消耗物资    ·    中途离开不保留本局进度", 17, DIM)

func _finish(which: Game, replay: Callable) -> void:
	var message := "本轮首奖已领取，再玩只计分"
	var first_clear := (completed & which) == 0
	completed |= which
	if not rewarded:
		rewarded = true
		game.inventory.crystal += REWARD
		game.rewards.announce("篝火游局", "灵晶 +%d" % REWARD)
		message = "首次完成，获得 %d 灵晶" % REWARD
	if first_clear: game.persistence.request_save()
	game.sound_requested.emit("camp_deal")
	_text(Rect2(32, 566, 600, 44), message, 20, MINT, HORIZONTAL_ALIGNMENT_LEFT)
	_button(Rect2(710, 565, 195, 50), "再来一局", replay, true)
	_button(Rect2(923, 565, 200, 50), "换个玩法", open)

func _start_boxes() -> void:
	boxes = POINTS.duplicate()
	boxes.shuffle()
	held = -1
	opened.clear()
	round_no = 0
	left = OPEN_COUNTS[0]
	_show_boxes()

func _pick(index: int) -> void:
	if held == -1:
		held = index
		game.sound_requested.emit("pickup")
	else:
		opened.append(index)
		left -= 1
		game.sound_requested.emit("camp_deal")
		if left == 0:
			var sum := 0
			for i in boxes.size():
				if i not in opened: sum += boxes[i]
			offer = roundi(sum * (0.55 + round_no * 0.05) / (boxes.size() - opened.size()))
	_show_boxes()

func _decline() -> void:
	round_no += 1
	if round_no < OPEN_COUNTS.size(): left = OPEN_COUNTS[round_no]
	_show_boxes()

func _show_boxes() -> void:
	var final := round_no == OPEN_COUNTS.size()
	var hint := "先挑一箱留给自己。每轮开完指定数量的其他箱子，掌柜会出价收购你的箱子。"
	if held >= 0:
		hint = "自留 %02d 号   /   每次开出的分数都会被剔除。报价按未开箱均分和轮次计算。" % (held + 1)
	_page("二十六匣", hint)
	_panel(Rect2(836, 105, 294, 426), Color("#0a1b24"), Color("#365059"))
	_text(Rect2(840, 113, 286, 36), "剩余分值  ·  %d 箱" % (26 - opened.size()), 18, GOLD)
	for i in POINTS.size():
		var value: int = POINTS[i]
		var x := 850 if i < 13 else 990
		var y := 156 + (i % 13) * 28
		var ink := MINT if i < 13 else GOLD
		if boxes.find(value) in opened:
			ink = Color("#597277")
			_panel(Rect2(x + 21, y + 14, 84, 1), ink, ink)
		_text(Rect2(x, y, 126, 27), str(value), 17, ink)
	var other := -1
	for i in boxes.size():
		var x := 30 + (i % 7) * 113 + (113 if i >= 21 else 0)
		var y := 105 + floori(i / 7.0) * 108
		var rect := Rect2(x, y, 104, 101)
		var is_open := i in opened
		var own := i == held
		if not is_open and not own:
			other = i
			if left > 0: _button(rect, "", _pick.bind(i))
		if own or is_open or left == 0:
			_panel(rect, Color("#293f40") if own else Color("#0d1f29"), GOLD if own else Color("#2a454c"))
		var recent: bool = is_open and i == opened.back()
		var icon: Texture2D = Art.CHESTS.mutated_cleared if own else Art.chest_texture(false, "opened" if is_open else "closed")
		var picture := _picture(icon, Rect2(x + 20, y + 3, 64, 64), recent)
		if is_open and not recent: picture.modulate = Color("#798889")
		var tag := "%02d" % (i + 1)
		if own: tag = "留  " + tag
		if is_open: tag = str(boxes[i])
		_text(Rect2(x, y + 65, 104, 29), tag, 17, GOLD if own or recent else (DIM if is_open else PAPER))
	var prompt := "选中一箱，作为你的自留箱"
	if final:
		prompt = "最后两箱    ·    选定后立即揭晓"
		_button(Rect2(645, 559, 226, 55), "保留 %02d 号" % (held + 1), _boxes_result.bind(held, other), true)
		_button(Rect2(888, 559, 236, 55), "换成 %02d 号" % (other + 1), _boxes_result.bind(other, other))
	elif left == 0:
		prompt = "第 %d 轮    掌柜报价    %d 分" % [round_no + 1, offer]
		_button(Rect2(645, 559, 226, 55), "接受报价", _boxes_result.bind(-1, other), true)
		_button(Rect2(888, 559, 236, 55), "继续开箱" if round_no + 1 < OPEN_COUNTS.size() else "拒绝，选最后一箱", _decline)
	elif held >= 0:
		prompt = "第 %d / 9 轮     再开 %d 箱" % [round_no + 1, left]
		if not opened.is_empty(): prompt += "     上一箱  %d 分" % boxes[opened.back()]
	_text(Rect2(34, 557, 595, 54), prompt, 23, GOLD, HORIZONTAL_ALIGNMENT_LEFT)

func _boxes_result(choice: int, other: int) -> void:
	var sale := choice == -1
	var score: int = offer if sale else boxes[choice]
	_page("二十六匣", "已接受掌柜的报价" if sale else ("坚持自留箱" if choice == held else "最后一刻换箱"))
	_picture(Art.CHESTS.mutated_open, Rect2(452, 99, 256, 256), true)
	_text(Rect2(0, 356, 1160, 70), "本局得分    %d" % score, 42, GOLD)
	var detail := "自留 %02d 号  ·  %d 分" % [held + 1, boxes[held]]
	if sale: detail += "       报价差额  %+d 分" % (offer - boxes[held])
	else: detail += "       另一箱 %02d 号  ·  %d 分" % [other + 1, boxes[other]]
	_text(Rect2(0, 445, 1160, 44), detail, 22, PAPER)
	_finish(Game.BOXES, _start_boxes)

func _item(index: int) -> String:
	return Catalog.MATERIALS[Art.RESOURCES[index]].name

func _choose_team() -> void:
	_page("开箱大乱斗", "五支商队各收一仓。选一支代表你出战，专长物品估价翻倍，三轮累计净收益最高者获胜。")
	for i in 5:
		var x := 34 + i * 222
		_button(Rect2(x, 123, 204, 392), "", _join.bind(i))
		_picture(Art.BUILDINGS[HOUSES[i]], Rect2(x + 10, 141, 184, 134))
		_text(Rect2(x, 282, 204, 46), TEAMS[i], 25, GOLD)
		_prop(SPECIALS[i], Rect2(x + 54, 330, 96, 96))
		_text(Rect2(x, 434, 204, 43), _item(SPECIALS[i]) + " ×2", 19, MINT)
	_text(Rect2(20, 553, 1120, 53), "每仓一件明货、两件盲货。逐件估价，扣除收仓成本，所有盈亏只计入本局分数。", 19, PAPER)

func _join(index: int) -> void:
	team = index
	totals.resize(5)
	totals.fill(0)
	round_no = 0
	_deal()

func _deal() -> void:
	round_no += 1
	lots.clear()
	var fronts := [0, 2, 3, 6, 9, 5, 1, 4, 8]
	fronts.shuffle()
	for i in 5:
		# Each seal hints at a pool, never the exact contents.
		var fine := i % 2 == 1
		var pool := [7, 2, 9, 3, 10] if fine else [0, 1, 4, 5, 6, 8]
		var goods := [fronts[i], pool.pick_random(), pool.pick_random()]
		var cost := roundi(PRICES[goods[0]] * 0.8) + (232 if fine else 82) + randi_range(-20, 20)
		lots.append({"goods": goods, "fine": fine, "cost": cost})
	lots.shuffle()
	_page("开箱大乱斗", "第 %d / %d 轮   ·   你是%s，%s翻倍。挑一仓，余下四仓由对手抽取。" % [round_no, ROUNDS, TEAMS[team], _item(SPECIALS[team])])
	_standings()
	for i in 5:
		var x := 34 + i * 222
		var lot := lots[i]
		var item: int = lot.goods[0]
		_button(Rect2(x, 188, 204, 344), "", _take.bind(i))
		_text(Rect2(x, 202, 204, 33), "紫封仓" if lot.fine else "朱漆仓", 20, Color("#d8b1ff") if lot.fine else GOLD)
		_picture(Art.chest_texture(lot.fine, "closed"), Rect2(x + 38, 230, 128, 128))
		_prop(item, Rect2(x + 67, 332, 70, 70))
		_text(Rect2(x, 399, 204, 37), "%s  %d 分" % [_item(item), _price(team, item)], 18, MINT if item == SPECIALS[team] else PAPER)
		_text(Rect2(x, 456, 204, 45), "收仓  −%d" % lot.cost, 21, GOLD)
	_text(Rect2(26, 552, 1108, 62), "明货已计专长加成    ·    另有两件盲货，朱漆每件 15–90 分，紫封每件 10–300 分，专长另算", 18, DIM)

func _price(owner: int, item: int) -> int:
	return PRICES[item] * (2 if item == SPECIALS[owner] else 1)

func _rank(index: int) -> int:
	var rank := 1
	for score in totals:
		if score > totals[index]: rank += 1
	return rank

func _standings() -> void:
	for i in 5:
		var x := 34 + i * 222
		var ink := MINT if i == team else DIM
		_panel(Rect2(x, 106, 204, 63), Color("#0c1b25"), ink if i == team else Color("#364854"))
		_text(Rect2(x, 110, 204, 27), ("你 · " if i == team else "") + TEAMS[i], 17, ink)
		var place := _rank(i)
		_text(Rect2(x, 136, 204, 28), "第 %d 名   ·   %d 分" % [place, totals[i]], 17, GOLD if place == 1 and totals.max() != totals.min() else PAPER)

func _take(index: int) -> void:
	var choice := lots.pop_at(index) as Dictionary
	lots.shuffle()
	lots.insert(team, choice)
	revealed = 0
	_reveal()

func _reveal() -> void:
	revealed += 1
	var done := revealed == 3
	var over := done and round_no == ROUNDS
	if not over: game.sound_requested.emit("camp_deal")
	for i in 5:
		var lot := lots[i]
		if revealed == 1: lot.net = -lot.cost
		lot.net += _price(i, lot.goods[revealed - 1])
		if done: totals[i] += lot.net
	var title := "第 %d / %d 轮   ·   揭晓 %d / 3 件   ·   上方为累计净收益，每轮全开后入账。" % [round_no, ROUNDS, revealed]
	if over:
		title = "三轮结束    %s累计 %d 分，排名第 %d。最高净收益 %d 分。" % [TEAMS[team], totals[team], _rank(team), totals.max()]
	_page("开箱大乱斗", title)
	_standings()
	for i in 5:
		var lot := lots[i]
		var x := 34 + i * 222
		_panel(Rect2(x, 188, 204, 344), Color("#203e43") if i == team else Color("#162d37"), MINT if i == team else Color("#38525a"))
		_text(Rect2(x, 199, 204, 35), "收仓  −%d" % lot.cost, 18, DIM)
		for slot in 3:
			var y := 241 + slot * 69
			if slot < revealed:
				var item: int = lot.goods[slot]
				_prop(item, Rect2(x + 6, y, 64, 64), slot == revealed - 1)
				var name := _item(item) + (" ×2" if item == SPECIALS[i] else "")
				_text(Rect2(x + 68, y, 126, 64), "%s\n+%d" % [name, _price(i, item)], 17, MINT if item == SPECIALS[i] else PAPER)
			else:
				_picture(Art.chest_texture(lot.fine, "closed"), Rect2(x + 70, y, 64, 64))
		_text(Rect2(x, 462, 204, 43), "本轮  %+d" % lot.net, 21, GOLD if lot.net >= 0 else Color("#ffad97"))
	if over:
		_finish(Game.TEAMS, _choose_team)
	elif done:
		_button(Rect2(445, 558, 270, 56), "下一轮挑仓", _deal, true)
	else:
		_button(Rect2(445, 558, 270, 56), "揭开第 %d 件" % (revealed + 1), _reveal, true)
