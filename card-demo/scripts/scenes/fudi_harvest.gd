extends RefCounted
## World-space gathering patches on the ten paintings. Excludes combat and event drops.
const SITES := {
	# 灶街院外樟林、药田和东池柳岸。
	"grove": {
		"wood": [Vector2(450, 650), Vector2(560, 700), Vector2(340, 740), Vector2(450, 770), Vector2(2740, 1700), Vector2(2500, 1820), Vector2(2650, 1830), Vector2(2590, 1920)],
		"herb": [Vector2(1230, 1530), Vector2(1280, 1680), Vector2(1110, 1550), Vector2(1320, 1470), Vector2(1080, 1780)],
		"ore": [Vector2(2290, 1940), Vector2(2250, 2120)],
		"crystal": [Vector2(2410, 1910)],
		"resin": [Vector2(400, 1620), Vector2(550, 1650), Vector2(270, 1580), Vector2(2360, 310), Vector2(2260, 240)],
		"bloodgrass": [Vector2(1330, 1210), Vector2(1440, 1130), Vector2(1450, 1270), Vector2(790, 1630), Vector2(860, 1720), Vector2(940, 1800)],
		"dewleaf": [Vector2(2670, 540), Vector2(2540, 480), Vector2(2760, 480), Vector2(3200, 580), Vector2(3020, 540)],
		"bitterroot": [Vector2(2170, 1600), Vector2(2080, 1660), Vector2(2300, 1450)],
		"berry": [Vector2(930, 1930), Vector2(830, 1860), Vector2(740, 1800), Vector2(730, 1920)],
		"fiber": [Vector2(3240, 1470), Vector2(3130, 1550), Vector2(3010, 1500), Vector2(3100, 1410)],
	},
	# 邮驿货栈放零件和纸灰，药圃靠庭树及南墙。
	"post": {
		"wood": [Vector2(830, 1970), Vector2(840, 1830), Vector2(730, 1760), Vector2(670, 1850)],
		"herb": [Vector2(1170, 720), Vector2(1170, 840), Vector2(1170, 960)],
		"paper_ash": [Vector2(3370, 660), Vector2(3450, 550), Vector2(3360, 780)],
		"iron": [Vector2(460, 770), Vector2(400, 860), Vector2(310, 780), Vector2(3240, 1770), Vector2(3350, 1750)],
		"fiber": [Vector2(1000, 2020), Vector2(1110, 2000), Vector2(1100, 2150), Vector2(2840, 2060), Vector2(2910, 1920), Vector2(3020, 1960)],
		"wakeleaf": [Vector2(1510, 760), Vector2(1630, 760), Vector2(1510, 880), Vector2(1630, 880)],
		"restflower": [Vector2(1230, 2160), Vector2(1350, 2160), Vector2(1470, 2160)],
		"berry": [Vector2(2420, 2050), Vector2(2540, 2050), Vector2(2660, 2050)],
	},
	# 西侧矿棚供应基础物资，赤岩矿脉、晶簇与铸造遗料集中在东坡。
	"quarry": {
		"wood": [Vector2(1080, 2070), Vector2(1020, 1960)],
		"herb": [Vector2(1000, 1820)],
		"ore": [Vector2(3390, 800), Vector2(3410, 1020), Vector2(3520, 760), Vector2(3600, 970), Vector2(2710, 2080), Vector2(2810, 2180), Vector2(2660, 1970), Vector2(2690, 2190)],
		"crystal": [Vector2(2600, 1790), Vector2(2440, 1960), Vector2(2320, 1880)],
		"iron": [Vector2(950, 650), Vector2(730, 650), Vector2(1010, 540), Vector2(890, 380), Vector2(3510, 1070), Vector2(3700, 1020), Vector2(3420, 1140), Vector2(3500, 920)],
		"copper": [Vector2(2460, 470), Vector2(2550, 620), Vector2(2660, 490), Vector2(2580, 390)],
		"sand": [Vector2(1550, 2160), Vector2(1450, 1980), Vector2(1610, 2050), Vector2(3610, 1610), Vector2(3400, 1270), Vector2(3290, 1280)],
		"moss": [Vector2(2070, 1160), Vector2(2200, 1130), Vector2(1980, 1100), Vector2(1980, 1230)],
		"warmflower": [Vector2(770, 840), Vector2(900, 860), Vector2(610, 710)],
	},
	# 石柱脚下留铜丝，泉边长水草，碎石滩上采晶砂。
	"ruins": {
		"wood": [Vector2(850, 1880)],
		"herb": [Vector2(1190, 2210), Vector2(940, 2260), Vector2(1070, 2100), Vector2(2980, 2260), Vector2(2900, 2120), Vector2(2790, 2280)],
		"ore": [Vector2(3660, 1560), Vector2(3920, 1660), Vector2(3750, 1700)],
		"crystal": [Vector2(3560, 1720), Vector2(3540, 1830), Vector2(3430, 1730), Vector2(1060, 2410), Vector2(1090, 2300), Vector2(1000, 2510)],
		"memory_sand": [Vector2(3260, 2040), Vector2(3390, 2020), Vector2(3210, 2220), Vector2(3150, 2120), Vector2(3340, 1910)],
		"copper": [Vector2(1370, 500), Vector2(1330, 390), Vector2(1440, 330), Vector2(700, 1800), Vector2(650, 1950), Vector2(540, 1910)],
		"mint": [Vector2(3200, 2330), Vector2(3090, 2230), Vector2(3110, 2390), Vector2(3040, 2130)],
		"rush": [Vector2(450, 1850), Vector2(590, 1810), Vector2(3550, 1960), Vector2(3450, 1890)],
		"dewleaf": [Vector2(3560, 430), Vector2(3030, 290), Vector2(3650, 490)],
	},
	# 西营溪边采药，东坡岩层与绳架搜寻铁件和灵石。
	"refuge": {
		"wood": [Vector2(3950, 1850), Vector2(3900, 1960), Vector2(650, 2020), Vector2(730, 2280)],
		"herb": [Vector2(530, 1920), Vector2(790, 1960), Vector2(550, 2070), Vector2(770, 2090)],
		"iron": [Vector2(3900, 730), Vector2(3740, 820), Vector2(3660, 550), Vector2(3870, 840), Vector2(3760, 480)],
		"spirit_stone": [Vector2(3210, 560), Vector2(3100, 420)],
		"memory_sand": [Vector2(3120, 1400), Vector2(3120, 1250), Vector2(3010, 1380)],
		"warmflower": [Vector2(1600, 540), Vector2(1590, 720), Vector2(1740, 570), Vector2(1460, 620)],
		"bloodgrass": [Vector2(1460, 1990), Vector2(1350, 1930), Vector2(1390, 1820), Vector2(1500, 1840)],
		"rush": [Vector2(930, 2310), Vector2(890, 2430), Vector2(820, 2220), Vector2(660, 2190)],
	},
	# 沿两岸芦苇荡与浅水滩布置水生草木，空出开闸浅滩。
	"wetland": {
		"wood": [Vector2(770, 610), Vector2(3780, 660), Vector2(890, 770), Vector2(3720, 770)],
		"fiber": [Vector2(480, 770), Vector2(610, 680), Vector2(490, 660), Vector2(3640, 2150), Vector2(3940, 2120), Vector2(3780, 2160)],
		"dewleaf": [Vector2(1850, 1230), Vector2(1820, 1380), Vector2(1940, 1300), Vector2(1670, 1320), Vector2(2740, 580), Vector2(2740, 470), Vector2(2850, 300), Vector2(2730, 230)],
		"mint": [Vector2(1810, 1790), Vector2(1680, 1720), Vector2(1670, 1920), Vector2(2760, 1310), Vector2(2660, 1250), Vector2(2870, 1310)],
		"rush": [Vector2(1560, 2270), Vector2(1420, 2380), Vector2(1660, 2320), Vector2(1460, 2210), Vector2(3020, 2740), Vector2(3190, 2700), Vector2(2930, 2590)],
		"berry": [Vector2(1130, 310), Vector2(1280, 330), Vector2(1180, 420), Vector2(1320, 560)],
		"herb": [Vector2(3760, 1340), Vector2(3650, 1270), Vector2(3490, 1220)],
	},
	# 断垣下找木料与铁件，沿河滩和桥墩外沿采砂。
	"causeway": {
		"wood": [Vector2(760, 2020), Vector2(690, 1800), Vector2(780, 1720), Vector2(4170, 630), Vector2(4290, 630)],
		"iron": [Vector2(420, 620), Vector2(530, 630), Vector2(440, 870), Vector2(4080, 1600), Vector2(4160, 1690), Vector2(4050, 1720)],
		"fiber": [Vector2(2020, 2400), Vector2(1820, 2400), Vector2(1930, 2520), Vector2(3130, 530), Vector2(3220, 320)],
		"paper_ash": [Vector2(550, 1770), Vector2(590, 1890), Vector2(3930, 1690), Vector2(3780, 1530)],
		"sand": [Vector2(2180, 950), Vector2(2070, 960), Vector2(2120, 800), Vector2(2860, 2110), Vector2(2810, 2210), Vector2(2950, 2230)],
		"wakeleaf": [Vector2(1650, 690), Vector2(1750, 600), Vector2(1560, 430), Vector2(4190, 930), Vector2(4170, 790), Vector2(4310, 980)],
		"restflower": [Vector2(1740, 2290), Vector2(1780, 2150), Vector2(1870, 2230)],
	},
	# 松林与炭窑边集木料松脂，碎岩区采矿和石缝苔。
	"kilnwood": {
		"wood": [Vector2(1200, 400), Vector2(1390, 410), Vector2(1400, 520), Vector2(1280, 530), Vector2(4110, 640), Vector2(4140, 810), Vector2(4030, 820), Vector2(1100, 2400), Vector2(1180, 2580), Vector2(1060, 2680)],
		"resin": [Vector2(670, 2190), Vector2(690, 2070), Vector2(860, 2250), Vector2(4000, 2180), Vector2(4040, 2290), Vector2(4000, 2050), Vector2(1570, 670), Vector2(1710, 740)],
		"ore": [Vector2(340, 990), Vector2(570, 940), Vector2(500, 1050), Vector2(330, 840)],
		"sand": [Vector2(1380, 2600), Vector2(1220, 2860), Vector2(1430, 2760), Vector2(4120, 970), Vector2(4170, 1100)],
		"warmflower": [Vector2(660, 670), Vector2(820, 720), Vector2(720, 840), Vector2(3570, 830), Vector2(3530, 1080), Vector2(3410, 990)],
		"moss": [Vector2(3080, 2950), Vector2(3090, 2770), Vector2(2940, 2710), Vector2(2940, 2950)],
		"herb": [Vector2(1420, 1930), Vector2(1490, 1780), Vector2(1300, 1950), Vector2(1540, 1940)],
	},
	# 星台石基藏晶砂，花墙下种药，喷泉旁采青露叶。
	"archive": {
		"crystal": [Vector2(1360, 2670), Vector2(1340, 2830), Vector2(1190, 2840), Vector2(1470, 2760), Vector2(3060, 2780), Vector2(3160, 2890), Vector2(3360, 2840), Vector2(3260, 2700)],
		"memory_sand": [Vector2(1740, 600), Vector2(1670, 500), Vector2(1650, 770), Vector2(1540, 700), Vector2(3190, 400), Vector2(3200, 260), Vector2(3420, 380), Vector2(3360, 260)],
		"copper": [Vector2(1110, 2520), Vector2(1160, 2420), Vector2(980, 2420), Vector2(4620, 1850), Vector2(4490, 1800), Vector2(4510, 1910)],
		"paper_ash": [Vector2(620, 2040), Vector2(830, 2190), Vector2(730, 2130), Vector2(890, 2070)],
		"restflower": [Vector2(3930, 2380), Vector2(4050, 2380), Vector2(4170, 2380), Vector2(360, 1970), Vector2(420, 2090), Vector2(530, 2110)],
		"moss": [Vector2(4490, 950), Vector2(4610, 950), Vector2(4490, 1070), Vector2(4610, 1070)],
		"dewleaf": [Vector2(3590, 420), Vector2(3710, 360), Vector2(3830, 310)],
	},
	# 峭壁旁挖矿，岗哨外找旧铁，冰湖边采集薄荷和灯芯草。
	"snowridge": {
		"ore": [Vector2(1660, 1810), Vector2(1770, 1140), Vector2(1300, 1190), Vector2(3660, 920), Vector2(3740, 1060), Vector2(3720, 830)],
		"iron": [Vector2(740, 910), Vector2(670, 710), Vector2(870, 800), Vector2(4540, 2140), Vector2(4620, 2040), Vector2(4530, 2250)],
		"spirit_stone": [Vector2(2480, 1710), Vector2(2450, 1930), Vector2(2450, 1820)],
		"crystal": [Vector2(3690, 2760), Vector2(3830, 2880), Vector2(3840, 2740), Vector2(1360, 1100), Vector2(1440, 980)],
		"warmflower": [Vector2(370, 860), Vector2(540, 720), Vector2(460, 920), Vector2(3750, 2660), Vector2(3580, 2760), Vector2(3620, 2380), Vector2(4620, 1020), Vector2(4420, 1080)],
		"mint": [Vector2(3260, 1700), Vector2(3470, 1430), Vector2(3360, 1800), Vector2(1320, 830), Vector2(1380, 620)],
		"rush": [Vector2(3260, 1850), Vector2(3360, 1910), Vector2(3140, 1770), Vector2(3240, 1960)],
	},
}

# Two plots per herb, in WeatherEcology.CLIMATES order.
const PLOTS := {
	"grove": [Vector2(1410, 1380), Vector2(1470, 1490), Vector2(2360, 660), Vector2(2470, 760), Vector2(1140, 1910), Vector2(1110, 2020)],
	"post": [Vector2(1510, 1000), Vector2(1630, 1000), Vector2(2480, 2170), Vector2(2600, 2170), Vector2(1290, 2280), Vector2(1410, 2280)],
	"quarry": [Vector2(790, 1740), Vector2(910, 1740), Vector2(2380, 2210), Vector2(2530, 2160), Vector2(1480, 510), Vector2(1320, 480)],
	"ruins": [Vector2(1460, 2270), Vector2(1430, 2440), Vector2(3550, 1580), Vector2(3580, 1470), Vector2(3120, 2000), Vector2(3000, 2000)],
	"refuge": [Vector2(1020, 1980), Vector2(910, 1950), Vector2(3720, 980), Vector2(3840, 1040), Vector2(1100, 2440), Vector2(1040, 2540)],
	"wetland": [Vector2(1750, 1550), Vector2(1610, 1460), Vector2(2810, 1420), Vector2(2650, 1370), Vector2(3510, 2350), Vector2(3620, 2290)],
	"causeway": [Vector2(3940, 1540), Vector2(4030, 1450), Vector2(2760, 2410), Vector2(2880, 2380), Vector2(1060, 1860), Vector2(930, 1970)],
	"kilnwood": [Vector2(2040, 2330), Vector2(1950, 2410), Vector2(3820, 1220), Vector2(3700, 1260), Vector2(460, 2060), Vector2(550, 1990)],
	"archive": [Vector2(3990, 2260), Vector2(4110, 2260), Vector2(390, 1190), Vector2(330, 1070), Vector2(3470, 480), Vector2(3350, 540)],
	"snowridge": [Vector2(1110, 1200), Vector2(1180, 1100), Vector2(4110, 1180), Vector2(4060, 1070), Vector2(3510, 2380), Vector2(3350, 2370)],
}

const SHEET := preload("res://assets/fudi/minerals.png")
const MINERALS := {"ore": 0, "crystal": 1, "memory_sand": 2, "spirit_stone": 3}
const TREES := {"grove": "camphor", "refuge": "pine", "wetland": "camphor", "kilnwood": "pine"}
const Art := preload("res://scripts/scenes/fudi_material_art.gd")
const TREE_RECT := Rect2(-76, -147, 152, 152)
const HARDNESS := 42
const REACH := 96.0
const PIXEL := Vector2(2.5, 2.5)
const VFX := preload("res://scripts/scenes/pixel_vfx.gd")
var impacts: Array[Dictionary] = []

static func breakable(id: String, item: String) -> bool:
	return item in MINERALS or (item == "wood" and id in TREES)

func hit(game, pickup: Dictionary, damage: int, direction: Vector2) -> void:
	if pickup.hp == 0: return
	var foot: Vector2 = pickup.position
	if direction == Vector2.ZERO: direction = game.player_foot.direction_to(foot)
	if direction == Vector2.ZERO: direction = game.facing
	# The same saved pickup becomes loose loot at zero HP.
	pickup.hp = maxi(0, pickup.hp - damage)
	var broken: bool = pickup.hp == 0
	var impact := {"foot": foot, "direction": direction, "broken": broken, "age": 0.0}
	if pickup.item == "wood":
		impact.chips = Vector2(88, 0)
		impact.tree = Art.scenery_frame(TREES[game.region], Art.season(game.get_node("Weather").elapsed))[1]
	else:
		impact.chips = Vector2(80, MINERALS[pickup.item] * 40)
		if broken and game.loot_rng.randf() < 0.30:
			game.equipment.gems.rough += 1
			game.rewards.announce("采矿发现 · 赤岩钟楼找琢玉", "原石 ×1")
	impacts.append(impact)
	game.enemy_feedback.strike(foot - Vector2(0, 32), direction, 4.8 if broken else 2.6)
	game.sound_requested.emit("pot_break" if broken else "hit")
	game.persistence.request_save()

func tick(delta: float) -> void:
	for i in range(impacts.size() - 1, -1, -1):
		impacts[i].age += delta
		if impacts[i].age >= 0.68: impacts.remove_at(i)

static func draw_mineral(canvas: CanvasItem, pickup: Dictionary, clock: float) -> void:
	var foot: Vector2 = pickup.position
	var row: int = MINERALS[pickup.item]
	var frame := 0 if pickup.hp == HARDNESS else 1
	canvas.draw_ellipse(foot, 43, 12, Color(0.04, 0.04, 0.10, 0.43))
	canvas.draw_texture_rect_region(SHEET, Rect2(foot - Vector2(50, 85), 40 * PIXEL), Rect2(frame * 40, row * 40, 40, 40))
	var phase := fposmod(clock + foot.x * 0.013 + foot.y * 0.032, 2.5)
	if phase < 0.32:
		var tip := foot - Vector2(10, [48, 60, 45, 52][row])
		var ray := PIXEL * roundf(sin(phase * PI / 0.32) * 3)
		canvas.draw_rect(Rect2(tip - Vector2(ray.x, 0), Vector2(ray.x * 2, 0) + PIXEL), Color("#fffbe2"))
		canvas.draw_rect(Rect2(tip - Vector2(0, ray.y), Vector2(0, ray.y * 2) + PIXEL), Color("#fffbe2"))

static func _tree_scale(foot: Vector2) -> Vector2:
	var variation := hash(foot)
	return Vector2(-1 if variation & 1 else 1, 1) * (0.88 + 0.04 * (variation % 7))

func draw_tree(canvas: CanvasItem, id: String, pickup: Dictionary, clock: float, wind: float, sun: float) -> void:
	var foot: Vector2 = pickup.position
	var species: String = TREES[id]
	var source: Rect2 = Art.scenery_frame(species, Art.season(clock))[1]
	var scale := _tree_scale(foot)
	if sun > 0.0:
		var shadow := Art.shadow_projection(foot, sun).scaled_local(scale * Vector2(1, 0.70))
		Art.draw_shadow(canvas, Art.SEASONS, TREE_RECT, source, shadow, 0.40 * sun)
	canvas.draw_ellipse(foot, 35 * scale.y, 8 * scale.y, Color(0.02, 0.04, 0.08, 0.42))
	var bend := Art.sway(foot, clock, wind) * 2.5
	for impact: Dictionary in impacts:
		if impact.foot == foot and impact.age < 0.28:
			bend += sin(impact.age * 35) * (1.0 - impact.age / 0.28) * 6.0
	canvas.draw_set_transform(foot, 0, scale)
	Art.draw_foliage(canvas, Art.SEASONS, TREE_RECT, source, bend * signf(scale.x), 4, 170)
	var mark := Vector2(3 if species == "pine" else -16, -50)
	canvas.draw_texture_rect_region(SHEET, Rect2(mark, Vector2(36, 22)), Rect2(88, 32 if pickup.hp == HARDNESS else 42, 16, 10))
	canvas.draw_set_transform(Vector2.ZERO)

func draw_impacts(canvas: CanvasItem) -> void:
	for impact: Dictionary in impacts:
		var age: float = impact.age
		var foot: Vector2 = impact.foot
		var direction: Vector2 = impact.direction
		if impact.broken and impact.has("tree") and age < 0.53:
			var source: Rect2 = impact.tree
			var tilt := pow(minf(age / 0.41, 1.0), 2) * PI * (0.5 if direction.x >= 0 else -0.5)
			canvas.draw_set_transform(foot, tilt, _tree_scale(foot))
			canvas.draw_texture_rect_region(Art.SEASONS, TREE_RECT, source, Color(1, 1, 1, 1.0 - smoothstep(0.31, 0.53, age)))
			canvas.draw_set_transform(Vector2.ZERO)
		if age < 0.2:
			VFX.draw(canvas, "impact-quake" if impact.broken else "impact-enemy", foot - Vector2(0, 32), age * VFX.LIFETIME / 0.2, Vector2.ONE, direction.angle())
		var count := 10 if impact.broken else 4
		var fade := 1.0 - smoothstep(0.42, 0.68, age)
		for i in count:
			var flight := 0.24 + (i * 7 % 10) * 0.023
			var t := minf(flight, age)
			var velocity := direction * 94 + Vector2.from_angle(TAU * i / count) * Vector2(146, 82)
			var ground := (foot + velocity * t).snapped(PIXEL)
			var height := snappedf((flight - t) * (30 / flight + 740 * t), PIXEL.y)
			canvas.draw_rect(Rect2(ground, Vector2(10, 2.5)), Color(0.05, 0.06, 0.1, 0.4 * fade))
			canvas.draw_set_transform(ground - Vector2(0, height), snappedf(t * (i + 15), PI / 2), PIXEL)
			canvas.draw_texture_rect_region(SHEET, Rect2(-4, -4, 8, 8), Rect2(impact.chips + Vector2(0, (i % 4) * 8), Vector2(8, 8)), Color(1, 1, 1, fade))
			canvas.draw_set_transform(Vector2.ZERO)
