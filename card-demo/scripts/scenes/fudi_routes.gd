extends Node
## One-way terrain changes. Unfinished ambushes relaunch on the crossing itself.
const Maps = preload("res://scripts/scenes/fudi_maps.gd")
const Guards = preload("res://scripts/scenes/fudi_guards.gd")
const UI = preload("res://scripts/scenes/exploration_style.gd")
const INITIAL := {"wetland": 0, "causeway": 0}
const SLUICE := Vector2(2270, 552)
const SLUICE_HERBS := [Vector2(2320, 1100), Vector2(2190, 1930), Vector2(2490, 1870), Vector2(2800, 1760)]
const TIMBER := Vector2(1296, 2100)
const CROSSING := Vector2(2180, 1232)
const MARKET := Vector2(1730, 1635)
const MIRRORS := [Vector2(1800, 2470), Vector2(3200, 2470)]
const AMBUSH := {"wetland": Vector2(2346, 1800), "causeway": Vector2(2736, 1232)}
const SIGNS := {
	"grove": [Vector2(2500, 1600), "南市向西 · 百味摊"],
	"post": [Vector2(1976, 494), "总邮驿 · 往西南"],
	"quarry": [Vector2(1880, 1742), "铸造大殿 · 东北山道"],
	"wetland": [Vector2(950, 1860), "北上开闸 · 南行遇渊君"],
	"causeway": [Vector2(990, 1420), "西南取木 · 东行架桥"],
	"kilnwood": [Vector2(1702, 2336), "向东北取井水"],
	"archive": [Vector2(2770, 1184), "西北星穹档案馆"],
	"snowridge": [Vector2(2704, 2100), "北上信标 · 东行灰翼"],
}
var game
var state := INITIAL.duplicate()
var ambushers: Array[Dictionary] = []
var art := {}
var notice: Label
var notice_left := 0.0

static func reserved(id: String, point: Vector2) -> bool:
	if SIGNS.has(id) and point.distance_to(SIGNS[id][0]) < 115: return true
	match id:
		"grove": return point.distance_to(MARKET) < 140
		"causeway": return point.distance_to(TIMBER) < 140 or point.distance_to(CROSSING) < 140
		"wetland": return point.distance_to(SLUICE) < 140
		"archive": return point.distance_to(MIRRORS[0]) < 140 or point.distance_to(MIRRORS[1]) < 140
	return false

func _ready() -> void:
	game = get_parent()
	for key: String in ["sluice", "bridge-kit", "bench", "ore-cart", "sign", "mirror"]:
		art[key] = load("res://assets/fudi/routes/%s.png" % key)
	notice = UI.label("", 16, Color("#ffe6ac"))
	notice.position = Vector2(375, 140)
	notice.z_index = 5
	notice.add_theme_color_override("font_outline_color", Color("#112b33"))
	notice.add_theme_constant_override("outline_size", 6)
	game.world_view.add_child(notice)
	game.tools.atlas.set_meta("route_provider", summary)

func valid_state(value: Variant) -> bool:
	return value is Dictionary and value.size() == 2 and value.get("wetland") is int and value.wetland in [0, 2, 3] and value.get("causeway") is int and value.causeway in [0, 1, 2, 3]

func restore() -> void:
	for id: String in state:
		Maps.Art.opened[id] = state[id] >= 2
		game.npcs.grids.erase(id)

func summary(id: String) -> String:
	match id:
		"wetland":
			if state.wetland == 0: return "到雨灯渡口南侧开闸，露出采药浅滩"
			return "浅滩已通 · 小心两侧的伏兵" if state.wetland == 2 else "浅滩已肃清 · 可抄近路去长亭"
		"causeway":
			return ["去西南崖台搬取桥材", "到中央断口西侧架桥", "新桥已通 · 桥上有伏兵", "伏兵已清 · 新桥可安全通行"][state.causeway]
		"grove", "post", "quarry", "archive":
			if id == "archive" and game.interiors.state.archive == 3: return "镜阵已解 · 南廊日月镜可互相传送"
			if id == "grove" and game.interiors.state.grove == 6: return "叶汀往来药圃和南市 · 百味摊饮品半价"
			return "在建筑门口按 E · " + game.interiors.summary(id)
	return game.field_events.summary(id)

func markers(id: String) -> Array[Vector2]:
	var points: Array[Vector2] = []
	match id:
		"wetland":
			if state.wetland == 0: points.append(SLUICE)
		"causeway":
			if state.causeway < 2: points.append(TIMBER if state.causeway == 0 else CROSSING)
		"grove":
			points.append(MARKET)
		"archive":
			if game.interiors.state.archive == 3: points.assign(MIRRORS)
		_:
			return game.field_events.markers(id)
	if state.get(id) == 2: points.append(AMBUSH[id])
	return points

func target() -> Dictionary:
	var point: Vector2
	var action: String
	match game.region:
		"wetland":
			if state.wetland != 0: return {}
			point = SLUICE
			action = "转动绞盘 · 退水开路"
		"causeway":
			if state.causeway >= 2: return {}
			point = TIMBER if state.causeway == 0 else CROSSING
			action = "搬取桥材" if state.causeway == 0 else "架起木桥"
		"grove":
			point = MARKET
			action = "百味摊 · 甘露莓 ×%d 换回血甜饮" % _drink_cost()
		"archive":
			point = MIRRORS[0 if game.player_foot.x < 2500 else 1]
			action = "穿镜至对岸" if game.interiors.state.archive == 3 else "查看镜面铭文"
		_:
			return {}
	var distance: float = game.player_foot.distance_to(point)
	if distance > 95: return {}
	return {"kind":"route", "point":point, "distance":distance, "name":action}

func _drink_cost() -> int:
	return 1 if game.interiors.state.grove == 6 else 2

func interact() -> void:
	match game.region:
		"grove":
			var cost := _drink_cost()
			if game.inventory.berry < cost:
				_show("还差 %d 份甘露莓 · 在灶街采集" % (cost - game.inventory.berry))
				return
			game.inventory.berry -= cost
			game.inventory.berry_tonic += 1
			_show("百味摊 · 甘露莓 −%d   甘露薄荷饮 +1" % cost)
		"archive":
			if game.interiors.state.archive < 3:
				_show("镜面铭文 · 去西北档案馆合三印，日月两镜相通")
				return
			game.player_foot = MIRRORS[1 if game.player_foot.x < 2500 else 0] + Vector2(0, 76)
			game.model.position = game.player_foot
			game._update_camera()
			_show("镜面泛起涟漪 · 已穿过南廊")
		"wetland":
			state.wetland = 2
			for foot: Vector2 in SLUICE_HERBS:
				game.states.wetland.pickups.append({"item":"herb", "position":foot})
			_show("水位下降 · 往南下浅滩采灵草，沿东岸可去长亭")
		"causeway":
			state.causeway += 1
			_show("桥材到手 · 去中央断口西侧架桥" if state.causeway == 1 else "新桥已架好 · 小心伏兵")
	if state.get(game.region) == 2:
		restore()
		game.Landscape.set_ground(game.ground, game.region)
	game.sound_requested.emit("mechanism" if game.region in ["wetland", "archive"] else "discovery")
	game.persistence.request_save()
	game._refresh_ui()
	game.world_canvas.queue_redraw()
	game.minimap.queue_redraw()

func _show(message: String) -> void:
	notice.text = message
	notice_left = 4.0

func enter_region() -> void:
	ambushers.clear()
	_show(summary(game.region) if game.region in state else "")

func tick(delta: float) -> void:
	if notice_left > 0:
		notice_left -= delta
		if notice_left <= 0: notice.text = ""
	var id: String = game.region
	if state.get(id) != 2 or not ambushers.is_empty(): return
	var center: Vector2 = AMBUSH[id]
	if game.player_foot.distance_to(center) > 185: return
	ambushers.append(Guards.create(center - Vector2(265, 0), "charger"))
	ambushers.append(Guards.create(center + Vector2(265, 0), "ranged"))
	_show("两侧有伏兵 · 先躲开冲锋，再截住投石手")
	game.sound_requested.emit("warning")

func collect_defeated() -> void:
	if ambushers.is_empty(): return
	for i in range(ambushers.size() - 1, -1, -1):
		if ambushers[i].hp == 0: ambushers.remove_at(i)
	if ambushers.is_empty():
		state[game.region] = 3
		game.inventory.crystal += 2
		game.rewards.announce("伏兵已清", "灵晶 ×2")
		_show("伏兵已清 · 灵晶 +2")
		game.sound_requested.emit("pickup")
		game.persistence.request_save()

func _fixture(key: String, foot: Vector2, title: String) -> void:
	if not game.visible_world().grow(170).has_point(foot): return
	game.world_canvas.draw_texture_rect(art[key], Rect2(foot - Vector2(80,160), Vector2(160,160)), false)
	game.draw_interaction(foot, title, game.focus.get("kind") == "route" and game.focus.point == foot)

func draw_world() -> void:
	var id: String = game.region
	if SIGNS.has(id):
		_fixture("sign", SIGNS[id][0], SIGNS[id][1])
	match id:
		"grove":
			_fixture("bench", MARKET, "百味摊 · 冷饮")
		"quarry":
			_fixture("ore-cart", Vector2(2760, 2200), "下层矿道")
		"archive":
			_fixture("mirror", MIRRORS[0], "月镜")
			_fixture("mirror", MIRRORS[1], "日镜")
		"wetland":
			_fixture("sluice", SLUICE, "退水闸 · 已开" if state.wetland else "退水闸")
		"causeway":
			if state.causeway == 0: _fixture("bridge-kit", TIMBER, "修桥木料")
			if state.causeway < 2: _fixture("sign", CROSSING, "断口 · 需桥材" if not state.causeway else "断口 · 可架桥")
