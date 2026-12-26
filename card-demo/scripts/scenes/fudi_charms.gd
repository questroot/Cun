extends RefCounted

const MAX_SLOTS := 3
# Region, name, local objective and equipment effect.
const DETAILS := {
	"grove": ["热汤印", "食堂完成两桌上菜", "回血补给额外恢复 20 法力"],
	"post": ["急递印", "找回邮驿密室家书", "闪避冷却缩短 0.18 秒，过门轻身持续 24 秒"],
	"quarry": ["重锻印", "铸造大殿锻压取铁", "L / O 削韧 +30%，破防期间直伤再增 15%"],
	"ruins": ["泉韵印", "寻回灵泉遗物", "每秒回蓝 +2.5，K / I 直伤 +12%"],
	"refuge": ["聚光印", "守住补给旗或点亮归航灯", "看破窗口延长至 2 秒，额外恢复 10 法力"],
	"wetland": ["引潮印", "开闸后清除浅滩伏兵", "感电多弹射 1 个目标，湿地或雨中移速 +10%"],
	"causeway": ["跨渊印", "架桥后清除直桥伏兵", "闪避距离 +24%，无敌延长 0.03 秒"],
	"kilnwood": ["阻燃印", "扑灭全部山火", "免疫灼烧扣血，烽炉、余烬和风火卷伤害 +20%"],
	"archive": ["镜影印", "档案馆合一三印", "闪避时留下镜影，吸引普通守卫与伏兵 2 秒"],
	"snowridge": ["寒炉印", "点燃三座暖炉", "碎冰追伤再增 15%，暖意延长至 65 秒"],
}

var equipped: Array[String] = []
var mirror_left := 0.0
var mirror_foot := Vector2.ZERO

static func unlocked(id: String, rooms: Dictionary, events: Dictionary, routes: Dictionary) -> bool:
	match id:
		"grove": return rooms.grove >= 6
		"post": return rooms.post >= 4
		"quarry": return rooms.quarry >= 5
		"ruins": return events.runes >= 4
		"refuge": return events.rescue >= 2 or events.get("beacon", 8) == 16
		"wetland": return routes.wetland >= 3
		"causeway": return routes.causeway >= 3
		"kilnwood": return events.fires == 0
		"archive": return rooms.archive >= 3
		"snowridge": return events.braziers == 7
	return false

static func valid(items: Variant, data: Dictionary) -> bool:
	if not items is Array or items.size() > MAX_SLOTS: return false
	for id: Variant in items:
		if not id is String or items.count(id) != 1 or not unlocked(id, data.interiors, data.field_events, data.routes): return false
	return true

func has(id: String) -> bool:
	return id in equipped

func available(id: String, game) -> bool:
	return unlocked(id, game.interiors.state, game.field_events.state, game.routes.state)

func guard_target(game, enemy: Dictionary) -> Vector2:
	if mirror_left > 0 and not enemy.has("affix") and enemy.position.distance_to(mirror_foot) <= game.Guards.SIGHT_RANGE and game.get_node("Bosses").visible_path(enemy.position, mirror_foot):
		return mirror_foot
	return game.player_foot

func draw_mirror(game) -> void:
	if mirror_left <= 0 or not game.fog.in_sight(mirror_foot): return
	var color := Color(0.5, 0.95, 1.0, 0.6 * minf(1.0, mirror_left * 3))
	var sprite: Sprite2D = game.model
	var rect := sprite.get_rect()
	var cell := rect.size
	rect.position = mirror_foot + rect.position * sprite.scale
	rect.size *= sprite.scale
	if sprite.flip_h: rect.size.x = -rect.size.x
	game.world_canvas.draw_texture_rect_region(sprite.texture, rect, Rect2(Vector2(sprite.frame_coords) * cell, cell), color)
	game.world_canvas.draw_arc(mirror_foot, 30, 0, TAU, 24, color, 3)
