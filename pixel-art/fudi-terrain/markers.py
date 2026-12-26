"""福地小地图图标。每个字符对应一个像素，顺序与小地图绘制一致。"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

COLORS = {
    "#": "#0b1b26", "H": "#fffad6", "Y": "#ffdb65", "O": "#e79136", "o": "#9b4924",
    "W": "#e5ffff", "C": "#63faff", "B": "#329be2", "b": "#2d508c",
    "G": "#79ffbf", "T": "#27c898", "t": "#13756e", "L": "#bbf570",
    "P": "#ff8de5", "V": "#be5de0", "v": "#6d388f", "R": "#ff5854", "r": "#ba2037",
}

GATE = """
.....###.....
...##WCW##...
..#CCWBCCC#..
.#WCb###bCB#.
.#CB#bCCb#B#.
.#CB#Cb.b#B#.
.#CB#b..C#B#.
.#WB#..bC#W#.
.#CB#..Cb#B#.
.#CB#bCb.#B#.
#WCBB###BBCB#
#C#CCWWCCC#B#
##.#######.##
"""
SCROLL = """
..#########..
.#HYHHHHYYO#.
.#YO#####YO#.
.##OYHHHHYO#.
..#YHoooHYO#.
..#YHHHHHYO#.
..#YHooHHYO#.
..#YHHHHHYO#.
.#######YYO#.
#YHHHHYO#YO#.
#OYYYYOO#o#..
.#########...
"""
DONE = """
...#####...
..#GGTTT#..
.#GtttttW#.
#GtttttWWG#
#TttttWWtt#
#TtWGWWttt#
#TGWWWtttt#
#TtGWttttt#
.#Ttttttt#.
..#TTTTT#..
...#####...
"""
HOUSE = """
......#......
.....#Y#.....
....#GGG#....
#..#GTTTT#..#
#G#GTTTTTT#G#
.#GTTttttTT#.
..#########..
..#OHYYYHO#..
..#YO###OY#..
..#YO#o#OY#..
.##OO#o#OO##.
.#YYYOoOYYY#.
..#########..
"""
CHEST = """
..#####..
.#HYYYO#.
#YOOOOOO#
#oo###oo#
###HYH###
#YO#O#YO#
#Ooo#ooO#
.#######.
"""
BOSS = """
......#......
.....#R#.....
....#RRR#....
...#RWWWR#...
..#RWWWWWR#..
.#RWWWWWWWR#.
#RRW##W##WRr#
.#rW##W##Wr#.
..#rWWWWWr#..
...#WrWrW#...
....#rrr#....
.....#r#.....
......#......
"""
PERSON = """
..###..
.#HHY#.
.#YYO#.
.#YOo#.
..###..
.#HYO#.
#HYYYO#
#YYOOO#
.#####.
"""
LEAF = """
....###.
...#LLG#
...#GTG#
####TG#.
#LLGT#..
#GGT#...
.##T#...
..##....
"""
FIRE = """
.....#.....
....#Y#....
....#YR#...
.#.#YYO#...
#Y#YYOOR##.
#OYYHYOOYY#
#OYHHHYYOR#
#RYHHHHYOR#
.#ROYYYOR#.
..#rRRRr#..
...#####...
"""


def recolor(icon, old, new):
    return icon.translate(str.maketrans(old, new))


ICONS = [GATE, SCROLL, DONE, HOUSE, recolor(HOUSE, "GTt", "PVv"), CHEST,
         recolor(CHEST, "YOo", "PVv"), BOSS, PERSON,
         recolor(PERSON, "HYOo", "WCBb"), LEAF, FIRE]


if __name__ == "__main__":
    atlas = Sprite(180, 15)
    for index, icon in enumerate(ICONS):
        rows = icon.strip().splitlines()
        width = len(rows[0])
        assert all(len(row) == width for row in rows)
        for y, row in enumerate(rows):
            for x, color in enumerate(row):
                if color != ".":
                    atlas.px(index * 15 + (15 - width) // 2 + x, (15 - len(rows)) // 2 + y, COLORS[color])
    atlas.save_png(Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain/markers.png")
