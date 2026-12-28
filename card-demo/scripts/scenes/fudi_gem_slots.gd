extends VBoxContainer

const Gems = preload("res://scripts/scenes/fudi_gems.gd")
const Catalog = preload("res://scripts/scenes/equipment_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const SHEET := preload("res://assets/fudi/gems.png")
const GOLD := Color("#f4daa0")

var gear
var icons := {}
var slot_buttons := {}
var slot_icons := {}
var gem_buttons := {}
var summary := UI.label("", 20, GOLD)
var preview := UI.label("", 19, GOLD)
var notice := UI.label("", 16, Color("#a6d5c6"))
var socket_button: Button
var unsocket_button: Button
var slot := "weapon"
var gem := "ruby"

func build(owner_gear) -> void:
	gear = owner_gear
	hide()
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	texture_filter = TEXTURE_FILTER_NEAREST
	var index := 0
	for id: String in ["rough"] + Gems.TYPES.keys():
		var icon := AtlasTexture.new()
		icon.atlas = SHEET
		icon.region = Rect2(index * 48, 0, 48, 48)
		icons[id] = icon
		index += 1

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	add_child(header)
	gear._art(header, icons.rough, Vector2(48, 48))
	summary.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(summary)
	header.add_child(UI.label("赤岩钟楼休息点附近，找宝石商人「琢玉」免费切割原石。", 16, Color("#b4d7c8")))
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 20)
	add_child(columns)
	var slots := VBoxContainer.new()
	slots.custom_minimum_size.x = 440
	slots.add_theme_constant_override("separation", 7)
	columns.add_child(slots)
	slots.add_child(UI.label("镶嵌部位    ·    每个部位一孔", 18, Color("#b4d7c8")))
	for key: String in Gems.SLOTS:
		var button := _choice(slots, func() -> void:
			slot = key
			refresh())
		slot_buttons[key] = button
		var icon: TextureRect = gear._art(button, null, Vector2(48, 48))
		icon.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
		icon.offset_top = -24
		icon.offset_bottom = 24
		icon.offset_left = -68
		icon.offset_right = -20
		slot_icons[key] = icon
	var bag := VBoxContainer.new()
	bag.size_flags_horizontal = SIZE_EXPAND_FILL
	bag.add_theme_constant_override("separation", 7)
	columns.add_child(bag)
	bag.add_child(UI.label("宝石袋    ·    仅显示未镶嵌的数量", 18, Color("#b4d7c8")))
	for id: String in Gems.TYPES:
		var button := _choice(bag, func() -> void:
			gem = id
			refresh())
		button.icon = icons[id]
		gem_buttons[id] = button

	var panel := PanelContainer.new()
	var skin := UI.hud_panel(Color("#183538"))
	skin.border_color = Color("#a58b59")
	skin.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", skin)
	add_child(panel)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	panel.add_child(actions)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	actions.add_child(info)
	info.add_child(preview)
	info.add_child(notice)
	socket_button = UI.button("镶嵌宝石", _socket)
	unsocket_button = UI.button("拆卸宝石", _unsocket)
	for button: Button in [socket_button, unsocket_button]:
		button.custom_minimum_size.x = 140
		actions.add_child(button)

func _choice(column: VBoxContainer, action: Callable) -> Button:
	var button := UI.button("", action)
	button.toggle_mode = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_vertical = SIZE_EXPAND_FILL
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 48)
	button.add_theme_constant_override("h_separation", 16)
	button.add_theme_font_size_override("font_size", 17)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var chosen := state.ends_with("pressed")
		var color := Color("#305852") if chosen else Color("#173539" if state == "normal" else "#274749")
		var skin := UI.hud_panel(color)
		skin.border_color = Color("#e9c57e" if chosen else "#456861")
		skin.content_margin_left = 16
		button.add_theme_stylebox_override(state, skin)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_hover_pressed_color", GOLD)
	column.add_child(button)
	return button

func select_first() -> void:
	for key: String in Gems.SLOTS:
		if gear.equipped.has(key):
			slot = key
			if not gear.gems.sockets.has(key): break
	for id: String in Gems.TYPES:
		if gear.gems.bag.has(id):
			gem = id
			break
	refresh()

func refresh() -> void:
	var gems: Gems = gear.gems
	var total := 0
	for id: String in gem_buttons:
		var amount: int = gems.bag.get(id, 0)
		total += amount
		var button: Button = gem_buttons[id]
		button.set_pressed_no_signal(gem == id)
		button.text = "%s  ×%d      %s" % [Gems.TYPES[id].name, amount, Gems.TYPES[id].hint]
		button.add_theme_color_override("font_color", Color("#dbeee5" if amount else "#91aca8"))
	summary.text = "原石 ×%d     宝石袋 ×%d     已镶嵌 %d / 4" % [gems.rough, total, gems.sockets.size()]
	for key: String in slot_buttons:
		var button: Button = slot_buttons[key]
		button.set_pressed_no_signal(slot == key)
		var worn: bool = gear.equipped.has(key)
		var item: String = gear.equipped.get(key, "")
		button.icon = Catalog.Loot.ITEMS[item].icon if worn else null
		var inset: String = gems.sockets.get(key, "")
		var state := "空孔" if inset.is_empty() else str(Gems.TYPES[inset].name) + ("  ·  生效中" if worn else "  ·  暂未生效")
		button.text = "%s  ·  %s\n%s" % [Catalog.NAMES[key], Catalog.Loot.ITEMS[item].name if worn else "未穿戴", state]
		slot_icons[key].texture = icons.get(inset)
		slot_icons[key].modulate.a = 1.0 if worn else 0.48
	_refresh_actions()

func _refresh_actions() -> void:
	var gems: Gems = gear.gems
	var current: String = gems.sockets.get(slot, "")
	var occupied := not current.is_empty()
	var equipped: bool = gear.equipped.has(slot)
	var name_at_slot: String = Gems.TYPES[current].name if occupied else "空孔"
	var next_name: String = Gems.TYPES[gem].name
	var proposal := next_name if current == gem else "%s  →  %s" % [name_at_slot, next_name]
	preview.text = "%s    %s    ·    %s" % [Catalog.NAMES[slot], proposal, Gems.TYPES[gem].hint]
	socket_button.text = "替换宝石" if occupied else "镶嵌宝石"
	unsocket_button.disabled = not occupied
	socket_button.disabled = not equipped or current == gem or not gems.bag.has(gem)
	if not equipped:
		notice.text = "先穿戴%s才能镶嵌。" % Catalog.NAMES[slot] + ("已镶宝石暂不生效，仍可拆卸。" if occupied else "")
	elif current == gem:
		notice.text = "这个部位已镶嵌%s。" % next_name
	elif not gems.bag.has(gem):
		notice.text = "袋中没有%s。可找琢玉切割原石，或拆下其他部位的宝石。" % next_name
	elif gem in ["tide", "ember"] and gems.active(gem, gear.equipped):
		notice.text = "其他部位的%s已生效，再镶一颗不会增强效果。" % next_name
	else:
		notice.text = "替换后，%s将回到宝石袋。" % name_at_slot if occupied else "更换装备时保留宝石，卸下装备时暂停生效。"

func _socket() -> void:
	var previous: String = gear.gems.sockets.get(slot, "")
	if not gear.gems.socket(slot, gem, gear.equipped): return
	var message := "%s已镶嵌%s。" % [Catalog.NAMES[slot], Gems.TYPES[gem].name]
	if not previous.is_empty(): message += "%s已退回宝石袋。" % Gems.TYPES[previous].name
	_commit(message)

func _unsocket() -> void:
	var previous: String = gear.gems.sockets[slot]
	if not gear.gems.unsocket(slot): return
	gem = previous
	_commit("%s已拆下，退回宝石袋。" % Gems.TYPES[previous].name)

func _commit(message: String) -> void:
	gear.refresh()
	notice.text = message
	gear.game._refresh_ui()
	gear.game.persistence.request_save()
