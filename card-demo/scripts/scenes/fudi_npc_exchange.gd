extends Node
## Reuse the existing dialogue modal so all pause/input rules stay shared.
const Catalog = preload("res://scripts/scenes/npc_shop_catalog.gd")
const Items = preload("res://scripts/scenes/exploration_catalog.gd")
const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const Loot = preload("res://scripts/scenes/loot_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
var game
var active_id := ""
var stock: Dictionary = {}
var original_layout: Control
var original_position := Vector2.ZERO
var original_size := Vector2.ZERO
var layout: VBoxContainer
var title: Label
var quest: Label
var portrait: TextureRect
var role: Label
var note: Label
var conversation: RichTextLabel
var shop: ScrollContainer
var goods: VBoxContainer
var recycle: ScrollContainer
var recycle_rows: VBoxContainer
var talk_button: Button
var shop_button: Button
var recycle_button: Button
var close_button: Button
var wallet: Label
var feedback: Label
var buy_buttons: Dictionary = {}
var stock_labels: Dictionary = {}
var recycle_buttons: Dictionary = {}
var recycle_counts: Dictionary = {}
var confirming := ""

func _ready() -> void:
	game = get_parent()
	for id: String in Catalog.STOCK:
		stock[id] = {}
		for row: Array in Catalog.STOCK[id]:
			stock[id][row[0]] = int(row[2])
	original_layout = game.dialogue.get_child(0)
	original_position = game.dialogue.position
	original_size = game.dialogue.size
	_build()
	game.dialogue.visibility_changed.connect(_restore_dialogue)

func _label(parent: Node, text: String, font_size: int = 16) -> Label:
	var label := UI.label(text, font_size)
	parent.add_child(label)
	return label

func _build() -> void:
	layout = VBoxContainer.new()
	layout.name = "NpcExchange"
	layout.add_theme_constant_override("separation", 12)
	game.dialogue.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 24)
	layout.add_child(header)
	title = _label(header, "", 26)
	title.custom_minimum_size.x = 256
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest = _label(header, "", 23)
	quest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest.add_theme_color_override("font_color", Color("#ffda93"))
	close_button = UI.button("离开  E / Esc", func() -> void: game.dialogue.hide())
	header.add_child(close_button)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	layout.add_child(body)
	var person := VBoxContainer.new()
	person.add_theme_constant_override("separation", 12)
	body.add_child(person)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(256, 320)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	person.add_child(portrait)
	role = _label(person, "", 17)
	role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role.add_theme_color_override("font_color", Color("#a8e1ce"))
	note = _label(person, "", 16)
	note.custom_minimum_size.x = portrait.custom_minimum_size.x
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	body.add_child(content)
	var tabs := HBoxContainer.new()
	content.add_child(tabs)
	talk_button = UI.button("交流与委托", func() -> void: _show_page(conversation))
	talk_button.toggle_mode = true
	tabs.add_child(talk_button)
	shop_button = UI.button("购买商品", func() -> void: _show_page(shop))
	shop_button.toggle_mode = true
	tabs.add_child(shop_button)
	recycle_button = UI.button("回收换灵晶", func() -> void: _show_page(recycle))
	recycle_button.toggle_mode = true
	tabs.add_child(recycle_button)
	conversation = RichTextLabel.new()
	conversation.custom_minimum_size = Vector2(760, 300)
	conversation.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conversation.add_theme_font_size_override("normal_font_size", 21)
	conversation.add_theme_constant_override("line_separation", 8)
	conversation.add_theme_color_override("default_color", Color("#dfebe3"))
	content.add_child(conversation)
	shop = ScrollContainer.new()
	shop.custom_minimum_size = Vector2(760, 300)
	shop.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(shop)
	goods = VBoxContainer.new()
	goods.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goods.add_theme_constant_override("separation", 10)
	shop.add_child(goods)
	recycle = ScrollContainer.new()
	recycle.custom_minimum_size = shop.custom_minimum_size
	recycle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recycle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(recycle)
	recycle_rows = VBoxContainer.new()
	recycle_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recycle_rows.add_theme_constant_override("separation", 8)
	recycle.add_child(recycle_rows)
	wallet = _label(layout, "", 17)
	feedback = _label(layout, "", 16)
	feedback.custom_minimum_size = Vector2(1000, 25)
	feedback.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	shop.hide()
	layout.hide()

func present(id: String) -> void:
	if not game.npcs.DEFINITIONS.has(id) or not game.dialogue.visible: return
	active_id = id
	var config: Dictionary = game.npcs.DEFINITIONS[id]
	title.text = str(config.name) + (" · 稀有货品" if id == "changdaozhe" else "")
	var state: String = game.npcs.task_state(id)
	var status := "已回报" if state == "complete" else "已接取"
	quest.text = "%s · %s" % [status, config.quest]
	if state == "ready": quest.text += "（可回报）"
	portrait.texture = load("res://assets/characters/fudi-portraits/%s.png" % id)
	role.text = Catalog.ROLES.get(id, "旅途中的相识")
	note.text = Catalog.NOTES.get(id, "")
	conversation.text = game.dialogue_text.text
	conversation.scroll_to_line(0)
	original_layout.hide()
	layout.show()
	game.dialogue.position = Vector2(80, 50)
	shop_button.visible = Catalog.is_merchant(id)
	recycle_button.visible = shop_button.visible
	_build_goods()
	_show_page(shop if shop_button.visible else conversation)
	# Set the size after hiding the other tab, so its old minimum cannot stretch the first visit.
	game.dialogue.set_deferred("size", Vector2(1120, 620))
	close_button.grab_focus()

func _show_page(page: Control) -> void:
	confirming = ""
	shop.visible = page == shop
	conversation.visible = page == conversation
	recycle.visible = page == recycle
	shop_button.set_pressed_no_signal(shop.visible)
	talk_button.set_pressed_no_signal(conversation.visible)
	recycle_button.set_pressed_no_signal(recycle.visible)
	if recycle.visible:
		for child in recycle_rows.get_children():
			recycle_rows.remove_child(child)
			child.queue_free()
		recycle_buttons.clear()
		recycle_counts.clear()
		recycle.scroll_vertical = 0
		_refresh_recycling()
		if recycle_buttons.is_empty(): _label(recycle_rows, "行囊中暂无可回收的材料或装备。", 18)
		feedback.text = "每次兑换一组或拆解一件。异变装备需再次点击确认。修灶交付需要木料、灵草各 2 份。"
	elif shop.visible:
		feedback.text = "买入物品进入行囊；装备可按 C 穿戴。"
	else:
		feedback.text = "听过的委托与调查进度可按 B 回看。"
	_refresh_stock()

func _build_goods() -> void:
	for child in goods.get_children():
		goods.remove_child(child)
		child.queue_free()
	buy_buttons.clear()
	stock_labels.clear()
	for offer: Array in Catalog.STOCK.get(active_id, []):
		var item := str(offer[0])
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.hud_panel(Color("#1b383d")))
		goods.add_child(row)
		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 14)
		row.add_child(columns)
		if Loot.ITEMS.has(item):
			var icon := TextureRect.new()
			icon.texture = Loot.ITEMS[item].icon
			icon.custom_minimum_size = Vector2(56, 64)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			columns.add_child(icon)
		else:
			var color := ColorRect.new()
			color.color = Color(Items.ITEMS[item].color)
			color.custom_minimum_size = Vector2(10, 64)
			columns.add_child(color)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(detail)
		var heading := _label(detail, str(Items.ITEMS[item].name), 19)
		heading.add_theme_color_override("font_color", Color(Items.ITEMS[item].color))
		var description := "材料 · 买入后放进行囊"
		if Loot.ITEMS.has(item):
			description = ("高阶·稀有 / " if item.contains("@mutated") else "装备 / ") + Gear.text(Gear.stats(item))
		var summary := _label(detail, description, 14)
		summary.custom_minimum_size.x = 440
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var remaining := _label(detail, "", 14)
		stock_labels[item] = remaining
		var button := UI.button("", buy.bind(item))
		if Loot.ITEMS.has(item): button.tooltip_text = Gear.effect_text(item)
		button.custom_minimum_size.x = 155
		columns.add_child(button)
		buy_buttons[item] = button
	shop.scroll_vertical = 0

func _offer(item: String) -> Array:
	for row: Array in Catalog.STOCK.get(active_id, []):
		if row[0] == item: return row
	return []

func _can_trade(page: Control) -> bool:
	if game.finished or not page.is_visible_in_tree() or not Catalog.is_merchant(active_id): return false
	return game.npcs.region_of(active_id) == game.region and game.player_foot.distance_to(game.npcs.position_of(active_id)) < game.npcs.TALK_RADIUS

func buy(item: String) -> bool:
	if not _can_trade(shop): return false
	var offer := _offer(item)
	if offer.is_empty() or not Items.ITEMS.has(item): return false
	var price := int(offer[1])
	if int(stock[active_id].get(item, 0)) <= 0:
		feedback.text = "这件货品已经售罄。"
		return false
	if int(game.inventory.get("crystal", 0)) < price:
		feedback.text = "灵晶不足，继续探索可采集灵晶。"
		return false
	game.inventory.crystal -= price
	game.inventory[item] = int(game.inventory.get(item, 0)) + 1
	stock[active_id][item] -= 1
	_complete_trade("已购入 %s ×1，消耗 %d 灵晶；已放进行囊。" % [Items.ITEMS[item].name, price])
	return true

func _complete_trade(message: String) -> void:
	confirming = ""
	feedback.text = message
	if game.persistence != null: game.persistence.request_save()
	game.sound_requested.emit("pickup")
	game._refresh_ui()
	_refresh_stock()
	if recycle.visible: _refresh_recycling()

func sell_material(item: String) -> bool:
	if not _can_trade(recycle): return false
	var rate := Catalog.recycle_rate(item)
	if rate == 0 or game.inventory[item] < rate: return false
	game.inventory[item] -= rate
	game.inventory.crystal += 1
	_complete_trade("已兑换 %s ×%d，获得 1 灵晶。" % [Items.ITEMS[item].name, rate])
	return true

func dismantle_gear(item: String) -> bool:
	if not _can_trade(recycle) or not Loot.ITEMS.has(item): return false
	if game.equipment.fusion.level(item) > 0 or game.equipment.available(item) == 0: return false
	if item.ends_with("@mutated") and confirming != item:
		confirming = item
		feedback.text = "再次点击确认拆解「%s」。拆解无法撤销，切换页签可取消。" % Loot.ITEMS[item].name
		_refresh_recycling()
		return false
	var reward := Catalog.dismantle_reward(item)
	game.inventory[item] -= 1
	game.consumed_gear += 1
	game.inventory.crystal += reward.crystal
	game.inventory.ore += reward.ore
	_complete_trade("已拆解 %s ×1，获得 %d 灵晶和 %d 玄铁。" % [Loot.ITEMS[item].name, reward.crystal, reward.ore])
	return true

func _refresh_recycling() -> void:
	# Keep depleted rows in place until the tab closes, so another item cannot slide under the pointer.
	for item: String in game.inventory:
		if game.inventory[item] <= 0 or recycle_buttons.has(item): continue
		var gear := Loot.ITEMS.has(item)
		var rate := Catalog.recycle_rate(item)
		if gear and game.equipment.fusion.level(item) > 0: continue
		if not gear and rate == 0: continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		recycle_rows.add_child(row)
		var heading := _label(row, Items.ITEMS[item].name, 18)
		heading.custom_minimum_size.x = 190
		heading.add_theme_color_override("font_color", Color(Items.ITEMS[item].color))
		var count := _label(row, "")
		count.custom_minimum_size.x = 120
		recycle_counts[item] = count
		var payout := "每 %d 份换 1 灵晶" % rate
		if gear:
			var reward := Catalog.dismantle_reward(item)
			payout = "每件换 %d 灵晶 + %d 玄铁" % [reward.crystal, reward.ore]
		_label(row, payout).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var action := UI.button("", dismantle_gear.bind(item) if gear else sell_material.bind(item))
		action.custom_minimum_size.x = 145
		row.add_child(action)
		recycle_buttons[item] = action
	for item: String in recycle_buttons:
		var gear := Loot.ITEMS.has(item)
		var count: int = game.equipment.available(item) if gear else game.inventory[item]
		recycle_counts[item].text = "可用 %d" % count
		var button: Button = recycle_buttons[item]
		button.disabled = count < (1 if gear else Catalog.recycle_rate(item))
		button.text = "拆解一件" if gear else "兑换一组"
		if item == confirming: button.text = "确认拆解"

func _refresh_stock() -> void:
	wallet.text = "持有灵晶 %d · 货品按件购买，库存本轮有效，跨地图保留" % int(game.inventory.get("crystal", 0)) if Catalog.is_merchant(active_id) else "交流期间暂停探索 · E / Esc 离开"
	if recycle.visible:
		wallet.text = "持有灵晶 %d · 可用数量已扣除穿戴中的装备，已融合装备不可拆解" % game.inventory.crystal
	for item: String in buy_buttons:
		var offer := _offer(item)
		var left := int(stock[active_id][item])
		var price := int(offer[1])
		stock_labels[item].text = "库存 %d · 每件 %d 灵晶" % [left, price]
		buy_buttons[item].text = "已售罄" if left <= 0 else ("灵晶不足" if int(game.inventory.get("crystal", 0)) < price else "购买 · %d灵晶" % price)
		buy_buttons[item].disabled = left <= 0 or int(game.inventory.get("crystal", 0)) < price

func _restore_dialogue() -> void:
	if game.dialogue.visible or active_id.is_empty(): return
	layout.hide()
	original_layout.show()
	game.dialogue.position = original_position
	game.dialogue.set_deferred("size", original_size)
	active_id = ""
