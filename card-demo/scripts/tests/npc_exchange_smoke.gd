extends "res://scripts/tests/exploration_smoke.gd"
const Shops = preload("res://scripts/scenes/npc_shop_catalog.gd")

func meet(id: String) -> void:
	game.dialogue.hide()
	game.enter_region(game.npcs.region_of(id))
	game.player_foot = game.npcs.position_of(id)
	game.model.position = game.player_foot
	game._update_camera()
	key(KEY_E)
	key(KEY_E, false)
	await frames()

func run_checks() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-NpcExchange-"):
		quit(2)
		return
	await frames()
	var data = root.get_node("DataManager")
	data.write_save()
	var saved := FileAccess.get_file_as_string(data.SAVE_PATH)
	game = await load_scene("res://scenes/Fudi.tscn")
	var exchange = game.npc_exchange
	var initial_stock: Dictionary = exchange.stock.duplicate(true)
	for id: String in game.npcs.DEFINITIONS:
		await meet(id)
		check(game.dialogue.visible and exchange.active_id == id and exchange.layout.visible and game._paused(), "近处E打开人物面板并暂停: " + id)
		var npc: Dictionary = game.npcs.DEFINITIONS[id]
		check(exchange.portrait.texture != null and exchange.portrait.texture.resource_path == "res://assets/characters/fudi-portraits/%s.png" % id and exchange.conversation.text.contains(npc.intro), "使用对应半身立绘并保留委托交流: " + id)
		check(exchange.portrait.is_visible_in_tree() and exchange.portrait.size == Vector2(256, 320) and exchange.portrait.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "二倍像素立绘完整显示: " + id)
		check(exchange.quest.is_visible_in_tree() and exchange.quest.text == "已接取 · " + npc.quest, "默认页显示接取结果和任务名: " + id)
		check(exchange.shop.visible == Shops.is_merchant(id) and exchange.shop_button.visible == Shops.is_merchant(id) and exchange.recycle_button.visible == Shops.is_merchant(id), "仅六位商人开放购买和回收，默认打开购买页: " + id)
		var panel: Rect2 = game.dialogue.get_global_rect()
		check(Rect2(0,0,1280,720).encloses(panel) and panel.encloses(exchange.close_button.get_global_rect()) and panel.encloses(exchange.feedback.get_global_rect()), "人物面板和离开按钮完整可见: " + id)
		check(panel.encloses(exchange.portrait.get_global_rect()) and panel.encloses(exchange.note.get_global_rect()) and panel.encloses(exchange.quest.get_global_rect()), "立绘、人物介绍和委托状态在面板内: " + id)
		if id == "ye-ting" or id == "xie-tingzhou": await capture("npc_" + id)
		check(game.play_visible().get("world_occluded", false), "人物面板遮挡世界观察: " + id)
		key(KEY_ESCAPE)
		key(KEY_ESCAPE, false)
		await frames()
		check(not game.dialogue.visible and not exchange.layout.visible and not game._paused(), "Esc关闭人物面板恢复探索: " + id)
	await meet("changdaozhe")
	check(exchange.title.text.contains("稀有货品") and exchange.buy_buttons.size() == 6, "长祷者有独立高阶稀有货架")
	var item := "w03-prism-saber@mutated"
	var empty_wallet: Dictionary = game.inventory.duplicate()
	check(exchange.buy_buttons[item].disabled and not exchange.buy(item) and game.inventory == empty_wallet and exchange.stock == initial_stock, "不足灵晶不能购买，不扣物品也不扣库存")
	game.inventory.crystal = 40
	await meet("changdaozhe")
	await capture("npc_rare_shop")
	await click(exchange.buy_buttons[item])
	check(game.inventory.crystal == 28 and game.inventory[item] == 1 and exchange.stock.changdaozhe[item] == 0, "真实点击购买扣12灵晶并获得一件高阶装备")
	check(exchange.buy_buttons[item].disabled and exchange.buy_buttons[item].text == "已售罄" and not exchange.buy(item) and game.inventory.crystal == 28, "售罄及重复购买不再扣款")
	check(not exchange.buy("wood") and not exchange.buy("unknown") and game.inventory.crystal == 28, "拒绝货架外物品与未知ID")
	await click(exchange.talk_button)
	check(exchange.conversation.visible and not exchange.shop.visible and not exchange.buy("memory_sand"), "切换交流页，交流页不能误购买")
	await capture("npc_conversation")
	await click(exchange.shop_button)
	var foot: Vector2 = game.player_foot
	var cooldowns: Dictionary = game.cooldowns.duplicate()
	key(KEY_D)
	key(KEY_J)
	game._process(1)
	key(KEY_D, false)
	key(KEY_J, false)
	for code: int in [KEY_M, KEY_B, KEY_C]:
		key(code)
		key(code, false)
	check(game.player_foot == foot and game.cooldowns == cooldowns and not game.tools.is_open() and not game.equipment.is_open() and not game.journal.visible, "交易阻止移动、攻击和其他面板快捷键穿透")
	var wander: Vector2 = game.npcs.wander_foot
	game.npcs.tick(1)
	check(game.npcs.wander_foot == wander, "交易期间巡游商人停留")
	game.player_foot += Vector2(500,0)
	check(not exchange.buy("memory_sand"), "购买时重新校验交谈距离")
	game.player_foot = foot
	await click(exchange.close_button)
	check(not exchange.buy("memory_sand"), "关闭面板后不能购买")
	game.equipment.open()
	check(game.equipment.equip_item(item) and game.equipment.equipped.weapon == item, "买入稀有装备可由原装备系统穿戴")
	game.equipment.close()
	await meet("lu-yan")
	game.inventory.crystal = 5
	exchange._refresh_stock()
	var owned: int = game.inventory.wood
	await click(exchange.buy_buttons.wood)
	check(game.inventory.wood == owned + 1 and game.inventory.crystal == 4 and exchange.stock["lu-yan"].wood == 3, "普通行商材料交易实际生效")
	await capture("npc_common_shop")
	game.dialogue.hide()
	await frames()
	game.enter_region("grove")
	await meet("lu-yan")
	check(exchange.stock["lu-yan"].wood == 3 and exchange.stock.changdaozhe[item] == 0, "跨图及重开窗口不刷新库存")
	for need: Array in game.npcs.DEFINITIONS["lu-yan"].needs:
		game.states[need[0]].visited[need[1]] = true
	await meet("lu-yan")
	check(exchange.shop.visible and exchange.quest.text == "已回报 · " + game.npcs.DEFINITIONS["lu-yan"].quest and exchange.conversation.text.contains(game.npcs.DEFINITIONS["lu-yan"].done), "交付后商品页显示回报结果并更新对话")
	check(game.inventory.crystal == 6 and game.inventory.wood == owned + 4 and game.inventory.resin == 2 and exchange.wallet.text.contains("持有灵晶 6"), "路盐回报即时进入行囊和商店余额")
	check(exchange.conversation.text.contains("灵晶×2、木料×3、松脂×2"), "委托对话列明实际回报")
	await check_recycling(item)
	game.dialogue.hide()
	await frames()
	game.player_foot = Maps.site_position(game.region, 0)
	game.interact()
	await frames()
	check(game.dialogue.visible and not exchange.layout.visible and exchange.original_layout.visible and game.dialogue.size.y <= 300, "调查对话恢复原布局，人物面板不污染旧地标交互")
	game.dialogue.hide()
	game.restart()
	await frames()
	game = current_scene
	game.set_process(false)
	check(game.npc_exchange.stock == initial_stock and game.inventory[item] == 0 and game.inventory.crystal == 0, "重开清空购买并恢复库存，不赠送初始货币")
	check(FileAccess.get_file_as_string(data.SAVE_PATH) == saved, "交易不修改灵伴存档")
	print("NPC_EXCHANGE_RESULT: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	await create_timer(0.5).timeout
	quit(1 if failures else 0)

func check_recycling(worn: String) -> void:
	var exchange = game.npc_exchange
	var stock: Dictionary = exchange.stock.duplicate(true)
	var fused: String = game.equipment.fusion.register_item(worn, 1)
	var boots := "s1-boots"
	game.inventory[fused] = 1
	game.inventory[boots] = 1
	game.inventory[worn] = 2
	game.inventory.wood = 5
	game.inventory.iron = 3
	game.inventory.ore = 2
	game.inventory.memory_sand = 1
	game.inventory.spirit_stone = 1
	var start: int = game.inventory.crystal
	check(not exchange.sell_material("wood") and not exchange.dismantle_gear(boots), "购买页不能回收")
	await click(exchange.recycle_button)
	check(exchange.recycle.visible and not exchange.shop.visible and not exchange.buy("wood"), "回收页不能购买")
	var panel: Rect2 = game.dialogue.get_global_rect()
	check(Rect2(0,0,1280,720).encloses(panel) and panel.encloses(exchange.recycle.get_global_rect()) and panel.encloses(exchange.feedback.get_global_rect()), "回收页和交易提示完整显示在720p内")
	check(exchange.recycle_counts[worn].text == "可用 1" and not exchange.recycle_buttons.has(fused), "已扣穿戴数量，融合装不列入拆解")
	await capture("npc_recycle")
	var foot: Vector2 = game.player_foot
	game.player_foot += Vector2(500, 0)
	check(not exchange.sell_material("wood") and not exchange.dismantle_gear(boots), "回收与拆解重新检查商人距离")
	game.player_foot = foot
	check(not exchange.sell_material("crystal") and not exchange.sell_material("unknown") and not exchange.dismantle_gear("wood"), "拒绝未列入回收规则的物品和非装备")
	check(not exchange.dismantle_gear(fused) and game.inventory[fused] == 1, "已融合的异变装备不能拆解")
	await click(exchange.recycle_buttons.wood)
	check(game.inventory.wood == 1 and game.inventory.crystal == start + 1 and exchange.recycle_buttons.wood.disabled and not exchange.sell_material("wood"), "点击兑换四份木料，剩余不足一组不能再换")
	for id: String in ["iron", "ore", "memory_sand", "spirit_stone"]:
		check(exchange.sell_material(id) and game.inventory[id] == 0, "按各档整组兑换: " + id)
	check(game.inventory.crystal == start + 5, "五组材料共换五灵晶")
	exchange.recycle.ensure_control_visible(exchange.recycle_buttons[boots])
	await click(exchange.recycle_buttons[boots])
	check(game.inventory[boots] == 0 and game.inventory.ore == 1 and game.inventory.crystal == start + 6 and not exchange.dismantle_gear(boots), "普通拆解得一灵晶一玄铁，不能重复拆空")
	exchange.recycle.ensure_control_visible(exchange.recycle_buttons[worn])
	await click(exchange.recycle_buttons[worn])
	check(exchange.recycle_buttons[worn].text == "确认拆解" and game.inventory[worn] == 2 and game.inventory.crystal == start + 6, "首次点击异变装备仅请求确认")
	await click(exchange.talk_button)
	await click(exchange.recycle_button)
	await click(exchange.recycle_buttons[worn])
	check(game.inventory[worn] == 2, "切页取消异变装备拆解确认")
	await click(exchange.recycle_buttons[worn])
	check(game.inventory[worn] == 1 and game.equipment.equipped.weapon == worn and game.inventory.crystal == start + 9 and game.inventory.ore == 3, "确认后仅拆备用异变装备，得三灵晶二玄铁")
	check(exchange.recycle_buttons[worn].disabled and not exchange.dismantle_gear(worn) and exchange.stock == stock, "穿戴中的最后一件不能拆解，回收不改变商店库存")
	check(game.consumed_gear == 2, "成绩单保留拆解的两件装备，取消及拒绝拆解不计入")
	await click(exchange.close_button)
	check(not exchange.sell_material("ore") and not exchange.dismantle_gear(worn), "关闭面板后禁止交易")
