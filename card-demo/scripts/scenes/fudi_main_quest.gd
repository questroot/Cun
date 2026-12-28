extends Node

const Text = preload("res://scripts/scenes/fudi_main_text.gd")
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Catalog = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const NAMES := {"zhu-shen":"祝婶", "a-jian":"阿缄", "wen-yan":"温砚", "lu-jianwei":"陆见微", "shi-yi":"拾一"}
const TITLE := "第十一双筷子"
const RETURN := 30
const COMPLETE := 31
const ECHO_TIME := 1.1

var game
var step := -1
var active: bool:
	get: return step >= 0 and step < COMPLETE
var reviewing := false
var pages: Array
var page := 0
var layout: HBoxContainer
var portrait: TextureRect
var heading: Label
var speaker: Label
var line: Label
var counter: Label
var accept_button: Button
var next_button: Button
var close_button: Button
var record_close: Button
var original_rect: Rect2
var site_echoes: Array[Dictionary] = []

func _ready() -> void:
	game = get_parent()
	original_rect = game.dialogue.get_rect()
	var stack: VBoxContainer = game.dialogue.get_child(0)
	record_close = stack.get_child(1)
	layout = HBoxContainer.new()
	layout.name = "MainQuest"
	layout.add_theme_constant_override("separation", 28)
	stack.add_child(layout)
	stack.move_child(layout, 0)
	layout.hide()
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(256, 320)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layout.add_child(portrait)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	layout.add_child(column)
	heading = UI.label("", 18, Color("#a8cfc7"))
	column.add_child(heading)
	speaker = UI.label("", 27, Color("#ffda95"))
	column.add_child(speaker)
	line = UI.label("", 23)
	line.size.x = 760
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(line)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	counter = UI.label("", 16, Color("#a8cfc7"))
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(counter)
	close_button = UI.button("", func() -> void: game.dialogue.hide())
	buttons.add_child(close_button)
	accept_button = UI.button("接取主线", _accept)
	buttons.add_child(accept_button)
	next_button = UI.button("", _next)
	buttons.add_child(next_button)
	for button: Button in [accept_button, next_button]:
		var skin := button.get_theme_stylebox("normal") as StyleBoxFlat
		skin.bg_color = Color("#724726")
		skin.border_color = Color("#e7b46c")
		button.add_theme_color_override("font_color", Color("#fff1bf"))
	game.dialogue.visibility_changed.connect(_restore)
	game.world_canvas.draw.connect(_draw_echoes)

func target() -> Dictionary:
	if not active: return {}
	var region := "grove"
	var site := 0
	var label := "旧灶台 · 带拾一回去见祝婶"
	if step < RETURN:
		region = Text.CHAPTERS[step / 3].region
		site = step % 3
		label = "第%d章 · 调查%s" % [step / 3 + 1, Maps.MAPS[region].sites[site][0]]
	return {"region":region, "point":Maps.site_position(region, site), "label":label}

func summary() -> String:
	var lines := PackedStringArray(["[color=#ffda95]主线 · %s[/color]" % TITLE])
	if step < 0:
		lines.append("青岚灶街 · 旧灶台 · 找祝婶接取主线  [E]")
	elif step == COMPLETE:
		lines.append("已完结 · 拾一在灶街签收了那双筷子。")
	else:
		var goal := target()
		lines.append("%s · %s  [E]" % [Catalog.REGIONS[goal.region].name, goal.label])
	for i in range(mini(step, RETURN) / 3):
		var chapter: Dictionary = Text.CHAPTERS[i]
		lines.append("[color=#a9c5b7]第%d章 · %s[/color]\n%s" % [i + 1, chapter.title, chapter.recap])
	return "\n".join(lines)

func scene_name(index: int) -> String:
	if index < 0: return "序章 · 祝婶的托付"
	if index == RETURN: return "尾声 · 旧灶台"
	var chapter: Dictionary = Text.CHAPTERS[index / 3]
	return "第%d章 · %s · %s" % [index / 3 + 1, chapter.title, Maps.MAPS[chapter.region].sites[index % 3][0]]

func present(index: int) -> void:
	if step < 0:
		if game.region == "grove" and index == 0: _open(step)
		return
	if step == COMPLETE: return
	var goal := target()
	if game.region == goal.region and Maps.site_position(game.region, index) == goal.point:
		_open(step)

func replay(index: int) -> void:
	if index < -1 or index >= step: return
	reviewing = true
	game.journal.hide()
	_open(index)

func _open(index: int) -> void:
	if index < 0:
		pages = [["zhu-shen", Text.PROLOGUE]]
	elif index == RETURN:
		pages = Text.ENDING
	else:
		pages = Text.CHAPTERS[index / 3].scenes[index % 3]
	page = 0
	heading.text = ("回看" if reviewing else "主线") + " · " + TITLE + "    " + scene_name(index)
	accept_button.visible = step < 0
	next_button.visible = not accept_button.visible
	close_button.text = "返回委托  Esc" if reviewing else ("先不接  E / Esc" if step < 0 else "暂离  Esc")
	record_close.hide()
	game.dialogue_text.visible = not reviewing
	layout.show()
	_show_page()
	var height := 356 if reviewing else (596 if game.story.action.visible else 534)
	game.dialogue.position = Vector2(100, (720 - height) * 0.5)
	game.dialogue.set_deferred("size", Vector2(1080, height))
	game.dialogue.show()

func _show_page() -> void:
	var id: String = pages[page][0]
	portrait.texture = load("res://assets/characters/fudi-portraits/%s.png" % id)
	speaker.text = NAMES[id] if NAMES.has(id) else game.npcs.DEFINITIONS[id].name
	line.text = pages[page][1]
	counter.text = "十章 · 三十处调查 · 尾声" if step < 0 else "%d / %d" % [page + 1, pages.size()]
	if page + 1 < pages.size():
		next_button.text = "继续  E"
	elif reviewing:
		next_button.text = "结束回看  E"
	else:
		next_button.text = "完成主线  E" if step == RETURN else "记入委托  E"

func _accept() -> void:
	step = 0
	game.book.set_tracked("main")
	_open(step)

func _next() -> void:
	if not advance(): game.dialogue.hide()

func advance() -> bool:
	if not layout.visible or step < 0: return false
	if page + 1 < pages.size():
		page += 1
		_show_page()
		return true
	if not reviewing:
		var site := Maps.site_position(game.region, step % 3)
		step += 1
		if step < COMPLETE: _light_site(site)
		if step == COMPLETE:
			game.rewards.announce("主线完结", TITLE)
			if game.book.tracked == "main": game.book.tracked = ""
		elif step % 3 == 0:
			game.rewards.announce("第%d章完成" % (step / 3), Text.CHAPTERS[step / 3 - 1].title)
		game.book.update_tracking()
		game.world_canvas.queue_redraw()
		game.persistence.request_save()
	return false

func _light_site(site: Vector2) -> void:
	var goal := target()
	var destination: Vector2 = goal.point
	if goal.region != game.region:
		# Chapters run clockwise. Refuge and Snowridge use this gate for the first of two hops.
		var region: Dictionary = Maps.MAPS[game.region]
		destination = region.exits[1][1] * region.size
	site_echoes.append({"point": site, "direction": site.direction_to(destination), "left": ECHO_TIME})
	game.sound_requested.emit("chime")

func tick(delta: float) -> void:
	for i in range(site_echoes.size() - 1, -1, -1):
		site_echoes[i].left -= delta
		if site_echoes[i].left <= 0: site_echoes.remove_at(i)

func _draw_echoes() -> void:
	var canvas: Control = game.world_canvas
	for echo: Dictionary in site_echoes:
		var progress := 1.0 - float(echo.left) / ECHO_TIME
		var center: Vector2 = echo.point - Vector2(0, 34)
		var direction: Vector2 = echo.direction
		var radius := lerpf(18, 96, 1 - pow(1 - progress, 3))
		var glow := Color("#ffba48", (1 - progress) * 0.22)
		# Foreshorten the ring so even its outer edge stays above the interaction label.
		canvas.draw_set_transform(center, 0, Vector2(1, 0.5))
		canvas.draw_circle(Vector2.ZERO, radius * 0.78, glow)
		canvas.draw_arc(Vector2.ZERO, radius, 0, TAU, 44, glow, 9)
		canvas.draw_arc(Vector2.ZERO, radius, 0, TAU, 44, Color("#ffe299", 1 - progress), 3)
		canvas.draw_set_transform(Vector2.ZERO)
		for i in 7:
			var t := progress - 0.055 * i
			if t <= 0.0: continue
			var point := center + direction * (180 * t) + direction.orthogonal() * sin(8 * t + i * 2.4) * 20
			point = point.snapped(Vector2.ONE * 2.5)
			var alpha := smoothstep(0, 0.08, t) * smoothstep(0, 0.25, 1 - progress)
			canvas.draw_circle(point, 9, Color("#ffb328", alpha * 0.24))
			canvas.draw_rect(Rect2(point - Vector2(2.5, 2.5), Vector2(5, 5)), Color("#fff4a2", alpha))

func _restore() -> void:
	if game.dialogue.visible or not layout.visible: return
	layout.hide()
	record_close.show()
	game.dialogue_text.show()
	game.dialogue.position = original_rect.position
	game.dialogue.set_deferred("size", original_rect.size)
	if reviewing:
		reviewing = false
		game.journal.show()
		game.book.tabs.grab_focus()
