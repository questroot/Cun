extends RefCounted

const Gear = preload("res://scripts/scenes/equipment_catalog.gd")
const SLOTS := ["weapon", "top", "legs", "boots"]
const TYPES := {
	"ruby": {"name": "赤焰石", "hint": "攻击 +3", "chance": 26},
	"jade": {"name": "青岚玉", "hint": "防御 +2", "chance": 26},
	"wind": {"name": "流风石", "hint": "移速 +10", "chance": 26},
	"tide": {"name": "回潮珠", "hint": "斩击第三刀命中回蓝 +4，不叠加", "chance": 11},
	"ember": {"name": "烬心石", "hint": "完美闪避回复 4 生命，不叠加", "chance": 11},
}

var rough := 0
var bag := {}
var sockets := {}

func cut() -> String:
	if rough == 0: return ""
	var roll := randi_range(1, 100)
	for id: String in TYPES:
		roll -= TYPES[id].chance
		if roll > 0: continue
		rough -= 1
		bag[id] = bag.get(id, 0) + 1
		return id
	assert(false, "宝石切割概率之和不足 100%")
	return ""

func socket(slot: String, id: String, equipped: Dictionary) -> bool:
	if slot not in SLOTS or not equipped.has(slot) or not bag.has(id) or sockets.get(slot) == id: return false
	unsocket(slot)
	bag[id] -= 1
	if bag[id] == 0: bag.erase(id)
	sockets[slot] = id
	return true

func unsocket(slot: String) -> bool:
	if not sockets.has(slot): return false
	var id: String = sockets[slot]
	bag[id] = bag.get(id, 0) + 1
	sockets.erase(slot)
	return true

func active(id: String, equipped: Dictionary) -> bool:
	for slot: String in sockets:
		if equipped.has(slot) and sockets[slot] == id: return true
	return false

func bonuses(equipped: Dictionary) -> Dictionary:
	var stats := Gear.loadout_stats(equipped)
	for slot: String in sockets:
		if not equipped.has(slot): continue
		match sockets[slot]:
			"ruby": stats.attack += 3
			"jade": stats.defense += 2
			"wind": stats.speed += 10
	return stats

func capture() -> Dictionary:
	return {"rough": rough, "bag": bag.duplicate(), "sockets": sockets.duplicate()}

func restore(data: Dictionary) -> void:
	rough = data.get("rough", 0)
	bag = data.get("bag", {}).duplicate()
	sockets = data.get("sockets", {}).duplicate()
