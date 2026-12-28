extends CanvasLayer
## Round-local loadout and modal UI. Inventory counts include worn copies.
const Catalog = preload("res://scripts/scenes/equipment_catalog.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const Hero = preload("res://scripts/scenes/fudi_hero.gd")
const Effects = preload("res://scripts/scenes/equipment_effects.gd")
const Hotbar = preload("res://scripts/scenes/fudi_hotbar.gd")
const Fusion = preload("res://scripts/scenes/equipment_fusion.gd")
const Gems = preload("res://scripts/scenes/fudi_gems.gd")
const GemSlots = preload("res://scripts/scenes/fudi_gem_slots.gd")
const SYNERGIES := {
	"fire": ["风火聚爆", 6], "mirror": ["镜影看破", 7], "storm": ["雷链弹射", 5],
	"frost": ["寒霜碎冰", 16], "crag": ["重岳破韧", 2],
}
var game
var equipped: Dictionary = {}
var gems := Gems.new()
var gem_view: GemSlots
var gem_button: Button
var gem_icons := {}
var outfit_dye := "locked"
var dye_button: Button
var selected := ""
var filter_slot := ""
var modal: Control
var panel: PanelContainer
var slot_buttons: Dictionary = {}
var item_buttons: Dictionary = {}
var grid: GridContainer
var scroll: ScrollContainer
var empty_label: Label
var stats_label: Label
var count_label: Label
var detail_name: Label
var detail_stats: Label
var comparison: Label
var detail_icon: TextureRect
var equipped_portrait := Hero.new()
var equip_button: Button
var unequip_button: Button
var filter: OptionButton
var close_button: Button
var entry_button: Button
var effects: Effects
var special_label: Label
var synergy_buttons := {}
var synergy_hint: Label
var set_label: Label
var equipment_view: HBoxContainer
var effects_view: RichTextLabel
var effects_button: Button
var fusion: Fusion
var charm_button: Button
var charm_view: VBoxContainer
var charm_slots: Label
var footer: Label
var charm_buttons := {}
var fusion_button: Button
var fuse_item_button: Button

func _ready() -> void:
	game = get_parent()
	effects = Effects.new()
	add_child(effects)
	fusion = Fusion.new()
	add_child(fusion)
	layer = 110
	entry_button = UI.button("人物装备  C", open)
	entry_button.position = Vector2(1104, 158)
	entry_button.size.x = 152
	add_child(entry_button)
	if game.has_method("register_hud_action"):
		entry_button.text = "装备 C"
		game.register_hud_action(entry_button)
	_build()
	modal.hide()

func is_open() -> bool:
	return modal != null and modal.visible

func bonuses() -> Dictionary:
	return gems.bonuses(equipped)

func sync_appearance() -> void:
	var weapon := effects.weapon()
	var sheet: Texture2D
	if not weapon.is_empty():
		sheet = load("res://assets/characters/hero/%s.png" % weapon)
	for actor: Hero in [game.model, game.interiors.hero, game.interiors.reflection, equipped_portrait]:
		if actor.weapon_art != sheet: actor.set_weapon(sheet)
		actor.dress(equipped, outfit_dye == "on")

func _toggle_dye() -> void:
	outfit_dye = "off" if outfit_dye == "on" else "on"
	sync_appearance()
	_refresh_dye()
	game.persistence.request_save()

func _refresh_dye() -> void:
	dye_button.visible = outfit_dye != "locked"
	dye_button.text = "上衣 · 绛雪" if outfit_dye == "on" else "上衣 · 原色"

func equip_item(item: String) -> bool:
	var key := Catalog.slot(item)
	if not Catalog.SLOTS.has(key) or int(game.inventory.get(item, 0)) <= 0 or game.finished:
		return false
	if equipped.get(key, "") == item:
		return false
	equipped[key] = item
	sync_appearance()
	effects.loadout_changed()
	selected = item
	refresh()
	if game.persistence != null: game.persistence.request_save()
	return true

func unequip_slot(key: String) -> bool:
	if game.finished or not equipped.has(key):
		return false
	selected = equipped[key]
	equipped.erase(key)
	sync_appearance()
	effects.loadout_changed()
	refresh()
	if game.persistence != null: game.persistence.request_save()
	return true

func available(item: String) -> int:
	return maxi(0, int(game.inventory.get(item, 0)) - (1 if equipped.values().has(item) else 0))

func open() -> void:
	if game.finished or game.arena.busy() or game.dialogue.visible or game.journal.visible or game.tools.is_open() or game.menu.visible:
		return
	refresh()
	modal.show()
	game.sound_requested.emit("ui_scroll")
	game.model.update_movement(Vector2.ZERO, 0)
	close_button.grab_focus()

func close() -> void:
	modal.hide()
	entry_button.release_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if is_open():
			if key in [KEY_C, KEY_ESCAPE]:
				close()
			# Keep keyboard GUI navigation available while swallowing game shortcuts.
			if key not in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
				get_viewport().set_input_as_handled()
		elif key == KEY_C:
			open()
			get_viewport().set_input_as_handled()

func _label(parent: Node, text: String, font_size: int = 18, color: Color = Color("#dfebe3")) -> Label:
	var node := UI.label(text, font_size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node

func _art(parent: Node, texture: Texture2D, extent: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = extent
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _build() -> void:
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.03, 0.04, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	panel = PanelContainer.new()
	panel.position = Vector2(60, 40)
	panel.size = Vector2(1160, 640)
	panel.add_theme_stylebox_override("panel", UI.panel(Color("#10272e")))
	modal.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)
	var heading := HBoxContainer.new()
	layout.add_child(heading)
	var title := _label(heading, "人物装备", 28, Color("#f4daa0"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dye_button = UI.button("", _toggle_dye)
	dye_button.tooltip_text = "切换上衣原色与绛雪。穿戴上衣后生效。"
	heading.add_child(dye_button)
	effects_button = UI.button("套装与特效", func() -> void: show_view("equipment" if effects_view.visible else "effects"))
	heading.add_child(effects_button)
	fusion_button = UI.button("装备融合", func() -> void: show_view("equipment" if fusion.view.visible else "fusion"))
	heading.add_child(fusion_button)
	gem_button = UI.button("宝石镶嵌", func() -> void: show_view("equipment" if gem_view.visible else "gems"))
	heading.add_child(gem_button)
	charm_button = UI.button("地脉护符", func() -> void: show_view("equipment" if charm_view.visible else "charms"))
	heading.add_child(charm_button)
	close_button = UI.button("继续探索  C / Esc", close)
	heading.add_child(close_button)
	var columns := HBoxContainer.new()
	equipment_view = columns
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(columns)
	var character := VBoxContainer.new()
	character.custom_minimum_size.x = 400
	columns.add_child(character)
	_label(character, "复苏旅人  /  当前穿戴", 21, Color("#c1ddcd"))
	var doll := HBoxContainer.new()
	doll.add_theme_constant_override("separation", 8)
	character.add_child(doll)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	doll.add_child(left)
	var portrait := VBoxContainer.new()
	portrait.custom_minimum_size.x = 132
	doll.add_child(portrait)
	var stand := Control.new()
	stand.custom_minimum_size = Vector2(132, 270)
	portrait.add_child(stand)
	stand.add_child(equipped_portrait)
	equipped_portrait.position = Vector2(66, 198)
	equipped_portrait.pose_scale = 0.89
	equipped_portrait.scale = Vector2.ONE * equipped_portrait.pose_scale
	var note := _label(portrait, "当前外观\n穿戴后自动更新", 14, Color("#8fb3ac"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	doll.add_child(right)
	for i in range(Catalog.SLOTS.size()):
		var key: String = Catalog.SLOTS[i]
		var button := UI.button("", func() -> void: select_slot(key))
		button.custom_minimum_size = Vector2(126, 101)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 46)
		button.add_theme_font_size_override("font_size", 15)
		(left if i < 3 else right).add_child(button)
		slot_buttons[key] = button
		if key in Gems.SLOTS:
			var icon := _art(button, null, Vector2(28, 28))
			icon.position = Vector2(5, 5)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			gem_icons[key] = icon
	stats_label = _label(character, "", 18, Color("#f0d89e"))
	stats_label.custom_minimum_size.y = 90
	set_label = _label(character, "", 16, Color("#9ebbb6"))
	var bag := VBoxContainer.new()
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag.add_theme_constant_override("separation", 10)
	columns.add_child(bag)
	var bag_heading := HBoxContainer.new()
	bag.add_child(bag_heading)
	count_label = _label(bag_heading, "", 20, Color("#c1ddcd"))
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter = OptionButton.new()
	filter.add_item("全部部位")
	for key: String in Catalog.SLOTS:
		filter.add_item(Catalog.NAMES[key])
	filter.item_selected.connect(func(index: int) -> void:
		filter_slot = "" if index == 0 else Catalog.SLOTS[index - 1]
		refresh())
	bag_heading.add_child(filter)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 150
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag.add_child(scroll)
	var contents := VBoxContainer.new()
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(contents)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	contents.add_child(grid)
	empty_label = _label(contents, "", 19, Color("#a5beb6"))
	empty_label.custom_minimum_size.y = 80
	var details := PanelContainer.new()
	var detail_skin := UI.panel(Color("#1a353a"))
	detail_skin.set_content_margin_all(12)
	details.add_theme_stylebox_override("panel", detail_skin)
	bag.add_child(details)
	var detail_layout := VBoxContainer.new()
	detail_layout.add_theme_constant_override("separation", 5)
	details.add_child(detail_layout)
	var summary := HBoxContainer.new()
	detail_layout.add_child(summary)
	detail_icon = _art(summary, null, Vector2(58, 58))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(words)
	detail_name = _label(words, "", 20, Color("#f4daa0"))
	detail_stats = _label(words, "", 16)
	comparison = _label(detail_layout, "", 16, Color("#9fc8c0"))
	comparison.custom_minimum_size.y = 42
	comparison.mouse_filter = Control.MOUSE_FILTER_PASS
	special_label = _label(detail_layout, "", 15, Color("#e6d099"))
	special_label.max_lines_visible = 3
	special_label.custom_minimum_size.y = 40
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	detail_layout.add_child(actions)
	equip_button = UI.button("穿戴装备", func() -> void: equip_item(selected))
	unequip_button = UI.button("卸下装备", func() -> void: unequip_slot(Catalog.slot(selected)))
	# Keep the adjacent action in place when 已穿戴 uses the narrower disabled style.
	equip_button.custom_minimum_size.x = 108
	unequip_button.custom_minimum_size.x = 108
	actions.add_child(equip_button)
	actions.add_child(unequip_button)
	fuse_item_button = UI.button("融合此装备", func() -> void: fusion.open_for(selected))
	actions.add_child(fuse_item_button)
	var badges := HBoxContainer.new()
	detail_layout.add_child(badges)
	for id: String in SYNERGIES:
		var badge := UI.button("", _show_synergy.bind(id))
		badge.toggle_mode = true
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.custom_minimum_size.y = 32
		badge.icon = Hotbar.icon(SYNERGIES[id][1])
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		badge.add_theme_font_size_override("font_size", 14)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var skin := UI.hud_panel(Color("#11282e") if state == "normal" else Color("#315456"))
			skin.set_content_margin_all(4)
			if state.ends_with("pressed"): skin.border_color = Color("#f4daa0")
			badge.add_theme_stylebox_override(state, skin)
		badges.add_child(badge)
		synergy_buttons[id] = badge
	synergy_hint = _label(detail_layout, "", 15, Color("#e7d9aa"))
	effects_view = RichTextLabel.new()
	effects_view.bbcode_enabled = true
	effects_view.custom_minimum_size.y = 508
	effects_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	effects_view.add_theme_font_size_override("normal_font_size", 18)
	layout.add_child(effects_view)
	effects_view.hide()
	fusion.build(layout)
	gem_view = GemSlots.new()
	layout.add_child(gem_view)
	gem_view.build(self)
	charm_view = VBoxContainer.new()
	charm_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	charm_view.add_theme_constant_override("separation", 16)
	layout.add_child(charm_view)
	charm_slots = _label(charm_view, "", 21, Color("#f4daa0"))
	var seals := GridContainer.new()
	seals.columns = 2
	seals.add_theme_constant_override("h_separation", 18)
	seals.add_theme_constant_override("v_separation", 10)
	charm_view.add_child(seals)
	for id: String in game.charms.DETAILS:
		var button := UI.button("", _toggle_charm.bind(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 80
		button.add_theme_font_size_override("font_size", 17)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		seals.add_child(button)
		charm_buttons[id] = button
	charm_view.hide()
	footer = _label(layout, "", 16, Color("#94b3ac"))

func show_view(page: String) -> void:
	equipment_view.visible = page == "equipment"
	effects_view.visible = page == "effects"
	fusion.view.visible = page == "fusion"
	charm_view.visible = page == "charms"
	gem_view.visible = page == "gems"
	gem_button.text = "返回装备栏" if gem_view.visible else "宝石镶嵌"
	var hint := "点击护符佩戴或卸下，悬停可查看解锁条件" if charm_view.visible else "点击装备查看对比，点击左侧栏位筛选"
	if gem_view.visible:
		gem_view.select_first()
		hint = "换装保留镶嵌，空部位暂停生效，拆卸无损退回"
	footer.text = "本轮探索有效 · 跨地图保留，重开清空  |  %s  |  打开面板时探索暂停" % hint
	charm_button.text = "返回装备栏" if charm_view.visible else "地脉护符"
	if charm_view.visible: _refresh_charms()
	effects_button.text = "返回装备栏" if effects_view.visible else "套装与特效"
	fusion_button.text = "返回装备栏" if fusion.view.visible else "装备融合"
	_refresh_effects()
	fusion.refresh()

func _toggle_charm(id: String) -> void:
	var charms = game.charms
	if charms.has(id):
		charms.equipped.erase(id)
		charms.clear_transients(id)
		if id == "quarry" and not effects.synergy("crag"): effects.execution_ready = false
	else:
		charms.equipped.append(id)
		if id == "kilnwood" and game.player_ailments.erase("status-burn"):
			game.status_canvas.queue_redraw()
	game.persistence.request_save()
	_refresh_charms()
	_refresh_synergies()
	game._refresh_ui()

func _refresh_charms() -> void:
	var charms = game.charms
	var slots := PackedStringArray()
	for i in charms.MAX_SLOTS:
		slots.append(charms.DETAILS[charms.equipped[i]][0] if i < charms.equipped.size() else "空槽")
	charm_slots.text = "地脉共鸣   %d / %d      %s" % [charms.equipped.size(), charms.MAX_SLOTS, "    ·    ".join(slots)]
	for id: String in charm_buttons:
		var info: Array = charms.DETAILS[id]
		var btn: Button = charm_buttons[id]
		var ready: bool = charms.available(id, game)
		var worn: bool = charms.has(id)
		btn.disabled = not ready or (not worn and charms.equipped.size() == charms.MAX_SLOTS)
		var action := "卸下" if worn else ("未解锁" if not ready else ("已满" if btn.disabled else "佩戴"))
		btn.text = "  %s   ·   %s     %s\n  %s" % [info[0], game.Catalog.REGIONS[id].name, action, info[2] if ready else info[1]]
		btn.tooltip_text = "解锁条件  %s\n%s" % [info[1], info[2]]
		btn.modulate = Color("#ffdf99") if worn else Color.WHITE

func select_slot(key: String) -> void:
	filter_slot = key
	filter.select(Catalog.SLOTS.find(key) + 1)
	selected = equipped.get(key, "")
	refresh()

func _refresh_synergies() -> void:
	var keys: Hotbar = game.skills
	var missing := {
		"fire": "差烽炉 %d 件或灰烬回响" % (4 - effects.count("s2")),
		"mirror": "缺镜影印", "storm": "缺棱光长刀",
		"frost": "差镜潮 %d 件或骨枝长戟" % (4 - effects.count("s3")),
		"crag": "缺坠岩重锤或重锻印",
	}
	var moves := {
		"fire": "%s%s 聚拢小怪，引爆灼烧并追加爆燃" % ["" if game.cooldowns.has("u") else "V 学回旋斩后按 ", keys.cap(3)],
		"mirror": "%s 闪避后 %s / %s / %s 触发 60%% 镜影跟斩" % [keys.cap(7), keys.cap(0), keys.cap(3), keys.cap(4)],
		"storm": "%s / %s 弹射，%s 留下 4 秒雷阵" % [keys.cap(1), keys.cap(4), keys.cap(5)],
		"frost": "%s / %s 两击冻结小怪，%s 或 %s 第三段碎冰" % [keys.cap(0), keys.cap(3), keys.cap(2), keys.cap(0)],
		"crag": "破韧重置 %s / %s，下次 %s 触发双环震波" % [keys.cap(2), keys.cap(5), keys.cap(2)],
	}
	var first := ""
	for id: String in synergy_buttons:
		var badge: Button = synergy_buttons[id]
		var active := effects.synergy(id)
		if active and first.is_empty(): first = id
		badge.text = ("◆ " if active else "◇ ") + SYNERGIES[id][0]
		badge.tooltip_text = ("已激活" if active else missing[id]) + "  ·  " + moves[id]
		badge.add_theme_color_override("font_color", Color("#ffdf99") if active else Color("#a2bcbb"))
	_show_synergy("fire" if first.is_empty() else first)

func _show_synergy(id: String) -> void:
	for key: String in synergy_buttons:
		synergy_buttons[key].button_pressed = key == id
	synergy_hint.text = synergy_buttons[id].tooltip_text

func refresh() -> void:
	if modal == null:
		return
	_refresh_dye()
	_refresh_synergies()
	if charm_view.visible: _refresh_charms()
	if gem_view.visible: gem_view.refresh()
	var bonus := bonuses()
	stats_label.text = "装备加成  /  " + Catalog.text(bonus, true) + "\n%s %d   %s %d   %s %d  ·  移速 %d\n已穿戴 %d / 6  ·  生命 %d / 100" % [
		game.skills.binding("j"), 26 + bonus.attack + effects.set_damage("j"),
		game.skills.binding("k"), 20 + bonus.attack + effects.set_damage("k"),
		game.skills.binding("l"), 42 + bonus.attack + effects.set_damage("l"),
		260 + bonus.speed, equipped.size(), game.health]
	stats_label.text += "\n防御减伤 %.0f%%（收益递减，上限70%%）" % (minf(0.70, float(bonus.defense) / (float(bonus.defense) + 40.0)) * 100.0)
	var counts := Catalog.set_counts(equipped)
	set_label.text = "追归 %d/5  ·  烽炉 %d/5  ·  镜潮 %d/5\n覆潮 %d/5  ·  蚀月 %d/5\n技能冷却 ×%.2f  ·  护盾 %d/18" % [counts.s1, counts.s2, counts.s3, counts.s4, counts.s5, effects.cooldown_scale(), effects.shield_points]
	_refresh_effects()
	for key: String in Catalog.SLOTS:
		var item: String = equipped.get(key, "")
		var button: Button = slot_buttons[key]
		button.text = Catalog.NAMES[key] + "\n" + (Loot.ITEMS[item].name if not item.is_empty() else "空栏位")
		button.icon = Loot.ITEMS[item].icon if not item.is_empty() else null
		button.tooltip_text = "点击查看此部位的装备"
		if key in Gems.SLOTS:
			var id: String = gems.sockets.get(key, "")
			gem_icons[key].texture = gem_view.icons.get(id)
			gem_icons[key].modulate.a = 0.48 if item.is_empty() else 1.0
			if not id.is_empty():
				button.tooltip_text += "\n%s  ·  %s%s" % [Gems.TYPES[id].name, Gems.TYPES[id].hint, "（未穿戴，暂停生效）" if item.is_empty() else ""]
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	item_buttons.clear()
	var owned := 0
	var shown: Array[String] = []
	for item: String in Loot.ITEMS:
		var amount := int(game.inventory.get(item, 0))
		owned += amount
		if amount <= 0 or (filter_slot != "" and Catalog.slot(item) != filter_slot):
			continue
		shown.append(item)
		var button := UI.button("", func() -> void:
			selected = item
			_refresh_detail())
		button.custom_minimum_size = Vector2(153, 94)
		button.add_theme_font_size_override("font_size", 15)
		button.icon = Loot.ITEMS[item].icon
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width", 44)
		button.text = "%s\n%s · ×%d" % [Loot.ITEMS[item].name, "已穿戴" if equipped.values().has(item) else Catalog.NAMES[Catalog.slot(item)], amount]
		button.tooltip_text = Catalog.text(Catalog.stats(item), true) + "\n" + Catalog.effect_text(item)
		grid.add_child(button)
		item_buttons[item] = button
	count_label.text = "已收集 %d 件 · 含穿戴 %d 件" % [owned, equipped.size()]
	empty_label.visible = shown.is_empty()
	empty_label.text = "这个部位还没有装备。\n小怪有35%概率掉装备，Boss必掉1件；靠近地面光圈拾取。" if filter_slot != "" else "行囊里还没有装备。\n小怪有35%概率掉装备，Boss必掉1件；靠近地面光圈拾取。"
	if not shown.has(selected):
		selected = shown[0] if not shown.is_empty() else ""
	_refresh_detail()
	fusion.refresh()

func _refresh_detail() -> void:
	for item: String in item_buttons:
		var skin := UI.panel(Color("#34564f") if item == selected else Color("#254b4b"))
		skin.content_margin_top = 8
		skin.content_margin_bottom = 8
		skin.border_color = Color("#e8c77d") if item == selected else Color("#6c9187")
		item_buttons[item].add_theme_stylebox_override("normal", skin)
	var valid := Loot.ITEMS.has(selected) and int(game.inventory.get(selected, 0)) > 0
	detail_icon.texture = Loot.ITEMS[selected].icon if valid else null
	equip_button.disabled = not valid
	fuse_item_button.disabled = not valid
	unequip_button.disabled = true
	if not valid:
		comparison.tooltip_text = ""
		equip_button.text = "穿戴装备"
		detail_name.text = "选择一件装备"
		detail_stats.text = "拾取后会自动出现在上方列表。"
		comparison.text = "每个部位可穿戴一件；同部位穿戴会替换旧装备。"
		special_label.text = "套装需穿戴同系列的2 / 4 / 5件；武器穿戴即生效。"
		return
	var key := Catalog.slot(selected)
	var worn: String = equipped.get(key, "")
	var values := Catalog.stats(selected)
	detail_name.text = "%s  /  %s" % [Loot.ITEMS[selected].name, Catalog.NAMES[key]]
	detail_stats.text = Catalog.text(values, true) + "  ·  可用 %d 件" % available(selected)
	var preview := equipped.duplicate()
	preview[key] = selected
	if gems.sockets.has(key):
		var gem: Dictionary = Gems.TYPES[gems.sockets[key]]
		var state := "重新生效" if worn.is_empty() else ("已镶嵌" if selected == worn else "继承")
		detail_name.text += "    ·    %s%s" % [state, gem.name]
	var difference := gems.bonuses(preview)
	var old := bonuses()
	for stat: String in difference:
		difference[stat] -= old[stat]
	comparison.text = "当前：%s" % [Loot.ITEMS[worn].name if worn != "" else "空栏位"]
	var counts := Catalog.set_counts(equipped)
	var next := Catalog.set_counts(preview)
	var changes := PackedStringArray()
	for id: String in Catalog.SET_EFFECTS:
		var suit: Dictionary = Catalog.SET_EFFECTS[id]
		for tier: int in suit.tiers:
			if (counts[id] >= tier) == (next[id] >= tier): continue
			var change := "%s%s%d件" % ["激活" if next[id] >= tier else "失去", suit.name, tier]
			comparison.text += "    ·    " + change
			changes.append("%s  %s" % [change, suit.tiers[tier]])
	comparison.tooltip_text = "\n".join(changes)
	comparison.text += "\n替换变化：" + Catalog.text(difference, true)
	special_label.text = Catalog.effect_text(selected)
	special_label.tooltip_text = special_label.text
	equip_button.text = "已穿戴" if worn == selected else ("替换穿戴" if worn != "" else "穿戴装备")
	equip_button.disabled = worn == selected
	unequip_button.disabled = worn != selected

func _refresh_effects() -> void:
	if effects_view == null:
		return
	var counts := Catalog.set_counts(equipped)
	var lines: Array[String] = ["[color=#f4daa0]套装效果 · 同系列不同部位累计，2 / 4 / 5件效果叠加[/color]\n"]
	for id: String in Catalog.SET_EFFECTS:
		var config: Dictionary = Catalog.SET_EFFECTS[id]
		lines.append("[color=#c1ddcd]%s套装  %d / 5[/color]" % [config.name, counts[id]])
		for tier: int in config.tiers:
			var active: bool = counts[id] >= tier
			lines.append("[color=%s]%s %d件：%s[/color]" % ["#a9e2b6" if active else "#91a5a4", "已激活" if active else "未激活", tier, config.tiers[tier]])
		lines.append("")
	lines.append("[color=#f4daa0]武器特殊效果 · 穿戴即生效[/color]")
	for item: String in Catalog.WEAPON_EFFECTS:
		lines.append("[color=%s]%s %s[/color]\n%s" % ["#f4daa0" if effects.weapon() == item else "#91a5a4", "已穿戴" if effects.weapon() == item else "未穿戴", Loot.ITEMS[item].name, Catalog.WEAPON_EFFECTS[item]])
	lines.append("\n护盾 %d/18 · 下次补充 %.1f秒（需穿齐镜潮5件）\n换装/旅行取消燃烧、减速、延迟攻击与在途灵弹；武器冷却保留。\n所有计时随探索暂停；追加伤害不再次触发套装或武器效果。" % [effects.shield_points, 8.0 - effects.shield_charge])
	effects_view.text = "\n".join(lines)
