"""覆潮、蚀月套装。52 像素手绘底稿，透明边框内三倍整像素放大。"""
from pathlib import Path
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/items"
INK, WHITE = "#110f22", "#fffdf2"
TIDE = (
    "#131c38", "#1f345f", "#2a5584", "#4287aa", "#76c4d6",
    "#64302a", "#b66a29", "#ffbf49", "#fff0a6",
    "#0a475b", "#088b96", "#1cd5bd", "#9bffdc",
)
MOON = (
    "#201730", "#37244e", "#5e3981", "#8454ab", "#ce89df",
    "#39305c", "#646597", "#adc1e4", "#f4faef",
    "#641c40", "#ae133d", "#fb3446", "#ff957c",
)


def render(moon, kind):
    sprite = Sprite(52, 52)
    ink = ImageDraw.Draw(sprite._img())
    shade, dark, mid, blue, sky, bronze, copper, metal, shine, deep, sea, gem, glow = MOON if moon else TIDE

    def poly(c, *points):
        ink.polygon(points, c)

    def line(c, width, *points):
        ink.line(points, c, width, joint="curve")

    def oval(x, y, w, h, c, border=None, width=1):
        ink.ellipse((x-w, y-h, x+w, y+h), c, border, width)

    def jewel(x, y, r):
        oval(x, y, r+2, r+2, bronze, INK)
        oval(x, y, r+1, r+1, metal)
        oval(x, y, r, r, deep)
        oval(x, y-1, r-1, r-1, sea)
        oval(x-1, y-1, r-2, r-2, gem)
        line(glow, 1, (x-r+1, y), (x-1, y-r+1), (x+1, y-r+1))
        line(WHITE, 1, (x-1, y-r+1), (x-2, y-r+2))
        if r >= 5:
            if moon:
                oval(x+1, y-2, r-3, r-3, deep)
                line(gem, 1, (x-3, y+1), (x-1, y+3), (x+2, y+3))
                ink.point((x+2, y-1), WHITE)
            else:
                line(glow, 1, (x+1, y+r-2), (x+r-2, y+1))
                ink.point((x-3, y-1), WHITE)
                line(glow, 1, (x-3, y+1), (x, y-2), (x+2, y))
                line(WHITE, 1, (x, y-2), (x, y+2))
        line(shine, 1, (x-r, y-2), (x-2, y-r))

    def trim(*points):
        line(bronze, 4, *points)
        line(copper, 3, *points)
        line(metal, 2, *points)
        line(shine, 1, *((u, v-1) for u, v in points))

    def plume(x, y, side, size):
        # 同一固定点上的螺钿鳍或月狼绒，不改变装备的轮廓重心。
        for i in (2, 1, 0):
            u, v = x+i*side, y+i*3
            tip = (u+side*(size-i), v-size+i) if not moon else (u+side*(size-i), v+3*i-4)
            poly(INK, (u-3*side,v+3), (u-2*side,v-3), tip, (u+3*side,v+4))
            poly(copper if moon else sea, (u-2*side,v+2), (u-side,v-2), tip, (u+3*side,v+3))
            poly(metal if moon else gem, (u-side,v-2), tip, (u+side,v+1))
            line(shine if moon else glow, 1, (u-side,v-2), tip)
            if moon:
                line(WHITE, 1, (u+side, v), (tip[0]-side, tip[1]))
        line(metal, 1, (x-side, y-2), (x+side, y+4), (x, y+8))

    def cuirass():
        # 立领、左右垂袖、三层叠甲和分片下摆。
        poly(shade, (17,5), (32,5), (34,11), (25,21), (15,12))
        trim((17,9), (19,5), (31,5), (33,9))
        poly(INK, (18,8), (31,8), (25,18))
        for side in (-1, 1):
            def pt(dx, y):
                return 25+dx*side, y
            poly(shade, pt(9,9), pt(17,11), pt(22,31), pt(16,36), pt(10,30))
            poly(mid, pt(13,11), pt(17,16), pt(20,28), pt(16,31), pt(13,24))
            line(blue, 2, pt(16,18), pt(18,26))
            trim(pt(15,32), pt(21,28))
            line(gem, 1, pt(15,29), pt(20,25))
            poly(shade, pt(0,18), pt(10,15), pt(8,29), pt(13,43), pt(6,47), pt(1,44))
            poly(dark, pt(1,21), pt(8,21), pt(11,41), pt(5,45))
            poly(mid, pt(3,26), pt(7,31), pt(10,42), pt(6,44))
            line(blue, 1, pt(4,33), pt(6,42))
            line(metal, 2, pt(1,35), pt(5,45), pt(11,42))
            line(gem, 1, pt(7,34), pt(8,40))
            plume(*pt(13,11), side, 8)
            poly(bronze, pt(8,9), pt(13,9), pt(19,15), pt(12,21), pt(8,18))
            poly(mid, pt(8,10), pt(13,10), pt(17,15), pt(11,18), pt(7,15))
            line(sky, 1, pt(10,10), pt(14,10), pt(17,14))
            line(metal, 2, pt(8,16), pt(12,19), pt(18,15))
            oval(*pt(13,14), 2, 2, gem, bronze)
            ink.point(pt(13,13), WHITE)
        for n in (2, 1, 0):
            y = 14+n*5
            poly(INK, (14,y), (36,y), (34,y+5), (25,y+10), (16,y+6))
            poly(mid, (15,y-1), (35,y-1), (33,y+4), (25,y+8), (17,y+4))
            poly(blue, (16,y), (25,y+2), (24,y+6), (17,y+3))
            line(metal, 1, (17,y+5), (25,y+9), (33,y+5))
        trim((16,9), (25,18), (34,9))
        trim((17,30), (25,33), (33,30))
        jewel(25, 18, 4)
        jewel(25, 32, 2)
        if moon:
            for side in (-1,1):
                plume(25+side*6, 10, side, 7)
                line(shine, 2, (25+side*4, 12), (25+side*9, 8))
                line(WHITE, 1, (25+side*6, 12), (25+side*11, 10))

    def leggings():
        for side in (-1, 1):
            def pt(dx, y):
                return 25+dx*side, y
            poly(shade, pt(0,7), pt(12,8), pt(15,18), pt(11,45), pt(5,46), pt(3,31), pt(0,18))
            poly(dark, pt(2,8), pt(10,10), pt(13,19), pt(8,43), pt(5,35))
            poly(mid, pt(5,14), pt(12,15), pt(11,24), pt(5,26))
            line(blue, 2, pt(8,17), pt(9,24))
            line(metal, 2, pt(4,21), pt(8,24), pt(13,20))
            line(blue, 2, pt(6,34), pt(7,41))
            trim(pt(5,42), pt(8,44), pt(11,42))
            plume(*pt(12,15), side, 6)
            poly(bronze, pt(3,26), pt(9,24), pt(14,26), pt(11,34), pt(7,37), pt(4,33))
            poly(copper, pt(4,27), pt(12,27), pt(10,32), pt(7,35))
            line(shine, 1, pt(4,28), pt(7,33), pt(11,30))
            jewel(*pt(8,28), 2)
        oval(25, 8, 13, 4, shade, metal, 2)
        poly(dark, (12,8), (25,10), (38,8), (39,14), (25,18), (11,14))
        trim((12,10), (25,14), (38,10))
        for x in (16, 34):
            line(bronze, 3, (x,10), (x,15))
            line(metal, 1, (x,10), (x,14))
        jewel(25, 14, 3)
        poly(bronze, (22,19), (28,19), (25,24))
        line(gem, 1, (25,19), (25,22))

    def boot(x, y):
        def pt(u, v):
            return x+u, y+v
        poly(INK, pt(7,0), pt(22,-2), pt(20,20), pt(22,25), pt(20,29),
             pt(15,30), pt(13,28), pt(5,32), pt(-4,31), pt(-5,28), pt(-3,24), pt(6,18))
        poly(shade, pt(7,1), pt(21,-1), pt(19,20), pt(20,26), pt(13,25),
             pt(6,30), pt(-3,29), pt(-2,24), pt(7,18))
        poly(mid, pt(7,3), pt(17,3), pt(14,18), pt(7,24), pt(0,23), pt(7,16))
        poly(blue, pt(8,4), pt(11,4), pt(10,16), pt(4,21), pt(8,15))
        oval(*pt(14,1), 8, 3, INK, metal)
        plume(*pt(17,5), 1, 6)
        trim(pt(6,5), pt(12,8), pt(20,4))
        trim(pt(6,13), pt(12,16), pt(18,13))
        line(sky, 1, pt(8,12), pt(12,14), pt(16,11))
        jewel(*pt(13,16), 2)
        poly(copper, pt(-3,25), pt(2,21), pt(7,23), pt(10,26), pt(5,29), pt(-3,28))
        poly(metal, pt(-3,25), pt(2,22), pt(6,23), pt(3,26), pt(-3,26))
        line(shine, 2, pt(-2,24), pt(2,22), pt(5,23))
        line(bronze, 2, pt(-3,29), pt(5,30), pt(14,25), pt(20,26))
        line(metal, 1, pt(-2,29), pt(5,29), pt(13,24), pt(20,25))
        line(gem, 1, pt(6,23), pt(9,25))

    def necklace():
        # 链节交替朝向，在小尺寸下保留斜向亮边。
        for side in (-1,1):
            prev = 25+side*20, 4
            for i in range(1,10):
                x = 25+round(side*(20-i**1.39))
                y = 3+round(i*3.7-i*i*.14)
                line(bronze, 3, prev, (x,y))
                line(metal, 1, prev, (x,y))
                oval(*prev, 1+i%2, 2, copper, metal)
                ink.point((prev[0],prev[1]-1), WHITE)
                prev = x,y
            plume(25+side*9, 29, side, 8)
            line(bronze, 4, (25+side*13,29), (25+side*10,38), (25,45))
            line(metal, 2, (25+side*14,28), (25+side*10,37), (25,44))
            line(shine, 1, (25+side*14,27), (25+side*11,35))
            jewel(25+side*14, 17, 2)
        poly(bronze, (21,39), (29,39), (25,48))
        line(shine, 2, (25,39), (25,46))
        jewel(25,23,3)
        jewel(25,34,7)

    def ring():
        oval(26, 28, 17, 18, bronze, INK)
        oval(26, 28, 16, 17, copper, metal)
        oval(27, 28, 14, 16, dark, shine)
        oval(27, 27, 13, 14, bronze, metal)
        oval(29, 26, 10, 12, (0,0,0,0), INK, 2)
        ink.arc((11,12,42,44), 72, 189, fill=shine, width=2)
        ink.arc((13,14,41,43), 55, 149, fill=gem, width=1)
        line(metal, 2, (11,28), (19,23), (23,13))
        line(copper, 3, (30,13), (35,17), (40,17))
        plume(12, 18, -1, 7)
        plume(28, 12, 1, 8)
        poly(shade, (7,20), (16,7), (30,6), (32,17), (18,29))
        trim((9,20), (17,27), (31,16))
        jewel(19,15,8)
        jewel(13,29,2)
        jewel(33,13,2)
        line(WHITE, 1, (14,3), (14,10))
        line(WHITE, 1, (11,6), (17,6))

    if kind == "boots":
        boot(9, 9)
        boot(23, 15)
    else:
        {"top": cuirass, "legs": leggings, "necklace": necklace, "ring": ring}[kind]()
    sprite.outline(INK, diagonals=True)
    image = sprite.composite()
    x, y, right, bottom = image.getbbox()
    assert x > 0 and y > 0 and right < 52 and bottom < 52, (kind, image.getbbox())
    crop = image.crop(image.getbbox())
    crop = crop.resize((crop.width*3, crop.height*3), Image.Resampling.NEAREST)
    icon = Image.new("RGBA", (160, 160))
    icon.paste(crop, ((160-crop.width)//2, (160-crop.height)//2))
    return icon


if __name__ == "__main__":
    for group in ("s4", "s5"):
        for slot in ("top", "legs", "boots", "necklace", "ring"):
            render(group == "s5", slot).save(OUT / f"{group}-{slot}.png")
