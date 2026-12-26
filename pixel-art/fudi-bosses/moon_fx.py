"""蚀月狩主。月刃、星火和影狼，八帧横排，招式中心 (48,48)，喷涌脚点 (32,68)。"""
from math import cos, sin, pi, tau
from pathlib import Path
from random import Random
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/effects"
INK, NIGHT, BLUE, PURPLE, VIOLET, LILAC = (
    "#0d081e", "#211638", "#383069", "#6833b5", "#ad52fa", "#ebaaff")
IRON, SILVER, WHITE = "#6b66a8", "#c6c9fb", "#fff9fb"
BLOOD, ROSE, PINK = "#a41e56", "#ff3965", "#ff99aa"
COPPER, GOLD, SUN = "#b45637", "#ffbb52", "#fff1b4"


def star(p, x, y, r, color):
    p.line((x-r, y, x+r, y), color)
    p.line((x, y-r-1, x, y+r+1), color)
    if r > 2:
        p.rectangle((x-1, y-1, x+1, y+1), color)
    p.point((x, y), WHITE)


def trail(p, path, width, edge):
    """沿速度方向拖出尖尾，芯部白亮。"""
    for i in range(len(path)-1):
        w = round(width*(i+1)/len(path))
        for color, thickness in [(NIGHT, w+2), (PURPLE, w), (VIOLET, w//2)]:
            p.line(path[i:i+2], color, max(1, thickness))
    n = len(path)
    p.line(path[n//4:], edge, 2)
    p.line(path[n//2:], WHITE)


def wolf(p, f):
    # 重心、低头、张颌、尾尖、前掌与后蹬。头先出，身体越过前足落地。
    x, y, head, gape, tail, paw, foot = [
        (35, 55, 0, 1, -10, (18, 13), (-11, 13)),
        (36, 52, -2, 3, -14, (20, 11), (-13, 16)),
        (39, 44, -4, 5, -9, (25, 6), (-17, 19)),
        (44, 38, -5, 8, -3, (30, 5), (-23, 17)),
        (49, 38, -3, 7, 4, (31, 8), (-25, 9)),
        (53, 44, 0, 2, -2, (28, 16), (-22, 9)),
        (55, 49, 1, 1, -9, (22, 19), (-13, 16)),
        (56, 52, 0, 0, -13, (17, 17), (-8, 14)),
    ][f]
    p.arc((17, 56, 82, 73), 12, 344, PURPLE, 3)
    p.arc((18, 56, 81, 72), 30, 160, LILAC)
    for j in range(4):
        a = (j*.5 + f*.11)*pi
        u, v = round(49+32*cos(a)), round(65+8*sin(a))
        star(p, u, v, 2 if j%2 else 1, LILAC)
    for j in range(3):
        u = max(4, x-28-4*j)
        v = y+tail+j*5
        trail(p, [(u, v-3), (u+6, v), (x-15, y-1), (x-8, y)], 4, VIOLET)
    if 2 <= f <= 5:
        for i in range(8):
            a = x-32+(9*i+f*2)%30
            b = y-17+(7*i+f*3)%27
            p.line((a-3, b, a+2, b), VIOLET)
            if i%2:
                p.point((a+2, b), WHITE)
    # 蓬松的长尾与背脊连成一道剪影。
    p.polygon([(x-7, y-5), (x-19, y-5), (x-30, y+tail-4), (x-29, y+tail),
               (x-32, y+tail-1), (x-27, y+tail+5), (x-32, y+tail+5),
               (x-22, y+tail+9), (x-10, y+4)], NIGHT)
    p.line([(x-32, y+tail), (x-25, y+tail+5), (x-17, y-3), (x-11, y-3)], VIOLET, 2)
    p.line((x-29, y+tail-3, x-18, y-5), LILAC)

    def leg(front, near):
        dx, dy = paw if front else foot
        a = x + (9 if front else -11)
        u = x + dx + (0 if near else -9 if front else 9)
        v = y + dy + (0 if near else 7 if front and 2 <= f <= 4 else -4)
        if front:
            joints = [(a, y+1), (a+1, y+8), (u-4, v), (u, v)]
        else:
            joints = [(a, y), (a+3, y+6), (u-3, v-3), (u, v)]
        p.line(joints, INK, 6, "curve")
        p.line(joints, NIGHT if near else BLUE, 4)
        p.line([(i, j-2) for i, j in joints], VIOLET if near else IRON)
        p.ellipse((u-2, v-2, u+4, v+2), NIGHT, INK)
        p.line((u+1, v-1, u+4, v), VIOLET, 2)
        if near:
            for i in (0, 2):
                p.line((u+1+i, v, u+3+i, v+2), SILVER)
            p.line((u-4, v-2, u-5, v+2), GOLD)
            p.line((u-3, v-2, u-4, v+1), COPPER)

    leg(False, False)
    leg(True, False)
    p.polygon([(x-17, y+1), (x-15, y-5), (x-9, y-8), (x, y-8), (x+10, y-11),
               (x+17, y-5), (x+15, y+8), (x+9, y+10), (x, y+5), (x-12, y+5)], INK)
    p.ellipse((x-16, y-6, x-4, y+5), NIGHT)
    p.polygon([(x-16, y-1), (x-10, y-7), (x+10, y-10), (x+12, y+6),
               (x-1, y+3), (x-11, y+2)], NIGHT)
    p.line((x-17, y-2, x-10, y-5), BLUE, 2)
    leg(False, True)
    leg(True, True)
    p.line([(x-16, y-3), (x-10, y-8), (x, y-9), (x+10, y-13)], LILAC, 2)
    p.line([(x-12, y-3), (x-5, y-5), (x-1, y), (x+6, y-3)], BLUE)
    for dx, dy, r in [(-12, -3, 1), (-5, -5, 1), (-1, 0, 2), (6, -3, 1)]:
        star(p, x+dx, y+dy, r, GOLD if dx == -1 else VIOLET)
    # 颈毛尖向后，银边和耳尖勾出狼首。
    u, v = x+17, y-4+head
    for i, length in enumerate((11, 16, 18, 14, 10)):
        a, b = u-length, v-10+i*5
        p.polygon([(u+2, v-5), (a, b-2), (a+5, b+3), (a, b+5),
                   (u-2, v+10)], BLUE)
        p.line([(u, v-7+i*2), (a, b-2), (a+5, b+2)], SILVER, 2)
        p.line((a+1, b-2, a+6, b-1), WHITE)
    p.polygon([(u, v-6), (u+6, v-15), (u+7, v-6)], NIGHT, LILAC)
    p.polygon([(u-5, v+3), (u-6, v-7), (u-9, v-16), (u+1, v-9),
               (u+6, v-8), (u+8, v-4), (u+16, v-3), (u+15, v+1),
               (u+7, v+1), (u, v+7)], INK)
    p.polygon([(u-7, v-13), (u, v-6), (u-4, v-5)], PURPLE)
    p.line([(u-9, v-16), (u, v-9), (u+5, v-9), (u+9, v-5), (u+15, v-4)], SILVER, 2)
    p.line([(u-4, v-4), (u, v-6), (u+4, v-4), (u+10, v-3)], COPPER, 2)
    p.line((u, v-7, u+5, v-5), GOLD)
    p.line((u-3, v-4, u+5, v-2), ROSE, 2)
    p.line((u+2, v-3, u+5, v-3), WHITE)
    p.line((u+9, v-1, u+14, v-1), IRON)
    p.point((u+15, v-3), WHITE)
    p.polygon([(u, v+2), (u+5, v), (u+14, v+gape), (u+11, v+gape+3),
               (u+3, v+6)], INK)
    p.line((u+5, v+2, u+12, v+gape), ROSE)
    p.line((u+3, v+6, u+11, v+gape+3), IRON)
    p.line((u-3, v+6, u+1, v+6), IRON, 2)
    for j in (9, 13):
        p.polygon([(u+j-1, v), (u+j+1, v), (u+j, v+3)], WHITE)
    p.line((u+11, v+gape+1, u+12, v+gape-1), SUN)
    p.line((u+2, v+5, u+6, v+4), BLUE)
    p.line((u-1, v+2, u+3, v+3), NIGHT)
    p.line((u+14, v-2, u+16, v-2), INK)
    if 2 <= f <= 5:
        p.line((u-16, v-2, u+1, v-3), BLOOD)
        star(p, u+3, v-3, 2, PINK)


def claw(p, f):
    # 三爪从上向下依次划开，爪尖要比残弧快一拍。
    head = [-.72, -.16, .46, .91, 1.1, 1.18, 1.2, 1.22][f]
    tail = [-1.13, -1.10, -1, -.86, -.51, -.04, .41, .77][f]
    w = [5, 9, 10, 10, 8, 6, 4, 2][f]
    for j in (2, 1, 0):
        path = []
        for i in range(55):
            t = i/54
            a = tail+(head-tail)*t-j*.1
            r = 40-j*8-6*(1-t)**2
            path.append((round(44+r*cos(a)), round(48+r*sin(a))))
        trail(p, path, w, LILAC)
        p.line([(u+2, v) for u, v in path[17:]], ROSE, 2)
        p.line([(u+3, v) for u, v in path[27:]], PINK)
        u, v = path[-1]
        star(p, u, v, 2+w//3, SUN)
        for i in range(15, 55, 8):
            a, b = path[i]
            p.line((a-4, b, a-10-(i%3), b-4), VIOLET)
            p.line((a-4, b, a-7, b-2), SILVER)


def pounce(p, f):
    # 低伏的狼影化作一道赤瞳，流星状银鬃沿地面掠过。
    x = [37, 51, 70, 81, 85, 87, 88, 89][f]
    w = [6, 9, 11, 10, 8, 6, 4, 2][f]
    for d in (-1, 1):
        path = [(9+f*3, 48+d*w), (x-29, 48+d*(w+3)), (x-21, 48+d*w),
                (x-11, 48+d*6), (x-4, 48+d*3), (x, 48)]
        trail(p, path, 6, LILAC)
        for j in range(6):
            u = max(6, x-17-(j*11+f*3)%(x-22))
            v = 48+d*((j*5+f)%14+2)
            p.line((u, v, u+12, v-2*d), PURPLE, 2)
            p.line((u+4, v, u+13, v-2*d), SILVER if j%2 else VIOLET)
    if f < 6:
        p.polygon([(11, 46), (x-28, 46), (x-32, 32), (x-15, 39), (x-8, 44),
                   (x, 46), (x-6, 49), (x-14, 50), (x-9, 54), (x-20, 54),
                   (x-34, 61), (x-29, 51), (8, 51)], NIGHT)
        p.line([(x-32, 34), (x-13, 40), (x-9, 43), (x, 46)], SILVER, 2)
        p.line([(x-30, 39), (x-23, 43), (x-29, 45), (x-16, 48)], PURPLE, 3)
        p.polygon([(x-32, 32), (x-20, 39), (x-25, 42)], PURPLE)
        for j in range(4):
            a = x-24+j*3
            b = 42+j*4
            p.polygon([(a+3, b-2), (a-10, b+1), (a-5, b+3), (a-11, b+5), (a, b+3)], BLUE)
            p.line((a+3, b-2, a-10, b+1), SILVER, 2)
        p.line((x-18, 39, x-10, 43), GOLD, 2)
        p.line((x-10, 43, x-3, 45), WHITE)
        p.line((x-12, 49, x-12, 51), WHITE)
        p.line((x-15, 50, x-9, 54), ROSE, 2)
        p.line((x-10, 52, x-7, 49), SUN)
        star(p, x-12, 45, 3, GOLD)
        p.line((x-27, 45, x-12, 44), ROSE, 2)
        p.line((x-16, 44, x-11, 45), WHITE)
    p.line((9+f*4, 48, x-14, 45), ROSE, 2)
    p.line((21+f*4, 48, x-14, 45), SUN)
    for i in range(9):
        u = 6+(i*15+f*9)%(x-15)
        v = 35+(i*7+f*2)%28
        p.line((u, v, u+4, v), VIOLET if i%2 else SILVER)


def moon(p, x, y, r):
    p.ellipse((x-r, y-r, x+r, y+r), BLOOD, COPPER, 2)
    p.ellipse((x-r+1, y-r+1, x+r-2, y+r-2), ROSE)
    p.ellipse((x-r+4, y-r, x+r, y+r-5), NIGHT)
    p.arc((x-r, y-r, x+r, y+r), 64, 224, GOLD, 2)
    p.arc((x-r, y-r, x+r, y+r), 128, 195, SUN)
    p.arc((x-r, y-r, x+r, y+r), 255, 335, COPPER)
    p.arc((x-r+1, y-r+1, x+r-1, y+r-1), 269, 304, GOLD)


def howl(p, f):
    # 每枚月影占据环形判定的一段，声波沿切线向两侧展开。
    span = [11, 18, 24, 31, 36, 40, 42, 43][f]
    for j in range(3):
        a = max(5, span-9*j)
        v = 43+j*6
        path = [(48+i, round(v+7*(i/a)**2)) for i in range(-a, a+1)]
        p.line(path, BLUE, 5)
        p.line(path, VIOLET if j != 1 else BLOOD, 3)
        p.line(path, SILVER if j != 1 else PINK)
        for u in (-a, a):
            star(p, 48+u, v+7, 2, GOLD)
    r = [7, 10, 14, 16, 14, 11, 8, 6][f]
    moon(p, 48, 48, r)
    for i in range(5):
        a = i*tau/5+f*.38
        u = round(48+cos(a)*(r+7))
        v = round(48+sin(a)*(r+7))
        star(p, u, v, 1+i%2, LILAC)
    if f in (2, 3, 4):
        for i in range(3):
            angle = 120*i + 20*f
            box = (46-r, 46-r, 50+r, 50+r)
            p.arc(box, angle, angle+45, VIOLET, 2)
            p.arc(box, angle+12, angle+35, LILAC)
    star(p, 48+r//3, 47-r//3, max(2, r//3), PINK)


def hunt(p, f):
    # 两段在游戏里交叉。双刃合拢后留下菱形猎印。
    r = [12, 20, 30, 40, 39, 34, 23, 14][f]
    for d in (-1, 1):
        for h in (-1, 1):
            p.line([(48+u*d, 48+round(h*(3+cos(u*.4-f))))
                    for u in range(43)], PURPLE, 3)
            for i in range(4):
                u = 48+d*(8+((i*9-f*4)%32))
                p.line([(u, 48), (u+3*d, 48+h*6), (u, 48+h*9)], LILAC, 2)
        p.line((48, 48, 48+41*d, 48), ROSE, 2)
        u = 48+d*r
        p.polygon([(u, 35), (u+d*3, 48), (u, 61), (u-d*3, 53),
                   (u-d*9, 48), (u-d*3, 43)], COPPER, GOLD)
        p.polygon([(u, 38), (u+d, 48), (u, 58), (u-d*5, 48)], BLOOD)
        p.line((u, 41, u, 54), SUN)
        star(p, u-d*7, 48, 3, PINK)
    for n, color in [(10, INK), (8, GOLD), (6, BLOOD), (4, NIGHT)]:
        p.polygon([(48-n, 48), (48, 48-n), (48+n, 48), (48, 48+n)], color)
    star(p, 48, 48, 3, SUN)


def eruption(p, f):
    h = [13, 36, 54, 60, 49, 28, 9, 1][f]
    y = 68-h
    r = [11, 19, 24, 26, 28, 29, 28, 25][f]
    p.ellipse((32-r, 62, 32+r, 74), "#2d154478", PURPLE, 2)
    p.arc((32-r, 62, 32+r, 74), 22, 164, LILAC)
    if f < 7:
        # 月蚀喷涌从兽爪裂缝向上窜出，锯齿外焰逐层散开。
        for j in (-2, 2, -1, 1, 0):
            d = -1 if j < 0 else 1
            x = 32+j*6
            u = x+j*3
            height = round(h*(1-abs(j)*.23))
            top = 67-height
            for w, color in [(10, NIGHT), (7, PURPLE), (5, VIOLET), (2, LILAC)]:
                p.polygon([(x-w*d, 68), (x, 68-height//3), (u-w*d, top+height//3),
                           (u+2*d, top), (u+d, top+height//4), (x+(w+5)*d, 68-height//2),
                           (x+(w+2)*d, 68-height//3), (x+w*d, 68)], color)
            p.line([(u, top+1), (u-4*d, top+height//4), (u-3*d, top+height//3)], WHITE)
        if h > 18:
            p.line((32, 67, 32, y), BLOOD, 4)
            p.line((32, 67, 32, y), PINK, 2)
            for d in (-1, 1):
                p.line([(32, 67), (32+d*8, y+19), (32+d*9, y+6)], GOLD, 2)
                p.polygon([(32+d*9, 65), (32+d*24, y+14), (32+d*21, y+27),
                           (32+d*26, y+23)], COPPER)
                p.line([(32+d*9, 65), (32+d*24, y+14), (32+d*21, y+27)], SUN, 2)
                p.line((32+d*10, 65, 32+d*26, y+23), ROSE)
                p.line((32+d*8, 68, 32+d*25, 58), LILAC, 2)
            moon(p, 32, y+10, 9)
            star(p, 35, y+7, 3, SUN)
            p.line((15, 68, 48, 68), VIOLET, 2)
            p.line((23, 68, 42, 68), LILAC)
            star(p, 32, 68, 5, GOLD)
    rng = Random(809)
    for i in range(26):
        t = f/7+rng.uniform(-.25, .15)
        if 0 < t < 1:
            d = 1 if i%2 else -1
            u = round(32+d*(8+rng.uniform(10, 20)*t))
            v = round(67-rng.uniform(19, 54)*4*t*(1-t))
            p.line((u, v, u-d, v+round(5-10*t)), GOLD if i%3 else VIOLET, 2)
            if i%4 == 0:
                star(p, u, v, 2, LILAC)


def seal():
    art = Sprite(32, 32)
    p = ImageDraw.Draw(art._img())
    moon(p, 15, 15, 13)
    for d in (-1, 1):
        u = 16+d*8
        p.polygon([(16, 13), (u, 5), (u-d, 16), (u+d, 19), (16, 26)], NIGHT)
        p.line([(16, 13), (u, 5), (u-d, 16), (u+d, 19), (16, 26)], SILVER)
        p.line((16+6*d, 14, 16+2*d, 17), ROSE, 2)
        p.point((16+3*d, 16), WHITE)
        p.line((16+3*d, 23, 16+d, 20), GOLD)
    star(p, 16, 11, 2, SUN)
    return art.composite()



def sheet(draw, size):
    atlas = Image.new("RGBA", (size[0]*8, size[1]))
    for f in range(8):
        art = Image.new("RGBA", size)
        draw(ImageDraw.Draw(art), f)
        left, top, right, bottom = art.getbbox()
        assert left > 0 and top > 0 and right < size[0] and bottom < size[1], (draw, f)
        glow = Image.new("RGBA", size, VIOLET)
        mask = art.getchannel("A").filter(ImageFilter.GaussianBlur(2.5))
        glow.putalpha(mask.point(lambda a: a*.52 if a > 10 else 0))
        ImageDraw.Draw(glow).rectangle((0, 0, size[0]-1, size[1]-1), outline=0, width=2)
        frame = Image.alpha_composite(glow, art)
        fade = [.84, 1, 1, 1, 1, .84, .52, .22][f]
        frame.putalpha(frame.getchannel("A").point(lambda a: round(a*fade)))
        atlas.paste(frame, (f*size[0], 0))
    return atlas


MOVES = {"claw": claw, "pounce": pounce, "pack": wolf, "howl": howl, "hunt": hunt}


if __name__ == "__main__":
    for name, move in MOVES.items():
        sheet(move, (96, 96)).save(OUT/"fudi-pixelfx"/f"H08-{name}.png")
    sheet(eruption, (64, 80)).save(OUT/"boss-areas/H08.png")
    seal().save(OUT/"boss-areas/H08-sigil.png")
