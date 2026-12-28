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
	if not ProjectSettings.get_setting("application/config/use_custom_user_dir", false) or not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("Cun-NpcExchange-"):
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
		check(exchange.treasure_button.visible == (id == "jin-suanpan"), "珍藏只在金算盘处显示: " + id)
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
	await check_treasure()
	ProjectSettings.set_setting("fudi/persistence_enabled", true)
	game.restart()
	await frames()
	game = current_scene
	game.set_process(false)
	check(game.npc_exchange.stock == initial_stock and game.inventory[item] == 0 and game.inventory.crystal == 0, "重开清空购买并恢复库存，不赠送初始货币")
	check(game.equipment.outfit_dye == "locked", "新一轮恢复上衣原色及珍藏解锁进度")
	await check_missing_slots()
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

func check_treasure() -> void:
	var exchange = game.npc_exchange
	var gear = game.equipment
	var buttons: Dictionary = exchange.treasure_buttons
	var bosses: Dictionary = game.get_node("Bosses").bosses
	for id in ["H01", "H02", "H03"]: bosses[id].hp = 0
	await meet("jin-suanpan")
	game.inventory.crystal = 50
	var stock: Dictionary = exchange.stock.duplicate(true)
	await click(exchange.treasure_button)
	check(buttons.top.disabled and buttons.dye.disabled and not exchange.buy_treasure("top"), "三位地图首领战败时仅可预览珍藏")
	bosses.H04.hp = 0
	await click(exchange.shop_button)
	check(not exchange.buy_treasure("top"), "普通购买页不能开启礼匣")
	await click(exchange.treasure_button)
	var panel: Rect2 = game.dialogue.get_global_rect()
	check(Rect2(0,0,1280,720).encloses(panel) and panel.encloses(buttons.dye.get_global_rect()) and panel.encloses(exchange.feedback.get_global_rect()), "720p 完整显示秘色和珍藏反馈")
	check(not buttons.top.disabled and not buttons.dye.disabled and not exchange.buy_treasure("weapon"), "四位首领开启珍藏，武器不能抽取")
	await capture("npc_treasure")
	await click(buttons.dye)
	await click(buttons.top)
	check(game.inventory.crystal == 50 and gear.outfit_dye == "locked" and exchange.confirming == "top", "改选商品不扣款，仅确认当前部位")
	await click(exchange.talk_button)
	await click(exchange.treasure_button)
	await click(buttons.top)
	check(game.inventory.crystal == 50 and exchange.confirming == "top", "切页取消上一次开匣确认")
	var foot: Vector2 = game.player_foot
	game.player_foot += Vector2(400, 0)
	check(not exchange.buy_treasure("top") and game.inventory.crystal == 50, "开匣确认时仍校验距离")
	game.player_foot = foot
	await click(buttons.top)
	var top := "s4-top@mutated" if game.inventory["s4-top@mutated"] == 1 else "s5-top@mutated"
	check(game.inventory.crystal == 32 and game.inventory["s4-top@mutated"] + game.inventory["s5-top@mutated"] == 1 and exchange.feedback.text.contains(exchange.Loot.ITEMS[top].name), "18 灵晶获得所选部位的覆潮或蚀月异变装备")
	check(gear.equip_item(top), "礼匣产出可穿戴")
	var bonus: Dictionary = gear.bonuses()
	var id := top.get_slice("-", 0)
	var snow := Color(gear.Hero.SNOW_TOP[id])
	await click(buttons.dye)
	await click(buttons.dye)
	check(game.inventory.crystal == 0 and gear.outfit_dye == "on" and buttons.dye.disabled and gear.bonuses() == bonus, "32 灵晶解锁绛雪并立即切换，不改变战斗数值")
	for actor in [game.model, game.interiors.hero, game.interiors.reflection, gear.equipped_portrait]:
		check(actor.reward_material.get_shader_parameter("dyes")[0] == snow, "野外、室内、镜像与装备预览同步上衣秘色")
	check(buttons.top.disabled and not exchange.buy_treasure("top"), "余额不足禁购礼匣")
	game.inventory.crystal = 90
	exchange._refresh_stock()
	check(buttons.dye.disabled and not exchange.buy_treasure("dye"), "足额时也不会重复购买已解锁的绛雪")
	for slot in ["legs", "boots", "necklace", "ring", "ring"]:
		var before: int = game.inventory["s4-%s@mutated" % slot] + game.inventory["s5-%s@mutated" % slot]
		await click(buttons[slot])
		await click(buttons[slot])
		var count: int = game.inventory["s4-%s@mutated" % slot] + game.inventory["s5-%s@mutated" % slot]
		check(count == before + 1, "可按所选部位重复开匣 " + slot)
	check(game.inventory.crystal == 0 and exchange.stock == stock, "五匣共扣 90 灵晶，限量库存不变")
	await click(exchange.close_button)
	gear.open()
	await click(gear.dye_button)
	check(gear.outfit_dye == "off" and game.model.reward_material.get_shader_parameter("dyes")[0] == Color(gear.Hero.DYES[id][0]), "装备栏可切回原色")
	await click(gear.dye_button)
	check(gear.outfit_dye == "on" and game.model.reward_material.get_shader_parameter("dyes")[0] == snow, "免费重新启用上衣秘色")
	check(gear.equipped_portrait.is_visible_in_tree() and gear.equipped_portrait.reward_material.get_shader_parameter("dyes")[0] == snow, "装备栏直接展示人物衣装秘色")
	await capture("outfit_snow")
	gear.close()

func check_missing_slots() -> void:
	var exchange = game.npc_exchange
	var bosses: Dictionary = game.get_node("Bosses").bosses
	var buttons: Dictionary = exchange.treasure_buttons
	game.inventory.crystal = 90
	for id in ["H01", "H02", "H07"]: bosses[id].hp = 0
	await meet("jin-suanpan")
	await click(exchange.treasure_button)
	check(buttons["s4-ring"].disabled and not exchange.buy_treasure("s4-ring") and exchange.confirming == "", "只有三胜时击败渊君也不能定向购买")
	bosses.H03.hp = 0
	game.inventory["s4-top"] = 1
	game.inventory["s4-boots@mutated"] = 1
	var fused: String = game.equipment.fusion.register_item("s4-legs@mutated", 1)
	game.inventory[fused] = 1
	exchange._refresh_stock()
	check(buttons["s4-top"].disabled and buttons["s4-boots"].disabled and buttons["s4-legs"].disabled, "普通、异变与融合按同一原件收录")
	check(not buttons["s4-ring"].disabled and buttons["s5-ring"].disabled and not exchange.buy_treasure("s5-ring"), "渊君只解锁覆潮，未击败狩主不能指定蚀月")
	check(not exchange.buy_treasure("s3-ring") and not exchange.buy_treasure("s4-weapon") and not exchange.buy_treasure("s4-ring@mutated"), "拒绝非目标套装、武器及未列出的商品 ID")
	var rng: int = game.loot_rng.state
	await click(buttons["s4-necklace"])
	await click(buttons["s4-ring"])
	check(exchange.confirming == "s4-ring" and exchange.feedback.text.contains("覆潮玉戒") and game.inventory.crystal == 90, "改选缺件需重新确认，显示实际装备名")
	await capture("npc_treasure_missing")
	var panel: Rect2 = game.dialogue.get_global_rect()
	check(root.get_visible_rect().encloses(panel) and buttons.values().all(func(button): return panel.encloses(button.get_global_rect())), "三排礼匣与衣装按钮均在面板内")
	game.inventory["s4-ring"] = 1
	check(not exchange.buy_treasure("s4-ring") and game.inventory.crystal == 90, "确认时重新核对行囊，已收录不扣款")
	await click(exchange.recycle_button)
	await click(exchange.treasure_button)
	await click(buttons["s4-necklace"])
	await click(buttons["s4-necklace"])
	check(game.inventory["s4-necklace@mutated"] == 1 and game.inventory.crystal == 72 and game.loot_rng.state == rng, "18 灵晶必得选中异变覆潮件，不消耗随机序列")
	check(buttons["s4-necklace"].disabled and buttons["s4-necklace"].text == "已收录" and not exchange.buy_treasure("s4-necklace") and game.inventory.crystal == 72, "收录后按钮锁定，重复确认不能再次购买")
	await click(exchange.recycle_button)
	check(not exchange.dismantle_gear("s4-necklace@mutated") and exchange.dismantle_gear("s4-necklace@mutated"), "异变补缺件仍可正常二次确认拆解")
	bosses.H08.hp = 0
	await click(exchange.treasure_button)
	check(buttons["s4-necklace"].disabled and not exchange.buy_treasure("s4-necklace") and game.inventory.crystal == 75, "拆解后保持图鉴记录，无法反复定向购入")
	await click(buttons["s5-ring"])
	await click(buttons["s5-ring"])
	check(game.inventory["s5-ring@mutated"] == 1 and game.inventory.crystal == 57, "击败狩主后同部位可单独补齐蚀月")
	await click(exchange.close_button)
	game.inventory["s1-ring"] = 1
	game.equipment.open()
	var fused_ring: Dictionary = game.equipment.fusion.fuse("s1-ring", 0, "s5-ring@mutated")
	check(fused_ring.ok and game.book.codex.spent.has("s5-ring"), "指定件作融合材料后记录保留")
	game.equipment.close()
	await frames()
	game = await load_scene("res://scenes/Fudi.tscn")
	await meet("jin-suanpan")
	exchange = game.npc_exchange
	await click(exchange.treasure_button)
	buttons = exchange.treasure_buttons
	check(game.inventory.crystal == 57 and buttons["s4-necklace"].disabled and buttons["s5-ring"].disabled and not buttons["s5-boots"].disabled, "重载后已拆解及已消耗的指定件保持禁购")
	check(not buttons.ring.disabled and not exchange.buy_treasure("ring") and exchange.buy_treasure("ring") and game.inventory.crystal == 39, "已收录部位仍可按原价购买随机礼匣")
	await click(exchange.close_button)
