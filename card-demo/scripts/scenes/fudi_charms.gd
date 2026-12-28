extends RefCounted

const MAX_SLOTS := 3
# Region, name, local objective and equipment effect.
const DETAILS := {
	"grove": ["热汤印", "食堂完成两桌上菜", "回血药回蓝20，溢疗转护盾，至多30点，12秒衰减"],
	"post": ["急递印", "找回邮驿密室家书", "轻身24秒，闪避冷却−0.18秒，穿敌留印，击爆再减冷却"],
	"quarry": ["重锻印", "铸造大殿锻压取铁", "震荡、引雷诀削韧+30%，破韧重置两招，直伤+15%，下次震荡双环"],
	"ruins": ["泉韵印", "寻回灵泉遗物", "回蓝+2.5/秒，灵弹、穿云箭增伤12%，满蓝施法返蓝40%并扩围"],
	"refuge": ["聚光印", "守住补给旗或点亮归航灯", "看破窗口2秒，额外回蓝10，反击发射贯穿光刃"],
	"wetland": ["引潮印", "开闸后清除浅滩伏兵", "感电+1跳，湿地或雨天提速10%，施法生水波、扩雷阵"],
	"causeway": ["跨渊印", "架桥后清除直桥伏兵", "闪避距离+24%，无敌+0.03秒，尾流留风刃1.5秒"],
	"kilnwood": ["阻燃印", "扑灭全部山火", "免疫灼烧，火伤+20%，近处敌人每次灼烧回蓝2"],
	"archive": ["镜影印", "档案馆合一三印", "闪避留影诱敌2秒，延迟0.25秒复刻下次斩击、回旋斩或穿云箭，威力60%"],
	"snowridge": ["寒炉印", "点燃三座暖炉", "暖意65秒，碎冰追伤+15%，冰刺每命中一敌减震荡冷却0.6秒"],
}

var equipped: Array[String] = []
var mirror_left := 0.0
var mirror_foot := Vector2.ZERO
var mirror_ready := false
var mirror_counter := false
var replica := {}
var marks: Array[Dictionary] = []
var refund_pending := 0.0
var wakes: Array[Dictionary] = []
var shield := 0.0
var shield_decay := 0.0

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

func clear_transients(id := "") -> void:
	if id in ["", "grove"]:
		shield = 0.0
	if id in ["", "post"]:
		marks.clear()
		refund_pending = 0.0
	if id in ["", "causeway"]: wakes.clear()
	if id in ["", "archive"]:
		mirror_left = 0.0
		mirror_ready = false
		mirror_counter = false
		replica.clear()

func overheal(amount: int) -> void:
	if amount <= 0: return
	shield = minf(30.0, shield + amount)
	shield_decay = shield / 12.0

func absorb(damage: int) -> int:
	var absorbed := mini(ceili(shield), damage)
	shield = maxf(0.0, shield - absorbed)
	return damage - absorbed

func start_dodge(game) -> void:
	if has("archive"):
		mirror_left = 2.0
		mirror_foot = game.player_foot
		mirror_ready = true
		mirror_counter = false
	if has("causeway"):
		wakes.append({"start": game.player_foot, "end": game.player_foot, "left": 1.5, "hit": []})

func _mark_index(enemy: Dictionary) -> int:
	return marks.find_custom(func(mark: Dictionary) -> bool: return is_same(mark.enemy, enemy))

func _crossed(game, enemy: Dictionary, start: Vector2, end: Vector2) -> bool:
	var point := Geometry2D.get_closest_point_to_segment(enemy.position, start, end)
	return point.distance_to(enemy.position) <= 30 and game.get_node("Bosses").visible_path(point, enemy.position)

func dash(game, previous: Vector2) -> void:
	if previous == game.player_foot: return
	if not wakes.is_empty(): wakes[-1].end = game.player_foot
	if not has("post"): return
	for enemy: Dictionary in game.combat_targets():
		if not _crossed(game, enemy, previous, game.player_foot): continue
		var index := _mark_index(enemy)
		if index == -1:
			marks.append({"enemy": enemy, "left": 3.0})
			game.equipment.effects.pulse(enemy.position, "急递印", Color("#ffe29b"))
		else:
			marks[index].left = 3.0

func _refund(game) -> void:
	# The cooldown and dash motion share dodge_age. Never cut a live dash short.
	if game.dodge_age < game.Hero.DODGE_DURATION: return
	game.dodge_age = minf(game.DODGE_COOLDOWN, game.dodge_age + refund_pending)
	refund_pending = 0.0

func on_hit(game, enemy: Dictionary, counter: bool) -> void:
	if counter:
		mirror_counter = mirror_ready
		if has("refuge"):
			_arrow(game, game.player_foot, enemy.hit_direction, 24, "聚光刃")
	if marks.is_empty(): return
	var index := _mark_index(enemy)
	if index == -1: return
	marks.remove_at(index)
	refund_pending += 0.36
	_refund(game)
	game.equipment.effects.secondary_damage(enemy, 12, "急递引爆", Color("#ffe29b"))

func _arrow(game, origin: Vector2, direction: Vector2, amount: int, label: String, scale := 1.0) -> void:
	game.projectiles.append({"position": origin - Vector2(0, 30), "velocity": direction * 920.0,
		"damage": amount, "life": game.PROJECTILE_LIFETIME, "fx": "attack-arrow", "pierced": [], "secondary": label, "scale": scale})

func echo(game, effect: Dictionary, power: int) -> void:
	if not mirror_ready or mirror_left <= 0: return
	mirror_ready = false
	replica = effect.duplicate()
	replica.position = mirror_foot
	replica.life = game.PixelVFX.LIFETIME + 0.25
	power += game.equipment.bonuses().attack + game.equipment.effects.set_damage(effect.kind)
	if effect.kind == "i" and has("ruins"): power = ceili(power * 1.12)
	replica["power"] = ceili(power * 0.6 * (game.COUNTER_SCALE if mirror_counter else 1.0))

func _release_echo(game) -> void:
	game.sound_requested.emit("proc_burst")
	if replica.kind == "i":
		_arrow(game, replica.position, replica.facing, replica.power, "镜影穿云", replica.scale)
		return
	for enemy: Dictionary in game.combat_targets():
		var offset: Vector2 = enemy.position - replica.position
		if offset.length() > replica.radius: continue
		if replica.kind == "j" and offset.length() >= 25 and offset.normalized().dot(replica.facing) < 0.15: continue
		if not game.get_node("Bosses").visible_path(replica.position, enemy.position): continue
		game.equipment.effects.secondary_damage(enemy, replica.power, "镜影跟斩", Color("#a7f9ff"), "", "proc-echo")

func tick(game, delta: float) -> void:
	shield = maxf(0, shield - shield_decay * delta)
	if refund_pending > 0: _refund(game)
	for i in range(marks.size() - 1, -1, -1):
		marks[i].left -= delta
		if marks[i].left <= 0 or marks[i].enemy.hp <= 0: marks.remove_at(i)
	for i in range(wakes.size() - 1, -1, -1):
		var wake := wakes[i]
		wake.left -= delta
		if wake.left <= 0:
			wakes.remove_at(i)
			continue
		if wake.start == wake.end: continue
		for enemy: Dictionary in game.combat_targets():
			if enemy in wake.hit or not _crossed(game, enemy, wake.start, wake.end): continue
			wake.hit.append(enemy)
			game.equipment.effects.secondary_damage(enemy, 12, "跨渊风刃", Color("#83fff2"))
	mirror_left = maxf(0, mirror_left - delta)
	if not replica.is_empty():
		var waiting: bool = replica.life > game.PixelVFX.LIFETIME
		replica.life -= delta
		if waiting and replica.life <= game.PixelVFX.LIFETIME: _release_echo(game)
		if replica.life <= 0: replica.clear()

func guard_target(game, enemy: Dictionary) -> Vector2:
	if mirror_left > 0 and not enemy.has("affix") and enemy.position.distance_to(mirror_foot) <= game.Guards.SIGHT_RANGE and game.get_node("Bosses").visible_path(enemy.position, mirror_foot):
		return mirror_foot
	return game.player_foot

func draw_mirror(game) -> void:
	for wake: Dictionary in wakes:
		if wake.start == wake.end: continue
		var alpha := minf(1, wake.left * 3)
		var drift := Vector2(0, 16)
		var point: Vector2 = wake.start.lerp(wake.end, fmod(1.5 - wake.left, 0.5) * 2.0)
		game.PixelVFX.cue_segment(game.world_canvas, wake.start - drift, wake.end - drift, 5, Color(0.4, 1.0, 0.9, alpha * 0.5))
		game.PixelVFX.draw(game.world_canvas, "attack-stream", point - drift, 1.5 - wake.left, Vector2(2, 1), wake.start.angle_to_point(wake.end), Color(0.5, 1, 1, alpha), true)
	for mark: Dictionary in marks:
		if game.fog.in_sight(mark.enemy.position):
			game.PixelVFX.draw(game.world_canvas, "loot-glint", mark.enemy.position - Vector2(0, 90), 3.0 - mark.left, Vector2.ONE, 0, Color("#ffcf82"), true)
	if not replica.is_empty() and replica.life <= game.PixelVFX.LIFETIME:
		game.PlayerVFX.draw_ground(game.world_canvas, replica, replica.position)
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
