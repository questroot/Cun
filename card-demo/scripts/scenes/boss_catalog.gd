extends RefCounted
## Runtime names and placements inferred from the supplied silhouettes; not NPC identities.
static var SKILLS = preload("res://scripts/scenes/boss_skills.gd").MOVES
const SIGHT_RANGE := 760.0
const LEASH_RANGE := 900.0
const EPITHETS := {
	"H01": "残阵旧刃", "H02": "荒林旧主", "H03": "深渊铁卫", "H04": "灰羽断罪",
	"H05": "雪岭典官", "H06": "古钟守陵", "H07": "渊海真君", "H08": "蚀月孤狼",
}
const PHASE_TITLES := {
	"H01": "血旗沸腾", "H02": "荆冠怒放", "H03": "逆潮加压",
	"H04": "金羽焚空", "H05": "霜典解封", "H06": "暮钟长鸣",
	"H07": "破壳 · 海天倒悬",
	"H08": "蚀月 · 永夜追猎",
}
const DEFINITIONS := {
	"H01": {"name": "残旗剑士", "region": "causeway", "point": Vector2(0.73, 0.368), "hp": 2900, "damage": 18, "speed": 72.0, "reach": 182.0, "radius": 143.0, "windup": 1.05, "cooldown": 3.4, "skill": "断旗斩", "drop": "iron", "count": 3, "color": "#e38e77"},
	"H02": {"name": "荆冠鹿骑", "region": "grove", "point": Vector2(0.78, 0.39), "hp": 1900, "damage": 16, "speed": 80.0, "reach": 208.0, "radius": 156.0, "windup": 1.2, "cooldown": 3.6, "skill": "荆棘践踏", "drop": "resin", "count": 3, "color": "#cbad6f"},
	"H03": {"name": "沉潜重装", "region": "refuge", "point": Vector2(0.72, 0.619), "hp": 2200, "damage": 20, "speed": 55.0, "reach": 351.0, "radius": 137.0, "windup": 1.4, "cooldown": 4.0, "skill": "高压爆破", "drop": "copper", "count": 3, "color": "#8ec7aa"},
	"H04": {"name": "灰翼审判者", "region": "snowridge", "point": Vector2(0.76, 0.54), "hp": 3400, "damage": 22, "speed": 78.0, "reach": 390.0, "radius": 163.0, "windup": 1.5, "cooldown": 4.2, "skill": "落羽裁决", "drop": "spirit_stone", "count": 2, "color": "#e4d4ac"},
	"H05": {"name": "霜典记录者", "region": "archive", "point": Vector2(0.66, 0.443), "hp": 3150, "damage": 18, "speed": 60.0, "reach": 468.0, "radius": 130.0, "windup": 1.3, "cooldown": 3.8, "skill": "霜文封印", "drop": "memory_sand", "count": 3, "color": "#9bddf1"},
	"H06": {"name": "锈钟守望者", "region": "quarry", "point": Vector2(0.72, 0.31), "hp": 2050, "damage": 20, "speed": 50.0, "reach": 247.0, "radius": 195.0, "windup": 1.5, "cooldown": 4.0, "skill": "震钟回响", "drop": "ore", "count": 4, "color": "#d3bd79"},
	"H07": {"name": "覆潮渊君", "region": "wetland", "point": Vector2(1230, 2250) / Vector2(4600, 3000), "hp": 4350, "damage": 20, "speed": 64.0, "reach": 260.0, "radius": 260.0, "windup": 1.45, "cooldown": 3.5, "skill": "逆潮环", "drop": "memory_sand", "count": 3, "color": "#76f6df"},
	"H08": {"name": "蚀月狩主", "region": "kilnwood", "point": Vector2(1540, 2360) / Vector2(4600, 3200), "hp": 4000, "damage": 19, "speed": 95.0, "reach": 228.0, "radius": 228.0, "windup": 1.1, "cooldown": 3.4, "skill": "弦月裂爪", "drop": "spirit_stone", "count": 2, "color": "#ddbaff"},
}
const ART := {
	"H01": preload("res://assets/characters/bosses/H01.png"),
	"H02": preload("res://assets/characters/bosses/H02.png"),
	"H03": preload("res://assets/characters/bosses/H03.png"),
	"H04": preload("res://assets/characters/bosses/H04.png"),
	"H05": preload("res://assets/characters/bosses/H05.png"),
	"H06": preload("res://assets/characters/bosses/H06.png"),
	"H07": preload("res://assets/characters/bosses/H07.png"),
	"H08": preload("res://assets/characters/bosses/H08.png"),
}

static func max_health(id: String, hard_mode: bool) -> int:
	var hp: int = DEFINITIONS[id].hp
	return ceili(hp * 1.25) if hard_mode else hp
