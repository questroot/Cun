extends Node
## Resolve the reward before the first saw pass. Closing the bench only skips the animation.
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Gems = preload("res://scripts/scenes/fudi_gems.gd")
const BENCH := preload("res://assets/fudi/gem-cut.png")
const SPIN := preload("res://assets/fudi/gem-turn.png")
const ICONS := preload("res://assets/fudi/gems.png")
const TINT := ["#ff6951", "#50ffc7", "#ffbc51", "#69ccff", "#fe78ff"]
const CUT_TIME := 1.86

var game
var layout := HBoxContainer.new()
var stage := Control.new()
var stock := UI.label("", 19, Color("#f3d68b"))
var title := UI.label("", 25, Color("#ffdf98"))
var hint := UI.label("", 17)
var cut_button: Button
var mount_button: Button
var previous: Rect2
var result := ""
var elapsed := 0.0

func _ready() -> void:
	game = get_parent()
	set_process(false)
	layout.hide()
	layout.add_theme_constant_override("separation", 26)
	game.dialogue.add_child(layout)
	game.dialogue.hidden.connect(_close)
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.custom_minimum_size = Vector2(424, 328)
	stage.draw.connect(_draw)
	layout.add_child(stage)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 12)
	layout.add_child(info)
	var merchant := HBoxContainer.new()
	var portrait := TextureRect.new()
	portrait.texture = game.jeweler.ART
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	merchant.add_child(portrait)
	var labels := VBoxContainer.new()
	labels.add_child(UI.label("赤岩钟楼  /  宝石商人 · 琢玉", 17, Color("#9adecb")))
	labels.add_child(stock)
	merchant.add_child(labels)
	info.add_child(merchant)
	info.add_child(HSeparator.new())
	info.add_child(title)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.y = 56
	info.add_child(hint)
	var odds := HBoxContainer.new()
	odds.add_theme_constant_override("separation", 6)
	for i in Gems.TYPES.size():
		var item: Dictionary = Gems.TYPES.values()[i]
		var cell := AtlasTexture.new()
		cell.atlas = ICONS
		cell.region = Rect2((1 + i) * 48, 0, 48, 48)
		var icon := TextureRect.new()
		icon.texture = cell
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.tooltip_text = item.name + " · " + item.hint
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(icon)
		var label := UI.label("%s\n%d%%" % [item.name, item.chance], 15, Color(TINT[i]))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
		odds.add_child(box)
	info.add_child(odds)
	info.add_spacer(false)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	cut_button = UI.button("切割原石", cut)
	mount_button = UI.button("去镶嵌", _mount)
	actions.add_child(cut_button)
	actions.add_child(mount_button)
	actions.add_child(UI.button("离开  Esc", game.dialogue.hide))
	info.add_child(actions)

func open() -> void:
	previous = Rect2(game.dialogue.position, game.dialogue.size)
	game.dialogue.get_child(0).hide()
	layout.show()
	game.dialogue.position = Vector2(162, 148)
	game.dialogue.size = Vector2(956, 424)
	result = ""
	_refresh()
	game.dialogue.show()
	stage.queue_redraw()
	game.model.update_movement(Vector2.ZERO, 0)

func _close() -> void:
	if not layout.visible: return
	set_process(false)
	layout.hide()
	game.dialogue.get_child(0).show()
	game.dialogue.position = previous.position
	game.dialogue.set_deferred("size", previous.size)

func _mount() -> void:
	game.dialogue.hide()
	game.equipment.open()
	game.equipment.show_view("gems")
	if result != "":
		game.equipment.gem_view.gem = result
		game.equipment.gem_view.refresh()

func _refresh() -> void:
	var gems: Gems = game.equipment.gems
	stock.text = "原石 × %d    ·    每次消耗 1 枚" % gems.rough
	var busy := result != "" and elapsed < CUT_TIME
	cut_button.disabled = busy or gems.rough == 0
	mount_button.disabled = busy
	title.modulate = Color.WHITE
	if result.is_empty():
		title.text = "选一枚原石，看看石心。"
		hint.text = "击碎矿脉有 30% 机会发现原石。\n我替你开石，不收灵晶。"
		cut_button.text = "切割原石"
	elif busy:
		title.text = "沿着晶纹下刀…"
		hint.text = "成品会收入宝石袋。\n离开切割台也能在装备栏查看。"
		cut_button.text = "切割中…"
	else:
		var item: Dictionary = Gems.TYPES[result]
		title.text = ("特殊宝石  ·  " if result in ["tide", "ember"] else "切得  ·  ") + item.name
		title.modulate = Color(TINT[Gems.TYPES.keys().find(result)])
		hint.text = item.hint + "。\n已收入宝石袋，可在装备栏镶嵌。"
		cut_button.text = "再切一枚"

func cut() -> void:
	if cut_button.disabled: return
	result = game.equipment.gems.cut()
	elapsed = 0.0
	game.persistence.request_save()
	game.sound_requested.emit("mechanism")
	_refresh()
	set_process(true)
	stage.queue_redraw()

func _process(delta: float) -> void:
	var before := elapsed
	elapsed += delta
	if before < 0.85 and elapsed >= 0.85:
		game.sound_requested.emit("pot_break")
	if before < CUT_TIME and elapsed >= CUT_TIME:
		game.sound_requested.emit("discovery")
		_refresh()
	stage.queue_redraw()

func _draw() -> void:
	var frame := 0 if result.is_empty() else mini(31, 1 + floori(elapsed * 30.0 / CUT_TIME))
	var top := roundf((stage.size.y - 328) * 0.5)
	var at := Vector2(0, top)
	stage.draw_texture_rect_region(BENCH, Rect2(at, Vector2(424,328)), Rect2(frame % 8 * 212, frame / 8 * 164, 212, 164))
	if frame != 31: return
	var slot := Gems.TYPES.keys().find(result)
	var color := Color(TINT[slot])
	var time := elapsed - CUT_TIME
	var center := at + Vector2(212, 155 + 5 * sin(time * 3))
	var progress := clampf(time * 2.6, 0, 1)
	for i in range(12, 0, -1):
		stage.draw_circle(center, i * 11, Color(color, 0.055))
	stage.draw_ellipse(at + Vector2(212, 230), 58, 11, Color(color, 0.38))
	var size := Vector2.ONE * (160 + 22 * sin(progress * PI))
	stage.draw_texture_rect_region(SPIN, Rect2((center - size * 0.5).round(), size), Rect2((floori(time * 12) % 24) * 80, slot * 80, 80, 80))
	for i in 12:
		var dir := Vector2.from_angle(TAU*i/12.0 + time * 0.23)
		var point := (center + dir * (82 + progress * 25 + 8 * sin(i + time * 3))).round()
		var r := 4 + 3 * sin(time * 5 + i)
		stage.draw_line(point - dir * (1-progress) * 55, point, Color(color,1-progress),3)
		stage.draw_rect(Rect2(point - Vector2(1,r), Vector2(2,r*2)),color)
		stage.draw_rect(Rect2(point - Vector2(r,1), Vector2(r*2,2)),Color.WHITE)
