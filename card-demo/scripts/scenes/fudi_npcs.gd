extends Node
## Nine authored residents and one unique road-bound traveller. Round-local task state.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Regions = preload("res://scripts/scenes/exploration_catalog.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const CELL := 48
const SPEED := 70.0
const TALK_RADIUS := 90.0
const REWARDS := {
	"lu-yan": {"crystal": 2, "wood": 3, "resin": 2},
	"jin-suanpan": {"crystal": 3, "copper": 2},
	"shen-heng": {"crystal": 2, "bloodgrass": 3, "iron": 2},
	"luo-zhu": {"crystal": 2, "ore": 3},
	"ye-ting": {"crystal": 2, "berry": 3, "dewleaf": 3},
	"qiao-huang": {"crystal": 2, "copper": 3, "sand": 2},
	"cen-chi": {"crystal": 2, "spirit_stone": 2},
	"xie-tingzhou": {"crystal": 2, "restflower": 3, "rush": 2},
	"wen-zhou": {"crystal": 2, "memory_sand": 3},
	"changdaozhe": {"crystal": 2, "spirit_stone": 1, "memory_sand": 2},
}
const DEFINITIONS := {
	"lu-yan": {"name":"路盐", "region":"causeway", "site":0, "tone":"blue", "quest":"这趟不能空车", "needs":[["causeway",0],["post",2]],
		"intro": "我娘以前赶车，车辕底下总绑一把空凳，说是给半路走不动的人坐。如今桥断了，我想把凳子捎回她那条街。替我去换马驿亭对对旧路，再看看寻人墙上谁还认得那块门牌。",
		"hint": "别光抄大路名。驿亭册子边上那些小箭头，都是我们赶车人绕过的坑。",
		"done": "门牌还在！我把凳子绑回车辕底下了。明儿先送寄存的东西，路上谁累了，拍两下车板我就停。",
		"after_step": 30, "revisit": "你看这凳子，卸下来横着一卡，跟担架一样宽。上回我和岑尺就是拿它，一寸一寸量完北窑下头那段石坡的。"},
	"jin-suanpan": {"name":"金算盘", "region":"post", "site":2, "tone":"yellow", "quest":"没有标价的东西", "needs":[["post",1],["post",2]],
		"intro": "有人出三倍价钱买我柜里那只旧饭盒。盖上有个小牙印，我小时候也爱这么咬。劳你看看静默收信巷的门牌，再翻翻寻人墙，看看谁家还惦记着它。",
		"hint": "记得抄门牌，别替人拆信。盒盖上那排牙印，等认领的人自己说。",
		"done": "门牌对上了，屋主人还在巷里，石化着呢。我把价签撕了，换张寄存条。保管钱？一只空饭盒，能占我多大地方。",
		"after_step": 6, "revisit": "运那只豁口铜碗花的八文钱，我又查了一次。账页背面画了九只瓷碗，就它有把手。八文钱搁在那里，我一翻账就想起它的声音。"},
	"shen-heng": {"name":"沈衡", "region":"refuge", "site":0, "tone":"red", "quest":"谁先用上这条路", "needs":[["refuge",0],["refuge",1]],
		"intro": "我当调度头一天，先把满载的车放过去了，空担架堵在坡下，抬担架的人站了一宿。你去营门和中继塔替我抄两张表，我得知道谁在等车，谁在等路。",
		"hint": "营里按床位记，塔上按人名记。一个人换了床，最容易在我手上排两趟车。",
		"done": "两张表摊开一对，这趟先放担架。空车走左边，载人的从右边下坡。名单我钉在营门口，排错了就来敲我的窗。",
		"after_step": 14, "revisit": "那晚八点零四，我挨张床摸过去，十床被子都是凉的。天亮拾一站到我跟前，我又催他报人数。现在有人到营，我先给他搬把椅子。"},
	"luo-zhu": {"name":"洛铸", "region":"kilnwood", "site":1, "tone":"yellow", "quest":"锤子先落在哪里", "needs":[["kilnwood",1],["quarry",0]],
		"intro": "我第一回修窑，嫌门梁碍事，抽了一根楔子，差点把底下的人埋了。如今温师傅的石像还抱着工具箱。替我去旧炭窑看梁，再到他工坊找找那把短尺的刻度。",
		"hint": "看尺背，温师傅用锉刀划了两道。上头量门梁，下头量站在梁底下的人。",
		"done": "照你抄的尺寸，两根撑杆就够。我把锤柄裹了布，先给师傅脚下垫稳木楔，省得敲一下，工具箱跟着颤一下。",
		"after_step": 24, "revisit": "我朝北窑那只铜碗举了半天锤，还是收起来了。师傅留的那道细缝，刚好能让走夜路的人隔着雨声认出它。"},
	"ye-ting": {"name":"叶汀", "region":"grove", "site":1, "tone":"yellow", "quest":"三次好转之后", "needs":[["grove",1],["wetland",0]],
		"intro": "照护簿上连写三回好转，家属都送鞋来了。好转的是守夜人的咳嗽，床上那人还石化着。帮我对一对药圃的菜账和药棚的便条，好吗？",
		"hint": "药棚里那张纸沾过汤，朝亮处举一举，就能看清谁喝汤、谁领药了。",
		"done": "我把名字写在每张方子最上头，另添一栏给守夜人。你瞧，那双鞋底下多了张小纸条，写着哪只脚爱磨后跟。",
		"after_step": 31, "revisit": "拾一叫我在菜账上写怕水。我问汤也算吗？他想了好一会儿，说汤得装在碗里。门边那张宽凳，我给他擦干了。"},
	"qiao-huang": {"name":"乔簧", "region":"ruins", "site":1, "tone":"yellow", "quest":"多出来的零件", "needs":[["ruins",0],["ruins",1]],
		"intro": "看见这只沾油的袖口没？我每回伸手进去，都能摸着两根一模一样的轴。上回我拆了一根，差点丢饭碗。你去灵泉接入台和维护备份库瞧瞧，它俩到底各管哪一头？",
		"hint": "接入台上有两只油杯。要是备份库里也画了两只，我就得多备一壶油了。",
		"done": "哈，两根轴，一根录来话，一根录咱们的回话！我把两只油杯刻成一进一回。下一任接手，光用指头摸也分得清。",
		"after_step": 12, "revisit": "抄本上少了七分钟，回话轴上的蜡带却连着。我拿放大镜追着那道细纹，看得两眼发花。得亏当年让陆见微追了三条街，把它装了回去。"},
	"cen-chi": {"name":"岑尺", "region":"snowridge", "site":2, "tone":"blue", "quest":"地图之外的一条街", "needs":[["snowridge",1],["snowridge",2]],
		"intro": "我给送药的画过一条近路。人家推着车回来，说我图上那条街，末尾有九级台阶。我只量了脚下，没量车轮。替我从霜脊信标走到望远台，记记哪儿能让两个人并肩过。",
		"hint": "试试蹲下来瞧。人站着能看见的路牌，躺在担架上的人未必看得见。",
		"done": "并肩走得过的地方，我都描了双线。那九级台阶旁也添了一条虚线，等我推着药车亲自走通，再把它描实。",
		"after_step": 30, "revisit": "霜脊、北窑、石坡、渡口，这段路我描实了。你问救援队后来走了哪条？我也在等他们回来，亲手往图上添这一笔。"},
	"xie-tingzhou": {"name":"谢停舟", "region":"wetland", "site":1, "tone":"red", "quest":"醒来之前，请先敲门", "needs":[["wetland",1],["wetland",2]],
		"intro": "我娘还醒着的时候，最烦我不敲门就闯进去。她石化后，我夜夜去换灯，还是先敲三下。渡口和长亭也有人留过话，你替我看看，他们想让灯挂在哪一边？",
		"hint": "别漏了长亭梁下那张菜单。上头沾着油，留的话却比我那盏灯亮。",
		"done": "晚到也留饭。好，我把灯挂到门外，过路人能照见这几个字，屋里的人也能安静歇着。今夜我照旧先敲三下。",
		"after_step": 18, "revisit": "答应拾一的破缸找着了。等来年落第一场雨，我就把莲子种下去，搁在窗台边，让我娘也能看见。"},
	"wen-zhou": {"name":"闻昼", "region":"archive", "site":0, "tone":"red", "quest":"神谕的三个版本", "needs":[["archive",0],["archive",2]],
		"intro": "这句神谕，我抄过三遍。头一遍写等，第二遍写走，第三遍那张纸叫雨泡花了。偏偏有人拿着我的字，要替石化的人搬家。请你查查索引台和署名校验室，我当初抄的是谁的本子？",
		"hint": "认我的笔迹有个窍门。凡是抄不清的字，我都在旁边点个小圈。",
		"done": "原来三张纸有两个底本。我把它们分开装订，另夹一页写清哪几个字是我添的。搬家的事，先把屋主自己留的话找齐。",
		"after_step": 27, "revisit": "那份急报，我把折起来的报头摊平了。霜脊信标四个字，一个也不能裁。往后我给人抄信，头一行先念给他听。"},
	"changdaozhe": {"name":"长祷者", "region":"", "site":0, "tone":"blue", "quest":"有人回答了我", "needs":[["wetland",1],["archive",1]],
		"intro": "我挑着货担走夜路，怕黑，就边走边哼。昨夜哼到一半，水底下竟有人接了下一句。劳你看看雨灯渡口留了什么，再去异本保管库瞧瞧，旧时也有人听过吗？",
		"hint": "若两份抄本说得不一样，两份都带给我。我这副担子，一边正好挂一本。",
		"done": "渡口有人留灯，抄本里却找不着那句曲子。今晚我还走这条路，唱到那儿就停一停。万一有人在等着接呢？",
		"after_step": 29, "revisit": "前几日听见两声脆响，末尾拖了个长音。隔了半晌，远处多了一声闷的。我把货担搁在地上，轻轻回了一下。"},
}
var game
var rng := RandomNumberGenerator.new()
var actors: Dictionary = {}
var tasks: Dictionary = {}
var grids: Dictionary = {}
var wander_region := ""
var wander_foot := Vector2.ZERO
var wander_route := PackedVector2Array()
var wander_exit := ""
var wander_gate := Vector2.ZERO
var wander_wait := 3.0
var visited_regions: Array[String] = []
var clock := 0.0
var herbalist: Vector2
var errands := PackedVector2Array()
var at_market := false
var delivery_wait := 0.0
static var fixed_positions: Dictionary = {}

static func fixed_position(id: String) -> Vector2:
	if fixed_positions.has(id): return fixed_positions[id]
	var config: Dictionary = DEFINITIONS[id]
	var map_id: String = config.region
	var origin := Maps.site_position(map_id, int(config.site))
	# Offset from the existing investigation radius; stay on its visible road.
	for radius: float in [176.0, 208.0, 256.0, 304.0]:
		for i in range(24):
			var point := origin + Vector2.from_angle(TAU * i / 24.0) * radius
			if not Maps.walkable(map_id, point, 32): continue
			var clear := true
			for site: Array in Maps.MAPS[map_id].sites:
				if point.distance_to(site[1] * Maps.MAPS[map_id].size) < 160: clear = false
			if point.distance_to(Maps.MAPS[map_id].spawn * Maps.MAPS[map_id].size) < 165: clear = false
			for gate: Array in Maps.MAPS[map_id].exits:
				if point.distance_to(gate[1] * Maps.MAPS[map_id].size) < 190: clear = false
			if clear:
				fixed_positions[id] = point
				return point
	push_error("No safe NPC placement for " + id)
	return origin

static func reserved(map_id: String, point: Vector2) -> bool:
	for id: String in DEFINITIONS:
		if DEFINITIONS[id].region == map_id and point.distance_to(fixed_position(id)) < 230:
			return true
	return false

func _ready() -> void:
	game = get_parent()
	herbalist = fixed_position("ye-ting")
	rng.randomize()
	for id: String in DEFINITIONS:
		tasks[id] = "available"
		var actor := Node2D.new()
		actor.name = id.replace("-", "_")
		actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sprite := Sprite2D.new()
		sprite.name = "Body"
		sprite.texture = load("res://assets/characters/npcs/%s.png" % id)
		sprite.centered = false
		sprite.position = Vector2(-48, -122)
		sprite.scale = Vector2(2, 2)
		actor.add_child(sprite)
		var marker := Sprite2D.new()
		marker.name = "QuestMarker"
		marker.position = Vector2(0, -155)
		marker.scale = Vector2(2, 2)
		actor.add_child(marker)
		game.world_canvas.add_child(actor)
		actors[id] = actor
	wander_region = Maps.IDS[rng.randi_range(0, Maps.IDS.size() - 1)]
	wander_foot = _grid_point(wander_region, Maps.MAPS[wander_region].spawn * Maps.MAPS[wander_region].size)
	visited_regions.append(wander_region)
	game.world_canvas.draw.connect(_draw_names)
	game.tools.atlas.set_meta("wander_provider", wander_rumor)
	game.minimap.draw.connect(draw_minimap)
	refresh()

func wander_rumor() -> String:
	return wander_region if tasks.changdaozhe != "available" else ""

func task_state(id: String) -> String:
	if tasks[id] != "active": return tasks[id]
	for need: Array in DEFINITIONS[id].needs:
		if not game.states[need[0]].visited[int(need[1])]: return "active"
	return "ready"

func _process(delta: float) -> void:
	if game.is_processing(): tick(delta)
	refresh()

func tick(delta: float) -> void:
	if delta <= 0 or game.boss_room.active or game._paused() or game.finished: return
	clock += minf(delta, 0.1)
	if game.region == "grove" and game.interiors.state.grove >= 3:
		_deliver_herbs(minf(delta, 0.1))
	# Stop beside the player so E can reliably start a conversation.
	if game.region == wander_region and game.player_foot.distance_to(wander_foot) < 130: return
	var budget := SPEED * minf(delta, 0.1)
	if wander_wait > 0:
		wander_wait = maxf(0, wander_wait - minf(delta, 0.1))
		return
	if wander_route.is_empty():
		if not wander_exit.is_empty():
			_cross_border()
		else:
			plan_route()
		return
	while budget > 0 and not wander_route.is_empty():
		var target: Vector2 = wander_route[0]
		var step := minf(budget, minf(10.0, wander_foot.distance_to(target)))
		var next := wander_foot.move_toward(target, step)
		if not Maps.walkable(wander_region, next, 20):
			wander_route.clear()
			wander_exit = ""
			wander_wait = 1.0
			return
		wander_foot = next
		budget -= step
		if wander_foot.distance_to(target) < 0.01: wander_route.remove_at(0)
		if step <= 0: break

# After the first meal, Ye Ting carries herbs between the garden and the new market.
func _deliver_herbs(delta: float) -> void:
	if herbalist.distance_to(game.player_foot) < 115: return
	if delivery_wait > 0:
		delivery_wait -= delta
		return
	if errands.is_empty():
		var destination: Vector2 = fixed_position("ye-ting") if at_market else game.Routes.MARKET + Vector2(125, 0)
		errands = _grid("grove").get_point_path(_cell("grove", herbalist), _cell("grove", destination))
		errands.append(destination)
		at_market = not at_market
	herbalist = herbalist.move_toward(errands[0], SPEED * delta)
	if herbalist == errands[0]:
		errands.remove_at(0)
		if errands.is_empty(): delivery_wait = 7.0

func _grid(map_id: String) -> AStarGrid2D:
	if grids.has(map_id): return grids[map_id]
	var extent: Vector2 = Maps.MAPS[map_id].size
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(ceili(extent.x / CELL), ceili(extent.y / CELL)))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL / 2.0, CELL / 2.0)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(grid.region.size.x):
		for y in range(grid.region.size.y):
			var cell := Vector2i(x, y)
			grid.set_point_solid(cell, not Maps.walkable(map_id, grid.get_point_position(cell), 40))
	grids[map_id] = grid
	return grid

func _cell(map_id: String, point: Vector2) -> Vector2i:
	var grid := _grid(map_id)
	var center := Vector2i(floori(point.x / CELL), floori(point.y / CELL))
	var best := center
	var distance := INF
	for x in range(center.x - 8, center.x + 9):
		for y in range(center.y - 8, center.y + 9):
			var cell := Vector2i(x, y)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
			var d := grid.get_point_position(cell).distance_squared_to(point)
			if d < distance:
				distance = d
				best = cell
	return best

func _grid_point(map_id: String, point: Vector2) -> Vector2:
	return _grid(map_id).get_point_position(_cell(map_id, point))

func plan_route() -> bool:
	var gates: Array = Maps.MAPS[wander_region].exits.duplicate()
	# Random among as-yet unvisited neighbouring maps, then ordinary random travel.
	var fresh: Array = []
	for gate: Array in gates:
		if not visited_regions.has(str(gate[0])): fresh.append(gate)
	if not fresh.is_empty(): gates = fresh
	var offset := rng.randi_range(0, gates.size() - 1)
	for i in range(gates.size()):
		var gate: Array = gates[(offset + i) % gates.size()]
		var goal: Vector2 = gate[1] * Maps.MAPS[wander_region].size
		var grid := _grid(wander_region)
		var path := grid.get_point_path(_cell(wander_region, wander_foot), _cell(wander_region, goal))
		if path.is_empty(): continue
		wander_route = path
		wander_gate = goal
		wander_exit = gate[0]
		return true
	wander_wait = 2.0
	return false

func _cross_border() -> void:
	var previous := wander_region
	wander_region = wander_exit
	wander_exit = ""
	var arrival := Maps.arrival_point(wander_region, previous)
	wander_foot = _grid_point(wander_region, arrival)
	if not visited_regions.has(wander_region): visited_regions.append(wander_region)
	wander_wait = rng.randf_range(3, 8)

func region_of(id: String) -> String:
	return wander_region if id == "changdaozhe" else str(DEFINITIONS[id].region)

func position_of(id: String) -> Vector2:
	if id == "ye-ting": return herbalist
	return wander_foot if id == "changdaozhe" else fixed_position(id)

func refresh() -> void:
	for id: String in actors:
		var actor: Node2D = actors[id]
		actor.visible = not game.boss_room.active and region_of(id) == game.region
		if not actor.visible: continue
		actor.position = position_of(id)
		actor.z_index = 3 if actor.position.y >= game.player_foot.y else 1
		var marker: Sprite2D = actor.get_node("QuestMarker")
		var state := task_state(id)
		marker.visible = state in ["active", "ready"]
		if marker.visible:
			var key := "%s-question" % DEFINITIONS[id].tone
			if marker.get_meta("art_key", "") != key:
				marker.texture = load("res://assets/ui/quest-markers/%s.png" % key)
				marker.set_meta("art_key", key)
			marker.modulate = Color(0.65, 0.65, 0.65, 0.8) if state == "active" else Color.WHITE
			marker.position.y = -155 + floorf(sin(clock * 2.8) * 2)
	game.model.z_index = 2

func _draw_names() -> void:
	if game.boss_room.active: return
	for id: String in actors:
		if region_of(id) == game.region:
			game.draw_interaction(position_of(id), DEFINITIONS[id].name, game.focus.get("npc_id") == id)

func interaction_target() -> Dictionary:
	var result := {}
	var nearest := TALK_RADIUS
	for id: String in actors:
		if region_of(id) != game.region: continue
		var distance: float = game.player_foot.distance_to(position_of(id))
		if distance < nearest:
			nearest = distance
			result = {"kind":"npc", "npc_id":id, "name":"与%s交谈" % DEFINITIONS[id].name, "distance":distance}
	return result

func talk(id: String) -> void:
	if not DEFINITIONS.has(id): return
	var config: Dictionary = DEFINITIONS[id]
	var state := task_state(id)
	if state == "available":
		tasks[id] = "active"
	elif state == "ready":
		tasks[id] = "complete"
		for item: String in REWARDS[id]:
			game.inventory[item] += REWARDS[id][item]
		game.rewards.announce("完成委托", config.quest)
	var message: String = config.intro
	if state == "active": message = config.hint
	if state == "ready" or state == "complete": message = config.done
	if state == "complete" and game.main_quest.step >= config.after_step: message = config.revisit
	game.dialogue_text.text = "%s：“%s”\n\n调查进度\n%s" % [config.name, message, progress_text(id)]
	var rewards := PackedStringArray()
	for item: String in REWARDS[id]:
		rewards.append("%s×%d" % [Regions.MATERIALS[item].name, REWARDS[id][item]])
	game.dialogue_text.text += "\n\n委托报酬 · " + "、".join(rewards)
	match id:
		"luo-zhu": game.dialogue_text.text += "\n回报后，金属融合每次少用 1 份材料，最少用 1 份。"
		"ye-ting": game.dialogue_text.text += "\n回报后，每制作两份补给或秘药，额外获得一份同款。符箓除外。"
		"changdaozhe": game.dialogue_text.text += "\n打开 M 舆图，可查看长祷者当前所在区域。"
	game.dialogue.show()
	game.sound_requested.emit("discovery")
	game.model.update_movement(Vector2.ZERO, 0)
	refresh()
	game._refresh_ui()
	if game.persistence != null: game.persistence.request_save()

func progress_text(id: String) -> String:
	var parts: Array[String] = []
	for need: Array in DEFINITIONS[id].needs:
		parts.append("%s%s·%s" % ["✓" if game.states[need[0]].visited[int(need[1])] else "○", Regions.REGIONS[need[0]].name, Maps.MAPS[need[0]].sites[int(need[1])][0]])
	return "；".join(parts)

func journal_lines() -> Array[String]:
	var lines: Array[String] = ["\n人物委托 · 红色主线 / 黄色人物 / 蓝色探索 · 暗？进行中，亮？可回报"]
	for id: String in tasks:
		if tasks[id] == "available": continue
		var state := task_state(id)
		lines.append("%s《%s》·%s\n%s" % [DEFINITIONS[id].name, DEFINITIONS[id].quest, {"active":"进行中", "ready":"可回报", "complete":"已完成"}[state], progress_text(id)])
	return lines

func draw_minimap() -> void:
	for id: String in actors:
		if region_of(id) == game.region:
			game.minimap.mark(position_of(id), game.minimap.Icon.TRAVELER if id == "changdaozhe" else game.minimap.Icon.NPC)

func play_visible() -> Array:
	var result: Array = []
	if game._paused() or game.finished: return result
	for id: String in actors:
		if region_of(id) != game.region: continue
		var world := position_of(id)
		if not game.fog.in_sight(world) or not game.fog.in_sight(world - Vector2(0,155)): continue
		var foot: Vector2 = game.world_to_screen(world)
		var bounds := Rect2(foot - Vector2(48, 175) * game.WORLD_ZOOM, Vector2(96, 200) * game.WORLD_ZOOM)
		# Only fully drawn actors; never expose other maps, routes or unaccepted text.
		if not game.ARENA.encloses(bounds): continue
		var state := task_state(id)
		var named: bool = game.player_foot.distance_to(world) < 140 and (game.focus.is_empty() or game.focus.get("npc_id") == id)
		result.append({"name":DEFINITIONS[id].name if named else "旅人", "x":foot.x, "y":foot.y, "kind":"npc", "head_marker":"%s色？%s" % [{"red":"红", "yellow":"黄", "blue":"蓝"}[DEFINITIONS[id].tone], "（暗）" if state == "active" else ""] if state in ["active", "ready"] else "无", "interaction":"靠近按E交谈"})
	return result
