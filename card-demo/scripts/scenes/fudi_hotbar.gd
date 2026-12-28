extends Control
## Hand-painted 24px cells. Keep one set of key names for drawing and observations.
const SKIN := preload("res://assets/fudi/jade-hud.png")
const ART := preload("res://assets/fudi/traveler-hud.png")
const DEFAULT_ORDER := ["j", "k", "l", "u", "i", "o", "p"]
const KEYS := DEFAULT_ORDER + ["dodge", "health", "mana"]
const KEYBOARD := ["J", "K", "L", "U", "I", "O", "P", "空格", "1", "2"]
const MOUSE := ["左键", "Q", "R", "F", "3", "4", "5", "右键", "1", "2"]
const GOLD := Color("#f0ce83")
var game
# Skill IDs stay with their cooldowns. An unlearned ID reserves an empty slot.
var order: Array = DEFAULT_ORDER.duplicate()
var text: String:
	get:
		var labels := PackedStringArray()
		for key: String in order:
			if game.cooldowns.has(key): labels.append(binding(key) + " " + game.ATTACKS[key].name)
		labels.append(cap(7) + " 闪避")
		return " · ".join(labels)

static func panel(source: Rect2, margin := 0.0) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = SKIN
	skin.region_rect = source
	skin.content_margin_left = margin
	skin.content_margin_right = margin
	return skin

func _init(scene) -> void:
	game = scene
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	size = Vector2(478 if game.arena.active else 598, 75)
	position = Vector2(640 - size.x / 2, 635)

func binding(key: String) -> String:
	var slot := order.find(key)
	return MOUSE[slot] if game.mouse_combat else KEYBOARD[slot]

func cap(i: int) -> String:
	if i < order.size(): return binding(KEYS[i])
	return MOUSE[i] if game.mouse_combat else KEYBOARD[i]

func _slot(at: Vector2) -> int:
	if not Rect2(Vector2.ZERO, size).has_point(at): return order.size()
	return floori(at.x / 60.0)

func range_text(key: String) -> String:
	var move: Dictionary = game.ATTACKS[key]
	if key in ["k", "i"]:
		return "瞄准 %d   ·   飞行 %d" % [move.reach, roundi(move.speed * game.PROJECTILE_LIFETIME)]
	if key in ["o", "p"]:
		return "锁定 %d   ·   基础半径 %d" % [move.reach, move.radius]
	return "基础半径 %d" % move.radius

func _get_tooltip(at: Vector2) -> String:
	var slot := _slot(at)
	if slot >= order.size() or not game.cooldowns.has(order[slot]): return ""
	var key: String = order[slot]
	var move: Dictionary = game.ATTACKS[key]
	return "%s  %s   ·   法力 %d   ·   冷却 %s 秒\n%s\n拖到其他技能格交换位置" % [binding(key), move.name, move.mana, move.cooldown, range_text(key)]

func _get_drag_data(at: Vector2) -> Variant:
	var slot := _slot(at)
	if slot >= order.size(): return null
	return drag_skill(at, order[slot], self)

func drag_skill(_at: Vector2, key: String, source: Control) -> Variant:
	if not game.cooldowns.has(key) or game.finished: return null
	if source == self and game._paused() and (game.arena.active or not game.martial_arts.is_visible_in_tree()): return null
	var preview := TextureRect.new()
	preview.texture = icon(KEYS.find(key))
	preview.texture_filter = TEXTURE_FILTER_NEAREST
	preview.size = Vector2(48, 48)
	preview.position = -preview.size / 2
	source.set_drag_preview(preview)
	return key

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	return data is String and game.cooldowns.has(data) and _slot(at) < order.size()

func _drop_data(at: Vector2, data: Variant) -> void:
	var slot := _slot(at)
	var previous := order.find(data)
	if previous == slot: return
	order[previous] = order[slot]
	order[slot] = data
	queue_redraw()
	var expedition = game.host.game if game.arena.active else game
	if game.arena.active: expedition.skills.queue_redraw()
	expedition.martial_arts.refresh()
	expedition.sound_requested.emit("ui_scroll")
	expedition.persistence.request_save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and get_viewport().gui_is_dragging():
		queue_redraw()

static func icon(index: int) -> AtlasTexture:
	var pic := AtlasTexture.new()
	pic.atlas = ART
	pic.region = Rect2(index * 24, 0, 24, 24)
	return pic

func _caption(origin: Vector2, value: String, color: Color, height: int = 14) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, origin, value, HORIZONTAL_ALIGNMENT_CENTER, 54, height, 4, Color("#0a1c24"))
	draw_string(font, origin, value, HORIZONTAL_ALIGNMENT_CENTER, 54, height, color)

func _draw() -> void:
	var count := 8 if game.arena.active else 10
	var hover := _slot(get_local_mouse_position()) if get_viewport().gui_is_dragging() else -1
	var pulse := (1.0 + sin(game.hint_age * 12.0)) * 0.5
	draw_rect(Rect2(0, 4, size.x, 70), Color("#0b111cd2"))
	draw_rect(Rect2(4, 73, size.x - 8, 2), Color("#a97543"))
	draw_rect(Rect2(4, 2, size.x - 8, 2), Color("#ebc583"))
	for i in count:
		var key: String = order[i] if i < order.size() else KEYS[i]
		var foot := Vector2(5 + 60 * i, 6)
		var frame := Rect2(foot, Vector2(50, 50))
		var locked: bool = i < 7 and not game.cooldowns.has(key)
		var dim: bool = locked or (i < 7 and game.mana < game.ATTACKS[key].mana)
		var counter: bool = key in ["j", "u"] and not locked and game.counter_left > 0.0
		var rim := Color("#747874") if dim else Color.WHITE
		draw_texture_rect_region(SKIN, frame.grow(3), Rect2(172 if counter else 142, 56, 28, 28), rim)
		if i == hover and i < order.size():
			draw_rect(frame.grow(2), GOLD, false, 3)
		if not locked:
			draw_texture_rect_region(ART, frame.grow(-3), Rect2(KEYS.find(key) * 24, 0, 24, 24), Color("#566571") if dim else Color.WHITE)
		var remaining := 0.0
		var duration := 1.0
		if i < 7 and not locked:
			remaining = game.cooldowns[key]
			duration = game.ATTACKS[key].cooldown
		elif i == 7:
			duration = game.dodge_cooldown()
			remaining = duration - game.dodge_age
		if remaining > 0.0:
			var cover := frame
			cover.size.y = ceilf(50.0 * minf(remaining / duration, 1.0))
			draw_rect(cover, Color("#06121bcf"))
			_caption(foot + Vector2(-2, 32), "%.1f" % remaining, Color.WHITE, 18)
		if i >= 8 and game.supplies != null:
			_caption(foot + Vector2(10, 45), str(game.supplies.quick_count(key)), Color.WHITE)
		if remaining <= 0 and not dim:
			draw_rect(Rect2(foot.x+17, foot.y-1, 16, 2), Color("#9bffe1" if i == 7 else "#ffe4a0"))
		if counter:
			draw_rect(frame.grow(2), Color(1.0, 0.78, 0.24, 0.4 + 0.6 * pulse), false, 2)
			draw_rect(Rect2(foot + Vector2(44 * pulse, -2), Vector2(6, 3)), Color.WHITE)
		_caption(foot + Vector2(-2, 65), MOUSE[i] if game.mouse_combat else KEYBOARD[i], Color("#a7b9ad") if locked else GOLD)
