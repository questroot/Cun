extends RefCounted

static func panel(color: Color = Color("#142d32")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#ab9368")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.shadow_color = Color("#030f14a0")
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)
	style.set_content_margin_all(18)
	return style

static func label(text: String, font_size: int = 18, color: Color = Color("#dfebe3")) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	return node

static func hud_panel(color: Color) -> StyleBoxFlat:
	var skin := panel(color)
	skin.border_color = Color(0.55, 0.7, 0.65, 0.3)
	skin.set_corner_radius_all(4)
	skin.shadow_size = 0
	skin.content_margin_left = 10
	skin.content_margin_right = 10
	skin.content_margin_top = 6
	skin.content_margin_bottom = 6
	return skin

static func button(text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size.y = 44
	for state: String in ["normal", "hover", "pressed"]:
		var color: Color = {"normal": Color("#1e4145"), "hover": Color("#316060"), "pressed": Color("#3c7167")}[state]
		var skin := panel(color)
		skin.content_margin_top = 8
		skin.content_margin_bottom = 8
		node.add_theme_stylebox_override(state, skin)
	node.add_theme_font_size_override("font_size", 18)
	node.pressed.connect(action)
	return node

static func unfold(sheet: Control) -> void:
	if not sheet.visible: return
	sheet.pivot_offset = sheet.size * 0.5
	var opening := sheet.create_tween().set_parallel()
	opening.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	opening.tween_property(sheet, "scale", Vector2.ONE, 0.14).from(Vector2(0.94, 0.94))
	opening.tween_property(sheet, "modulate:a", 1.0, 0.14).from(0.25)

class Confirm extends ColorRect:
	signal confirmed
	signal canceled
	var sheet := PanelContainer.new()
	var content := VBoxContainer.new()
	var message: Label
	var accept: Button
	var cancel: Button
	var dialog_text: String:
		set(value): message.text = value
	var ok_button_text: String:
		set(value): accept.text = value

	func get_ok_button() -> Button: return accept
	func get_cancel_button() -> Button: return cancel

	func popup_centered(dimensions: Vector2i) -> void:
		sheet.custom_minimum_size = dimensions
		show()
		cancel.grab_focus()

	func _input(event: InputEvent) -> void:
		if not visible or not event.is_action_pressed("ui_cancel"): return
		get_viewport().set_input_as_handled()
		canceled.emit()

static func confirm(title: String, yes: String, no: String, option: CheckBox = null) -> Confirm:
	var dialog := Confirm.new()
	dialog.color = Color("#05141be0")
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.add_child(center)
	center.add_child(dialog.sheet)
	dialog.sheet.add_theme_stylebox_override("panel", panel())
	dialog.sheet.add_child(dialog.content)
	dialog.content.add_theme_constant_override("separation", 16)
	dialog.content.add_child(label(title, 24, Color("#ffd888")))
	dialog.message = label("", 17, Color("#ede1bd"))
	dialog.content.add_child(dialog.message)
	if option != null: dialog.content.add_child(option)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	dialog.content.add_child(row)
	dialog.cancel = button(no, dialog.canceled.emit)
	dialog.accept = button(yes, dialog.confirmed.emit)
	for action: Button in [dialog.cancel, dialog.accept]:
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(action)
	var choices: Array[Button] = [dialog.cancel, dialog.accept]
	if option != null: choices.append(option)
	for i in choices.size():
		var node := choices[i]
		node.focus_previous = node.get_path_to(choices[i - 1])
		node.focus_next = node.get_path_to(choices[(i + 1) % choices.size()])
		node.focus_neighbor_left = node.focus_previous
		node.focus_neighbor_right = node.focus_next
		node.focus_neighbor_top = node.focus_previous
		node.focus_neighbor_bottom = node.focus_next
	dialog.canceled.connect(dialog.hide)
	dialog.visibility_changed.connect(func() -> void:
		if dialog.visible: unfold(dialog.sheet))
	dialog.hide()
	return dialog
