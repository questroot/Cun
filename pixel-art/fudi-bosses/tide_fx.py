"""覆潮渊君 H07。五技朝右，中心 (48, 48)，水柱落点 (32, 68)。"""
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/effects"
DEEP, BLUE, JADE, AQUA, FOAM, WHITE = (
    "#101942", "#164778", "#058f9c", "#17e1c6", "#8affde", "#f3fff3")
BRONZE, GOLD, SUN = "#bc5931", "#ffb53b", "#fff2a4"


def star(p, x, y, r):
    p.polygon([(x-r, y), (x-1, y-1), (x, y-r-1), (x+1, y-1),
               (x+r, y), (x+1, y+1), (x, y+r+1), (x-1, y+1)], GOLD)
    p.line((x-r+1, y, x+r-1, y), SUN)
    p.line((x, y-r, x, y+r), WHITE)


def drop(p, x, y, u, v, w):
    p.line((x, y, u, v), BLUE, w+2)
    p.line((x, y, u, v), AQUA, w)
    p.line((u-1, v, u, v-1), WHITE)


def ribbon(p, path, width):
    """一条水脊分成暗底、青色透光层与断开的白沫。"""
    for color, weight in [(DEEP, 1), (BLUE, .82), (JADE, .65), (AQUA, .38)]:
        p.line(path, color, max(1, round(width*weight)), "curve")
    p.line([(u, v-1) for u, v in path], FOAM)
    n = len(path)
    p.line(path[n//4:n//2], WHITE, 2)


def curl(p, x, y, start, end, radius, w, sy=1):
    nodes = []
    for i in range(45):
        t = i/44
        a = start+(end-start)*t
        r = radius*(1-.86*t)
        nodes.append((round(x+r*cos(a)), round(y+sy*r*sin(a))))
    ribbon(p, nodes, w)


def tide(p, f):
    # 顺环切线翻卷的单片浪，不填充环内安全区。
    x = [35, 40, 47, 53, 60, 66, 71, 76][f]
    h = [12, 20, 24, 23, 15, 8, 4, 2][f]
    y = 56-h
    for j in (1, 0):
        u = x-10*j
        v = y+7*j
        if f < 6:
            p.polygon([(max(6, u-35), 55), (u-15, 49), (u-7, v+2),
                       (u, v-1), (u-4, 46), (u+9, 55)], BLUE if j else JADE)
            path = [(max(6, u-33), 54), (u-15, 48), (u-8, v+3),
                    (u-3, v), (u+4, v), (u+9, v+5), (u+8, v+9)]
            ribbon(p, path, 5 if j else 7)
            p.line([(u-8, v+6), (u-13, 52), (u-17, 53)], FOAM)
    if f < 5:
        # 破浪的卷唇和弧形泡沫。
        curl(p, x+4, y+7, -pi*.81, pi*.55, 9, 5)
        for j in range(4):
            u, v = x-6+4*j, y-3+abs(j-1)
            p.ellipse((u-2, v-1, u+3, v+3), FOAM)
            p.line((u-1, v, u+1, v-1), WHITE, 2)
        p.line([(x-11, 51), (x-7, y+8), (x, y+4)], AQUA, 2)
        p.line([(x-20, 52), (x-14, 50), (x-8, y+7)], GOLD)
        p.line([(x+4, y+16), (x+11, 53), (x+18, 54)], BLUE, 3)
    for i in range(3):
        v = 55+i*3
        nodes = [(a, v+round(1.3*sin(a*.25+f))) for a in range(9+i*5+f*4, 82-i*2)]
        if i == 0:
            ribbon(p, nodes, 4)
        else:
            p.line(nodes[i*4:i*4+12], AQUA)
            p.line(nodes[15+i*3:32], FOAM)
            p.line(nodes[-7:], AQUA)
    rng = Random(241)
    for i in range(23-f*2):
        a = rng.uniform(-1.05, 1.05)
        u = x + round(a*13 + f*.25)
        v = y + rng.randint(-6, 6) - round(sin(f*.65+i)*4)
        drop(p, u, v, u+round(a*3), v-3+f, 1+i%2)
    if f < 6:
        star(p, x+6, y+2, 4)


def lance(p, x, y, d, flare):
    # 戟头沿技能轴发射。十字的两端由同一轮廓镜像。
    def facet(color, *nodes):
        p.polygon([(x+u*d, y+v) for u, v in nodes], color)

    for side in (-1, 1):
        facet(BRONZE, (-22, 0), (-15, side*8), (-5, side*8), (-13, side*4))
        facet(GOLD, (-21, 0), (-15, side*8), (-6, side*8), (-14, side*6))
        p.line([(x-19*d, y), (x-14*d, y+side*6), (x-8*d, y+side*7)], SUN)
    facet(DEEP, (-24, 0), (-14, -5), (1, 0), (-14, 5))
    facet(GOLD, (-22, 0), (-14, -4), (0, 0), (-14, 4))
    facet(WHITE, (-22, 0), (-14, -4), (0, 0))
    facet(JADE, (-20, 0), (-15, -2), (-7, 0), (-15, 2))
    star(p, x-14*d, y, flare)


def stream(p, f, mirror):
    x = [56, 68, 77, 83, 84, 85, 86, 87][f]
    w = [5, 8, 11, 10, 8, 6, 4, 2][f]
    for d in ((1, -1) if mirror else (1,)):
        length = [12, 24, 32, 36, 37, 38, 39, 40][f] if mirror else x-48
        start = 0 if mirror else -35+f
        end = length
        ribbon(p, [(48+i*d, 48) for i in range(start, end)], w)
        rng = Random(803)
        if mirror:
            for j in range(4):
                a = 48+d*(j*6+2+f)
                for sign in (-1, 1):
                    p.line((a, 48+sign*6, a+d*5, 48), JADE, 3)
                    p.line((a, 48+sign*5, a+d*4, 48), FOAM)
        else:
            p.line((48+start, 48, x-8, 48), BRONZE, 4)
            p.line((48+start, 47, x-8, 47), GOLD, 2)
            p.line((28, 47, x-8, 47), SUN)
        for sign in (-1, 1):
            path = []
            for i in range(start, end-2):
                t = (i-start)/(end-start)
                if mirror:
                    dy = 3 + round(w*.7*(1-t)+2*cos(i*.35-f))
                else:
                    dy = round((1.3-t)*(3+w*.7)*sin(i*.14-sign*.52-f*.93))
                path.append((48+i*d, 48+sign*dy))
            ribbon(p, path, 2+w//2)
            for j in range(8):
                u = 48 + (end-5-(rng.randrange(end-start)+f*7)%(end-start))*d
                v = 48 + sign*(w+1+rng.randrange(7))
                p.line((u, v, u+4*d, v-sign), AQUA if j%2 else WHITE)
                if j%3 == 0:
                    p.line((u-3*d, v, u-6*d, v+sign), BLUE, 2)
        if not mirror and 1 <= f <= 4:
            for j in range(3):
                u = x-24-j*9
                p.line((u, 48, u-5, 48), SUN, 2)
                p.line((u, 47, u-1, 49), WHITE, 2)
        if f < 6 and not mirror:
            lance(p, 48+length*d, 48, d, 5 if f < 4 else 3)
        if mirror and f < 7:
            u = 48+end*d
            p.polygon([(u, 48), (u-9*d, 42), (u-6*d, 48), (u-9*d, 54)], GOLD)
            p.line([(u-9*d, 42), (u, 48), (u-9*d, 54)], SUN)
            star(p, u, 48, 3)
    if mirror:
        r = 3+w//2
        for size, shade in [(r+2, DEEP), (r, GOLD), (r-2, JADE)]:
            p.polygon([(48-size, 48), (48, 48-size), (48+size, 48), (48, 48+size)], shade)
        star(p, 48, 48, r//2+1)


def abyss(p, f):
    # 三点海眼由地图在三个落点各放一枚，外圈浪花向中心旋入。
    r = [16, 23, 30, 34, 34, 32, 28, 22][f]
    w = [5, 7, 8, 9, 7, 5, 3, 2][f]
    if f < 6:
        p.ellipse((49-r, 49-r, 47+r, 47+r), "#10194295")
    for i in range(3):
        a = i*tau/3-f*.61
        curl(p, 48, 48, a, a+3.5, r, w)
        for j in range(7):
            b = a+j*.13
            dx, dy = cos(b), sin(b)
            u, v = round(48+(r+3)*dx), round(48+(r+3)*dy)
            drop(p, u, v, u+round(3*dy), v-round(3*dx), 1)
        for layer in (1, 2):
            path = []
            for k in range(27):
                b = a+.28+layer*.36+k*.05
                d = (r-3-layer*2)*(1-k*.016)
                path.append((round(48+d*cos(b)), round(48+d*sin(b))))
            p.line(path, JADE if layer == 1 else BLUE, 2)
            p.line(path[:7], WHITE if layer == 1 else AQUA)
            p.line(path[-6:], GOLD if layer == 1 else FOAM)
        star(p, round(48+r*cos(a)), round(48+r*sin(a)), 2)
    if f < 6:
        h = w+2
        p.ellipse((48-h, 48-h, 48+h, 48+h), DEEP, GOLD, 2)
        p.arc((49-h, 49-h, 47+h, 47+h), 180, 330, SUN, 2)
        star(p, 48, 48, h//2)


def cleave(p, f):
    # 释放点在扇形轴的 42%。向右扫出弧刃，左侧与身后留空。
    head = [-.62, -.20, .26, .72, 1.04, 1.11, 1.12, 1.12][f]
    tail = [-1.1, -1.1, -1.09, -.97, -.71, -.32, .08, .46][f]
    w = [5, 9, 11, 12, 8, 6, 4, 2][f]
    for j in (2, 1, 0):
        radius = 38-j*6
        nodes = []
        for i in range(41):
            a = tail + (head-tail)*i/40
            r = radius + 2*sin(a*8+f) if j else radius
            nodes.append((round(44+r*cos(a)), round(48+r*sin(a))))
        ribbon(p, nodes, max(2, w-2*j))
        u, v = nodes[-1]
        if j == 0:
            p.line([(x+3, y) for x, y in nodes], GOLD, 2)
            p.line([(x+4, y) for x, y in nodes[15:]], SUN)
            star(p, u, v, max(2, w//2))
        for i in range(3, 36, 7):
            a, b = nodes[i]
            drop(p, a-5, b, a-9, b-3, 1)
        if j == 0 and 1 <= f <= 5:
            for i in (9, 27):
                a, b = nodes[i]
                curl(p, a-12, b, -.45, pi*1.4, 9, 4)
                star(p, a-3, b-1, 2)


def eruption(p, f):
    height = [14, 36, 55, 58, 44, 24, 8, 0][f]
    radius = [10, 14, 18, 21, 25, 28, 27, 24][f]
    rng = Random(719)
    # 戟锋从两股交缠水流中升起。
    for i in range(3):
        r = radius - i*4
        h = max(1, r//4)
        p.arc((32-r, 68-h, 32+r, 68+h), 8, 342, BLUE, 3)
        p.arc((32-r, 68-h, 32+r, 68+h), 16, 155+i*11, AQUA, 2)
        p.arc((32-r, 68-h, 32+r, 68+h), 57, 110, WHITE)
    if f < 7:
        top = 68-height
        p.polygon([(23, 68), (29, top+7), (32, top), (37, top+8), (41, 68)], BLUE)
        for dx, shade in [(-3, JADE), (2, AQUA), (0, WHITE)]:
            p.line((32+dx, top+3, 32+dx, 67), shade, 3)
        for sign in (-1, 1):
            r = 6+height//6
            nodes = []
            for i in range(height):
                t = i/height
                dx = round((2+r*t)*sin(t*7.3+f*.27))
                nodes.append((32+sign*dx, 67-i))
            ribbon(p, nodes, 7)
            a, b = nodes[-1]
            curl(p, a, b+3, -pi*.5, -pi*.5+sign*4.8, 6, 3)
            for j in range(6):
                u, v = nodes[height-j-1]
                p.ellipse((u-2, v-2, u+1, v+2), FOAM if j%2 else AQUA)
                p.point((u-2, v-1), WHITE)
            if height > 20:
                path = [(32+sign*3, 67), (32+sign*7, 58), (32+sign*16, 51),
                        (32+sign*21, 48), (32+sign*23, 40+f)]
                ribbon(p, path, 6)
                p.line([(u-sign*3, v-5) for u, v in path[1:]], AQUA, 2)
                star(p, 32+sign*22, 42+f, 2)
            p.line([(32+sign*4, 65), (32+sign*r, top+15), (32+sign*(r+2), top+8)], GOLD, 2)
        if height > 20:
            p.polygon([(32, top-4), (37, top+8), (32, top+17), (27, top+8)], GOLD)
            p.polygon([(32, top-4), (32, top+17), (27, top+8)], SUN)
            p.polygon([(32, top+2), (35, top+8), (32, top+12), (29, top+8)], JADE)
            star(p, 32, top+8, 5)
        for i in range(7):
            u = 15+i*5
            v = round(68-(4+height*.22)*(1-abs(i-3)/5))
            drop(p, 32+(u-32)//2, 68, u, v, 2)
            p.ellipse((u-2, v-1, u+1, v+2), FOAM)
    for i in range(36):
        # 水珠离地、抛起后加速下坠。
        t = f/7 + rng.uniform(-.15, .15)
        speed = rng.uniform(14, 52)
        side = -1 if i%2 else 1
        if 0 < t < 1:
            u = 32+side*round((.3+t*.7)*rng.uniform(12, 28))
            v = round(66-speed*4*t*(1-t))
            drop(p, u-side, v+round(4-8*t), u, v, 1+i%2)
            if i%7 == 0:
                star(p, u, v, 2)


def seal():
    art = Sprite(32, 32)
    ink = ImageDraw.Draw(art._img())
    for d in (-1, 1):
        x = 16 + d*9
        ink.line([(16, 21), (x, 15), (x, 7)], BRONZE, 4)
        ink.line([(16, 20), (x, 14), (x, 7)], GOLD, 2)
        ink.line([(16, 19), (x, 13), (x, 7)], SUN)
        ink.polygon([(x, 4), (x-3, 10), (x+3, 10)], GOLD)
        ink.line((x, 5, x-2, 9), WHITE)
        ink.arc((2, 9, 29, 26), 10 if d == 1 else 100, 80 if d == 1 else 173, AQUA, 2)
    ink.line((16, 5, 16, 28), GOLD, 3)
    ink.line((15, 6, 15, 27), SUN)
    ink.polygon([(16, 1), (20, 10), (16, 13), (12, 10)], GOLD)
    ink.polygon([(16, 1), (16, 12), (12, 10)], SUN)
    ink.ellipse((12, 15, 20, 23), DEEP, GOLD)
    ink.polygon([(16, 16), (18, 19), (16, 22), (14, 19)], AQUA)
    ink.line((16, 17, 15, 19), WHITE)
    art.outline(DEEP)
    return art.composite()


def sheet(draw, size):
    atlas = Image.new("RGBA", (size[0]*8, size[1]))
    for f in range(8):
        art = Image.new("RGBA", size)
        draw(ImageDraw.Draw(art), f)
        left, top, right, bottom = art.getbbox()
        assert left > 0 and top > 0 and right < size[0] and bottom < size[1]
        # 实色像素下铺光，外晕与末段残光分别控制透明度。
        halo = Image.new("RGBA", size, AQUA)
        mask = art.getchannel("A").filter(ImageFilter.GaussianBlur(2.3))
        halo.putalpha(mask.point(lambda a: a*.39 if a > 8 else 0))
        ImageDraw.Draw(halo).rectangle((0, 0, size[0]-1, size[1]-1), outline=0, width=2)
        frame = Image.alpha_composite(halo, art)
        fade = [1, 1, 1, 1, .96, .76, .47, .23][f]
        frame.putalpha(frame.getchannel("A").point(lambda a: round(a*fade)))
        atlas.paste(frame, (f*size[0], 0))
    return atlas


MOVES = {"tide": tide, "spear": lambda p, f: stream(p, f, False), "abyss": abyss,
         "cleave": cleave, "mirror": lambda p, f: stream(p, f, True)}


if __name__ == "__main__":
    for name, move in MOVES.items():
        sheet(move, (96, 96)).save(OUT/"fudi-pixelfx"/f"H07-{name}.png")
    sheet(eruption, (64, 80)).save(OUT/"boss-areas/H07.png")
    seal().save(OUT/"boss-areas/H07-sigil.png")
