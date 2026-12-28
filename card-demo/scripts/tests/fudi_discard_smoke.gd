extends "res://scripts/tests/fudi_progress_smoke.gd"

const WEAPON := "w02-ruinsplitter"
const RING := "s1-ring@mutated"

func discard(item: String) -> void:
	var book = game.book
	await click(book.item_buttons[item])
	check(book.selected_item == item and book.discard_button.is_visible_in_tree() and not book.discard_button.disabled, "选中可丢弃的装备 " + item)
	var expected: Dictionary = game.inventory.duplicate()
	await click(book.discard_button)
	var dialog = book.discard_confirm
	check(dialog.visible and dialog.message.text.contains(game.Loot.ITEMS[item].name) and dialog.message.text.contains("× 1"), "确认框核对名称和数量 " + item)
	check(dialog.cancel.has_focus() and game.inventory == expected, "默认取消，确认前不扣除装备")
	await click(dialog.accept)
	expected[item] -= 1
	check(not dialog.visible and game.inventory == expected, "仅扣选中的一件，无材料或灵晶返还 " + item)
	check(book.item_buttons.has(item) == (expected[item] > 0) and book.item_count.text.contains(str(game._inventory_total())), "格子和总数即时更新")

func run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-Fudi-Progress-"):
		quit(2)
		return
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	var old: Dictionary = game.persistence.capture()
	for key in ["codex_spent", "stats", "gems"]: old.erase(key)
	old.inventory[WEAPON] = 2
	old.inventory[RING] = 1
	old.inventory.wood = 3
	old.equipped.weapon = WEAPON
	check(game.persistence.write_snapshot(old) == OK, "写入不含宝石、图鉴和计数的旧档")
	await open_game()
	var book = game.book
	var gear = game.equipment
	check(game.inventory[WEAPON] == 2 and gear.equipped.weapon == WEAPON, "旧档保留重复装备和穿戴状态")
	var fused: String = gear.fusion.register_item("s3-top@mutated", 4)
	game.inventory[fused] = 1
	gear.gems.bag = {"ruby": 1, "jade": 2}
	gear.gems.rough = 3
	check(gear.gems.socket("weapon", "ruby", gear.equipped), "穿戴武器镶嵌宝石")
	var jewels: Dictionary = gear.gems.capture()
	await tap(KEY_B)
	await click(book.item_buttons.wood)
	check(game.journal.visible and not book.discard_button.visible, "B 开行囊，普通材料无丢弃入口")
	await click(book.item_buttons[fused])
	await capture("discard_equipment")
	check(game.journal.get_global_rect().encloses(book.discard_button.get_global_rect()), "丢弃按钮完整位于行囊中")
	await click(book.discard_button)
	await create_timer(0.18).timeout
	await capture("discard_confirm")
	await tap(KEY_V)
	check(book.discard_confirm.visible and book.tabs.current_tab == 0, "确认时快捷键不能切到武学页")
	await tap(KEY_ESCAPE)
	check(game.journal.visible and not book.discard_confirm.visible and game.inventory[fused] == 1, "Esc 取消并保留行囊和装备")
	await click(book.discard_button)
	await click(book.discard_confirm.cancel)
	check(game.inventory[fused] == 1 and game.consumed_gear == 0, "点击取消不改变库存和收集数")
	await discard(WEAPON)
	check(gear.equipped.weapon == WEAPON and gear.gems.capture() == jewels, "丢弃同名副本保留穿戴和镶嵌")
	check(book.discard_button.disabled and book.texts[0].text.contains("卸下"), "仅剩身上装备时禁用按钮并说明原因")
	await click(book.discard_button)
	check(not book.discard_confirm.visible and game.inventory[WEAPON] == 1, "不能丢弃穿戴中的最后一件")
	await discard(RING)
	await discard(fused)
	check(game.consumed_gear == 3 and book.codex.spent.has_all([WEAPON, "s1-ring", "s3-top"]), "异变、融合、穿戴副本按原型记入图鉴")
	await tap(KEY_B)
	await open_game()
	check(not game.persistence.blocked and game.inventory[fused] == 0 and game.inventory[RING] == 0 and game.inventory[WEAPON] == 1, "自动保存后重载，丢弃装备未恢复")
	check(game.equipment.gems.capture() == jewels and game.equipment.equipped.weapon == WEAPON, "读档保留原石、宝石袋及镶嵌")
	await tap(KEY_B)
	game.book.select_page(game.book.codex.get_index())
	check(game.book.codex.gear.has_all([WEAPON, "s1-ring", "s3-top"]) and game.consumed_gear == 3, "读档图鉴保留收录和装备收集数")
	await tap(KEY_B)
	check(game.equipment.unequip_slot("weapon"), "卸下后允许丢弃")
	await tap(KEY_B)
	await discard(WEAPON)
	check(game.equipment.gems.capture() == jewels, "卸下后丢弃最后一件也保留孔位宝石")
	root.get_node("GameManager").set_meta("fudi_new_expedition", true)
	await open_game()
	await tap(KEY_B)
	check(game.consumed_gear == 0 and game.book.codex.spent.is_empty() and not game.book.discard_button.visible and game.book.item_buttons.is_empty(), "重新开始无残留记录或丢弃按钮")
	print("FUDI_PROGRESS_RESULT: %d checks, %d failures" % [checks, failures])
	await close_game()
	quit(1 if failures else 0)
