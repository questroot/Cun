"""福地套装背饰。每帧 160×160，脚点 (80, 140)，覆潮、蚀月、追归、烽炉、镜潮各六帧。"""
from math import cos, sin, tau
from pathlib import Path
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/characters/hero/regalia.png"
INK = "#100e21"
GOLD = ("#492131", "#995030", "#d98332", "#ffbf51", "#ffe49a", "#fffae0")
SEA = ("#111b40", "#113460", "#11597a", "#008e95", "#17cdb1", "#87ffda", "#e0fffa")
MOON = ("#19112d", "#2f1a48", "#4e246f", "#8035c1", "#be5bf3", "#f0a7ff", "#ffdefe")
FUR = ("#272043", "#473d69", "#6b65a1", "#9d99d3", "#cacbf0", "#faf9ff")


JADE = ("#14222b", "#213e3d", "#365955", "#528475", "#79b295", "#a8d8b5", "#ebf5d8")
IRON = ("#1b1520", "#33252c", "#4e4343", "#746261", "#a2917c", "#d6bd9e")
EMBER = ("#471723", "#8b2127", "#df391e", "#ff7e21", "#ffca56", "#fff3ad")
ICE = ("#152944", "#29466b", "#467faf", "#76bee0", "#a2e4fb", "#dcf9ff", "#ffffff")


def jewel(p, x, y, w, h, colors):
    for size, color in [(2, INK), (1, GOLD[2]), (0, colors[1])]:
        a, b = w+size, h+size
        p.polygon([(x, y-b), (x+a, y), (x, y+b), (x-a, y)], color)
    p.line([(x-w-1, y), (x, y-h-1), (x+w+1, y)], GOLD[4])
    p.polygon([(x, y-h+1), (x+w-1, y), (x, y+h-1), (x-w+1, y)], colors[3])
    p.polygon([(x, y-h+1), (x+w-1, y), (x, y+2), (x-1, y)], colors[5])
    p.line((x, y-2, x+1, y), GOLD[5])


def shine(p, x, y, tint):
    p.line((x-2, y, x+2, y), tint)
    p.line((x, y-3, x, y+3), tint)
    p.point((x, y), GOLD[5])


def silk(p, phase, upper):
    # 饰带沿长度改变横向相位，根部固定；卷起的背面露出青色内衬。
    n = 57 if upper else 66
    for i in range(n):
        t = i/(n-1)
        y = 61+i if not upper else 53+i
        a = 5 if upper else 0
        drift = sin(phase-4*t+.4*a)
        x = round(25+a+(29 if upper else 23)*sin(2.4*t+.4*a/5)+t*(9*drift+1))
        w = round((4+sin(8*t+.6)*2)*(1-t**5))
        fold = cos(t*7+.5*sin(phase)+a)
        p.line((x-w-1, y, x+w+1, y), INK)
        p.line((x-w, y, x+w, y), SEA[2 if fold > 0 else 1])
        p.line((x-w, y, x+w//2, y), SEA[3 if fold > 0 else 2])
        p.point((x-w, y), SEA[5 if fold > .4 else 4])
        p.point((x+w, y), GOLD[3 if fold > 0 else 2])
        if w >= 3:
            p.point((x+w-1, y), GOLD[1])
            p.point((x-w+1, y), SEA[4])
        if i in ((18, 19, 39, 40) if upper else (22, 23, 48, 49)):
            p.line((x-w, y, x+w, y), GOLD[3+i%2])
        if i%14 == 6:
            p.point((x-1, y), SEA[6])
        if w > 2:
            p.point((x+w-2, y), SEA[2 if fold > 0 else 0])


def tide(p, phase):
    silk(p, phase, False)
    silk(p, phase, True)
    # 三面鳍骨向外生长，金色骨棱衔住两层贝甲。
    k = round(2*sin(phase))
    u = round(2*cos(phase))
    points = [(36, 24+k), (53, 31+u), (63, 43+k), (61, 61+u)]
    for i in range(3):
        a, b = points[i]
        c, d = points[i+1]
        p.polygon([(21, 67), (a, b), (a+1, b+9), (c-9, d+3), (c, d),
                   (49, 67), (38, 73)], SEA[1])
        p.polygon([(30, 61), (a, b), (a+1, b+10), (c-8, d+5),
                   (c, d), (43, 61)], SEA[2])
        for j in range(1, 5):
            x = a + round((c-a)*j/5)
            y = b + round((d-b)*j/5)+6
            p.line((x, y, 32, 63), SEA[3 if j%2 else 4])
            p.line((x, y, x-3, y+5), SEA[4])
        p.line([(a, b), (a+1, b+9), (c-9, d+3), (c, d)], SEA[5])
    for i, (x, y) in enumerate(points):
        h = 3+i
        p.polygon([(19, 59), (x-h, y+10), (x, y), (x-1, y+11),
                   (43, 66), (27, 68)], SEA[1])
        p.line([(25, 62), (x-4, y+10), (x, y)], GOLD[1], 3)
        p.line([(26, 60), (x-4, y+10), (x, y)], GOLD[3])
        p.line([(x-4, y+9), (x, y)], GOLD[5])
        p.line([(35, 61), (x-2, y+11), (x, y)], SEA[4])
    for j in (2, 1, 0):
        x, y = 44+4*j, 59+7*j
        p.polygon([(12, 56), (x-4, y-8), (x+4, y-5), (x+9, y+4),
                   (x, y+3), (x-7, y+7), (17, 71)], INK)
        p.polygon([(14, 56), (x-4, y-7), (x+3, y-4), (x+7, y+3),
                   (x, y+1), (x-7, y+5), (16, 68)], SEA[2])
        p.line([(18, 57), (x-4, y-7), (x+3, y-4), (x+7, y+3)], GOLD[3], 2)
        p.line([(x-3, y-7), (x+3, y-4), (x+6, y+1)], GOLD[5])
        p.line([(18, 63), (x-6, y-4), (x+2, y-2)], SEA[4], 2)
        p.line([(x-12, y+3), (x-4, y-1), (x+5, y+2)], SEA[0], 2)
        p.line((x-2, y+1, x-7, y+4), GOLD[2])
    p.polygon([(28, 47), (38, 43), (49, 47), (56, 54), (50, 54),
               (46, 61), (43, 70), (31, 60)], GOLD[1], INK)
    p.polygon([(31, 48), (38, 45), (47, 48), (52, 52), (48, 52),
               (42, 66), (34, 58)], SEA[1], GOLD[3])
    p.line([(26, 48), (35, 44), (41, 45), (47, 49)], GOLD[5])
    p.line([(54, 40), (45, 46), (44, 41), (39, 38)], GOLD[3])
    p.line([(52, 40), (45, 44), (44, 42)], GOLD[5])
    for i in range(3):
        a, b = 29+i*5, 61+i*6
        p.line([(a, b), (a+6, b-2), (a+11, b+2), (a+14, b+1)], GOLD[1], 3)
        p.line([(a, b), (a+6, b-2), (a+11, b+2), (a+14, b+1)], GOLD[4])
        p.point((a+5, b-2), GOLD[5])
        p.line((a+6, b, a+9, b+2), SEA[5])
    jewel(p, 39, 55, 5, 8, SEA)
    jewel(p, 51, 58, 2, 3, SEA)
    for j, (x, y) in enumerate(points[1:]):
        p.line([(x, y), (x-3, y+5), (x-8, y+8)], GOLD[3], 2)
        p.line([(x, y), (x-3, y+4), (x-8, y+7)], GOLD[5])
        shine(p, x-4, y+6, SEA[5])
    for i, (x, y) in enumerate([(66, 63), (44, 83), (57, 115), (68, 94)]):
        a = x+round(2*sin(phase+i))
        b = y+round(4*cos(phase+i))
        p.ellipse((a-2, b-2, a+2, b+3), SEA[2], SEA[4])
        p.line((a, b-5, a-2, b-1), SEA[5])
        p.line((a-1, b+1, a, b+2), SEA[3])
        p.point((a, b-1), SEA[6])
        if cos(phase+i) > .35:
            shine(p, a+2, b-2, SEA[5])


def blade(p, x, y, turn):
    p.polygon([(x+turn, y-16), (x+4, y-5), (x+3, y+4), (x-3, y+12),
               (x-1, y+4), (x-4, y+6), (x-2, y-4)], FUR[1], INK)
    p.polygon([(x+turn, y-14), (x+3, y-5), (x+2, y+4), (x-2, y+9),
               (x+1, y), (x-1, y-4)], FUR[3])
    p.line([(x+turn, y-15), (x+3, y-5), (x+2, y+3), (x-2, y+9)], FUR[5])
    p.line([(x+turn, y-11), (x, y+2), (x-2, y+6)], MOON[3])
    p.line((x-1, y-5, x-3, y+4), MOON[5])
    p.line([(x-5, y-1), (x, y+5), (x+5, y-2)], GOLD[3])
    p.point((x, y+4), GOLD[5])
    p.line((x-2, y+10, x-3, y+14), MOON[4])
    p.point((x-4, y+16), MOON[5])
    jewel(p, x, y+1, 1, 2, MOON)


def moon(p, phase):
    # 披风向内收褶，裂开的下摆错拍飘动。
    for j in (2, 1, 0):
        y = 123-j*8+round(3*cos(phase+j))
        x = 42+j*7+round(4*sin(phase-j))
        mid = x-(5+j*2)
        p.polygon([(16, 51), (36, 55), (mid, 79), (x+2, y-19), (x, y),
                   (x-5, y-9), (x-12, y-4), (x-24, y-25), (20, 74)], MOON[0])
        p.polygon([(26, 58), (36, 56), (mid, 80), (x, y-18), (x-1, y-5),
                   (x-7, y-12), (x-12, y-9), (x-19, y-32)], MOON[1])
        p.polygon([(32, 59), (mid, 80), (x-2, y-11), (x-9, y-22)], MOON[2])
        p.line([(36, 57), (mid, 79), (x+1, y-19), (x, y-3)], MOON[4])
        p.line([(mid, 82), (x-3, y-14), (x-9, y-23)], MOON[3], 2)
        p.line([(x-1, y-4), (x-5, y-10), (x-10, y-6)], FUR[3])
        p.line([(x-2, y-8), (x-6, y-15), (x-10, y-11)], GOLD[2])
        p.line((x-4, y-11, x-5, y-14), GOLD[4])
        shine(p, x-8, y-24, MOON[4])
        p.line((x-7, y-29, x-9, y-33), MOON[3])
        p.line((x-9, y-25, x-11, y-26), MOON[4])
        p.line((x-9, y-15, x-7, y-20), FUR[4])
        p.point((x-6, y-20), MOON[5])
    # 层叠银鬃，毛尖留出深色间隙和破边。
    for j, (u, v) in enumerate([(39, 31), (50, 36), (59, 44), (62, 53),
                                 (60, 66), (56, 77), (49, 86)]):
        v += round(1.5*sin(phase+j*.64))
        p.polygon([(17, 56), (u-9, v+2), (u, v), (u-4, v+7), (u+1, v+6),
                   (u-7, v+13), (u-6, v+16), (u-17, v+12), (28, 69)], FUR[0])
        p.polygon([(20, 57), (u-7, v+3), (u, v), (u-6, v+9), (u-1, v+7),
                   (u-10, v+14), (u-16, v+10), (29, 64)], FUR[2])
        p.polygon([(u-17, v+6), (u, v), (u-8, v+8), (u-3, v+8),
                   (u-9, v+12)], FUR[4])
        p.line([(u, v), (u-9, v+4), (u-15, v+4)], FUR[5])
        p.line((u-3, v+7, u-8, v+11), FUR[5])
        p.line((u-3, v+3, u-11, v+9), FUR[3])
        p.line((u-6, v+3, u-15, v+8), FUR[2])
        p.line((u-4, v+1, u-8, v+4), FUR[5])
        p.line((u-9, v+5, u-10, v+6), FUR[5])
        if j >= 5:
            p.line((u-7, v+5, u-10, v-1), FUR[1])
            p.line((u-8, v+6, u-12, v+3), FUR[3])
    # 星钢甲片包住紫晶，月牙向外。
    for j in (1, 0):
        x, y = 41+j*3, 58+j*9
        p.polygon([(15, 53), (x-4, y-12), (x+11, y-6), (x+9, y+5),
                   (x+12, y+9), (x-4, y+12), (18, y+5)], INK)
        p.polygon([(17, 54), (x-3, y-10), (x+9, y-6), (x+7, y+4),
                   (x+10, y+8), (x-4, y+10), (25, y+4)], FUR[2])
        p.polygon([(19, 55), (x-4, y-7), (x+5, y-4), (x+7, y+7),
                   (x-8, y+8)], MOON[1])
        p.line([(20, 53), (x-4, y-12), (x+10, y-6), (x+8, y+4)], FUR[4], 2)
        p.line([(x-4, y-11), (x+6, y-7)], FUR[5])
        p.line([(x-2, y-8), (x+6, y-5), (x+6, y+6)], MOON[4])
        p.line([(x+8, y+7), (x-8, y+9)], GOLD[3])
    for j in range(3):
        x, y = 25+j*6, 54+j*8
        p.line([(x, y), (x+7, y-6), (x+10, y-5)], FUR[3])
        p.line([(x, y+2), (x+7, y-4), (x+10, y-3)], FUR[1])
        p.line([(x+9, y), (x+14, y+2), (x+18, y+1)], FUR[4])
        p.line([(x+9, y+1), (x+14, y+4), (x+18, y+3)], FUR[1])
        p.point((x+14, y+3), GOLD[4])
    p.arc((33, 47, 53, 66), 275, 90, GOLD[3], 3)
    p.arc((33, 47, 53, 66), 278, 15, GOLD[5])
    p.arc((34, 48, 51, 65), 345, 88, GOLD[1])
    jewel(p, 40, 57, 5, 7, MOON)
    shine(p, 50, 51, GOLD[4])
    for i in range(3):
        x = 43+5*i
        y = 39+i*3
        p.line((x-6, y-2, x+3, y+3), FUR[3], 2)
        p.line((x-5, y-1, x+2, y+2), FUR[5])
    for j, (x, y) in enumerate([(55, 27), (68, 60), (66, 101)]):
        a = x+round(2*sin(phase+j))
        b = y+round(4*cos(phase+j))
        blade(p, a, b, (-3, -4, -6)[j])
        if j == 1:
            shine(p, a, b, MOON[5])


def homeward(p, phase):
    # 追归的短斗篷，披肩下露出皮带和两道青色衣褶。
    hem = 98+round(3*cos(phase))
    width = 36+round(3*sin(phase))
    p.polygon([(0, 56), (22, 54), (width, hem-4), (width-8, hem-6),
               (22, hem+5), (14, hem), (0, 101)], JADE[0])
    p.polygon([(0, 56), (21, 57), (width-2, hem-7), (width-9, hem-8),
               (22, hem+2), (12, hem-4), (0, 99)], JADE[1])
    p.polygon([(15, 58), (width-3, hem-7), (width-10, hem-13), (23, hem-6)], JADE[2])
    p.line([(18, 61), (width-7, hem-10), (width-14, hem-19)], JADE[3])
    p.line([(13, 73), (19, hem-5), (21, hem-3), (width-10, hem-15)], JADE[0], 2)
    p.line([(width, hem-4), (width-8, hem-6), (22, hem+5), (8, hem)], GOLD[1])
    p.line([(width-3, hem-6), (width-8, hem-8), (22, hem+3), (13, hem)], GOLD[3])
    for j in (8, 17, 26):
        p.line([(10, 61), (j, hem-19), (j-1, hem-8)], JADE[0], 2)
        p.line([(12, 63), (j+1, hem-19), (j+2, hem-8)], JADE[2])
    p.line([(15, hem-6), (22, hem-2), (width-8, hem-11)], JADE[4])
    # 短巾系在肩扣上，布尾比布根晚半拍抬起。
    x = 39+round(4*cos(phase))
    y = 84+round(5*sin(phase))
    p.polygon([(27, 57), (x, 68), (x+2, y), (x-2, y-5),
               (x-6, y-4), (x-6, 70)], JADE[2], INK)
    p.line([(29, 60), (x-1, 69), (x+1, y-3)], JADE[5])
    p.line([(x-3, 70), (x-4, y-6)], JADE[3], 2)
    p.line([(x-5, y-8), (x+1, y-7)], GOLD[3])
    for i in range(31):
        t = i/30
        x = 23+i
        y = 56+round(17*t+5*t*sin(phase-5*t))
        w = 4 if i < 26 else 2
        p.line((x, y-w, x, y+w), JADE[0])
        p.line((x, y-w+1, x, y+w-2), JADE[2])
        p.line((x, y-w+1, x, y), JADE[3])
        p.point((x, y-w), JADE[5])
        if 19 <= i <= 22:
            p.line((x, y-w, x, y+w-1), GOLD[1+i%3])
        if i > 25:
            p.line((x, y+2, x, y+5), JADE[2])
            p.point((x, y+5), JADE[4])
    p.polygon([(6, 57), (12, 47), (24, 46), (35, 52), (37, 63),
               (29, 73), (14, 67)], JADE[1], INK)
    p.polygon([(9, 55), (12, 48), (24, 47), (30, 50), (21, 58)], JADE[3])
    p.line([(11, 51), (16, 48), (24, 48), (31, 52)], JADE[5])
    p.line([(11, 55), (21, 60), (28, 52)], GOLD[0], 5)
    p.line([(10, 54), (21, 59), (28, 51)], GOLD[2])
    # 肩盾与上衣图标使用相同的青钢底、铜钉和折角包边。
    p.polygon([(22, 54), (30, 51), (36, 55), (37, 64),
               (29, 73), (21, 65)], GOLD[1], INK)
    p.polygon([(23, 55), (30, 52), (35, 56), (35, 63),
               (29, 70), (23, 64)], JADE[1], GOLD[3])
    p.polygon([(24, 56), (29, 54), (34, 56), (29, 67)], JADE[3])
    p.line([(24, 57), (29, 54), (33, 56)], JADE[6])
    for x, y in [(25, 59), (29, 55), (33, 59), (29, 67)]:
        p.line((x, y, x, y+1), GOLD[1])
        p.point((x, y), GOLD[4])
    p.line([(26, 60), (29, 63), (33, 57)], JADE[5], 2)
    p.line([(24, 51), (27, 48), (21, 47)], GOLD[2], 2)
    p.point((25, 49), GOLD[5])


def furnace(p, phase):
    # 炉火内焰的顶端滞后，外焰只在最高点分叉。
    for i, (x, y, h) in enumerate([(27, 51, 13), (35, 54, 22), (46, 59, 17), (52, 68, 12)]):
        k = phase+i*1.8
        height = h+round(4*sin(k))
        bend = round(3*cos(k))
        for size, c in [(7, 1), (5, 2), (3, 3), (2, 4)]:
            top = y-height+2*c
            p.polygon([(x-size, y+3), (x-size+2, top+4),
                       (x+bend-3, top+6), (x+bend, top),
                       (x+size-2, top+7), (x+size+2, top+3),
                       (x+size, y+4)], EMBER[c])
        p.line([(x-3, y-2), (x+bend, y-height+7), (x-1, y-6)], EMBER[5], 2)
        if cos(k) > .3:
            p.line((x+6, y-height//2, x+7, y-height+2), EMBER[2], 2)
            p.point((x+7, y-height+2), EMBER[4])
        if sin(k) > .2:
            p.line((x+bend+3, y-height-1, x+bend+4, y-height-4), EMBER[3])
            p.point((x+bend+4, y-height-3), EMBER[5])
    # 玄铁裙甲和相互压叠的重肩板。
    for j in (3, 2, 1, 0):
        x = 35+round(2*sin(phase)*j/3)
        y = 67+10*j
        p.polygon([(0, y), (x-6, y-5), (x+6, y+2), (x+4, y+12),
                   (x-9, y+18), (10, y+12), (0, y+10)], IRON[0], INK)
        p.polygon([(5, y), (x-4, y-3), (x+4, y+3), (x+2, y+9),
                   (x-8, y+14), (x-20, y+9)], IRON[1])
        p.polygon([(x-11, y), (x+4, y+3), (x, y+8), (x-9, y+11)], IRON[2])
        p.line([(x+4, y+3), (x+3, y+11), (x-8, y+16), (x-18, y+11)], GOLD[1], 2)
        p.line([(x, y+10), (x-7, y+13), (x-14, y+9)], EMBER[2])
        p.line((x-3, y+10, x-6, y+11), EMBER[4])
        p.line((x-6, y+5, x-5, y+7), IRON[4])
        p.line([(x-11, y+8), (x-4, y+3), (x+2, y+4)], IRON[3])
        p.line((x+3, y+6, x, y+8), IRON[4])
    for j in (2, 1, 0):
        x, y = 36+j*4, 52+j*9
        p.polygon([(10, y), (x-9, y-8), (x+5, y-4), (x+14, y+10),
                   (x+7, y+9), (x+1, y+15), (x-17, y+11)], IRON[1], INK)
        p.polygon([(x-15, y+5), (x-8, y-7), (x+4, y-3), (x+11, y+8),
                   (x, y+4), (x-5, y+8)], IRON[2])
        p.polygon([(x-10, y-3), (x+1, y-2), (x+7, y+3), (x, y+1)], IRON[3])
        p.line([(x-17, y-2), (x-9, y-7), (x+5, y-3), (x+12, y+8)], GOLD[1], 2)
        p.line([(x-8, y-7), (x+4, y-4), (x+11, y+5)], EMBER[3])
        p.line([(x+10, y+8), (x+1, y+6), (x-6, y+11), (x-11, y+8)], IRON[0], 2)
        p.line([(x+8, y+9), (x+1, y+7), (x-6, y+12)], EMBER[2])
        p.line((x, y+7, x-4, y+10), EMBER[4 if sin(phase+j) > 0 else 3])
        p.line([(x+11, y+8), (x+3, y+4), (x-2, y+5)], IRON[3])
        p.line([(x+9, y+6), (x+4, y+4), (x+1, y+4)], IRON[4])
        p.line([(x-5, y+8), (x-4, y+2), (x, y-1)], IRON[0])
        p.line([(x-3, y+7), (x-1, y+3)], EMBER[2])
        for u, v in [(x+3, y), (x-8, y-2), (x+2, y+10)]:
            p.ellipse((u-1, v-1, u+1, v+1), GOLD[1], INK)
            p.point((u, v-1), GOLD[4])
    jewel(p, 36, 56, 4, 6, EMBER)


def mirror(p, phase):
    # 外袍从两侧垂下，雪白外衬与冰蓝褶缝分开。
    x = 38+round(3*sin(phase))
    y = 119+round(2*cos(phase))
    p.polygon([(0, 54), (23, 52), (x+5, y-11), (x-5, y-6),
               (x-7, y+2), (16, y-3), (0, y-10)], ICE[1], INK)
    p.polygon([(13, 57), (23, 55), (x+3, y-12), (x-8, y-5),
               (x-8, y), (12, y-7)], ICE[3])
    p.polygon([(22, 57), (x+2, y-13), (x-4, y-12)], ICE[5])
    p.polygon([(21, 70), (x-6, y-18), (x-9, y-6), (x-16, y-15)], ICE[4])
    p.line([(14, 69), (x-10, y-5), (x+3, y-13)], ICE[6], 2)
    p.line([(x-14, y-13), (x-8, y-9), (x, y-17)], ICE[2])
    p.line([(15, 67), (x-16, y-7), (x-10, y-14), (x-8, y-25)], ICE[4], 2)
    p.line([(18, 72), (x-13, y-17), (x-9, y-25)], ICE[2])
    p.line([(x-10, y-8), (x-8, y-13), (x-6, y-9)], ICE[6])
    p.line((x-9, y-10, x, y-15), ICE[2], 2)
    # 镜翼折射光沿晶棱逐片点亮。
    for i, (dx, dy) in enumerate([(36, 27), (54, 23), (65, 39), (61, 63), (61, 88), (48, 101)]):
        u = dx+round(sin(phase+i*.2)*2)
        v = dy+round(cos(phase+i*.2)*2)
        a, b = round((62-v)*.19), round((u-25)*.19)
        m, n = (u*2+26)//3, (v*2+63)//3
        p.polygon([(24, 63), (m-a, n-b), (u, v), (m+a, n+b)], ICE[1], INK)
        p.polygon([(29, 62), (m-a, n-b), (u, v), (m, n)], ICE[4])
        p.polygon([(m, n), (u, v), (m+a, n+b)], ICE[3])
        p.line([(m-a, n-b), (u, v), (m+a, n+b)], ICE[5])
        p.line((m, n, u, v), ICE[6])
        p.line((m-a, n-b, m+a, n+b), ICE[2])
        p.line((m+1, n, 30, 63), ICE[3])
        p.line((m+1, n+1, u-2, v+1), ICE[5])
        p.line((m+a, n+b, (m+u)//2, (n+v)//2), ICE[2])
        p.line((m, n, m-a, n-b), ICE[6])
        p.point((m+1, n+1), ICE[6])
        if i%2 == 0:
            shine(p, m-a+1, n-b+2, ICE[5])
        if cos(phase-i*tau/6) > .80:
            shine(p, u-1, v, ICE[6])
    # 六边镜盾中间留出一道随角度掠过的高光。
    for n, shade in [(0, ICE[0]), (2, ICE[4]), (3, ICE[2]), (5, ICE[0]), (7, ICE[3])]:
        p.polygon([(37, 42+n), (52-n, 51+n), (50-n, 69-n),
                   (37, 82-n), (23+n, 69-n), (22+n, 51+n)], shade)
    p.line([(24, 51), (37, 44), (50, 52)], ICE[6], 2)
    p.line([(24, 64), (26, 69), (37, 79), (48, 69), (50, 54)], ICE[5])
    p.polygon([(30, 58), (37, 50), (44, 58), (42, 64), (31, 68)], ICE[2])
    p.line((30, 63, 42, 54), ICE[6], 2)
    p.line((34, 68, 42, 62), ICE[5])
    p.line([(47, 60), (46, 68), (37, 76)], ICE[6])
    shine(p, 40+round(6*sin(phase)), 55-round(4*sin(phase)), ICE[6])
    jewel(p, 37, 77, 3, 5, ICE)
    for x, y in ((26, 54), (48, 54), (46, 69)):
        p.ellipse((x-1, y-1, x+1, y+1), GOLD[2], ICE[0])
        p.point((x, y-1), GOLD[5])


SETS = {tide: SEA, moon: MOON, homeward: JADE, furnace: IRON, mirror: ICE}


def regalia(draw, frame):
    sprite = Sprite(160, 160)
    for side in (-1, 1):
        half = Image.new("RGBA", (80, 160))
        p = ImageDraw.Draw(half)
        cloth = SETS[draw]
        p.polygon([(0, 52), (27, 52), (36, 74), (24, 70), (17, 73), (0, 64)], cloth[1])
        p.line([(0, 52), (9, 52), (15, 53), (27, 52), (36, 74)], GOLD[2], 2)
        p.line([(0, 56), (22, 55), (32, 66)], cloth[3], 2)
        p.line([(0, 60), (9, 61), (19, 66), (18, 58)], cloth[0], 2)
        draw(p, tau*frame/6+side*.45)
        if side < 0:
            half = half.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        sprite._img().paste(half, (0 if side < 0 else 80, 0))
    sprite.outline(INK)
    return sprite.composite()


if __name__ == "__main__":
    atlas = Image.new("RGBA", (960, 160*len(SETS)))
    for row, draw in enumerate(SETS):
        for f in range(6):
            sprite = regalia(draw, f)
            left, top, right, bottom = sprite.getbbox()
            assert min(left, top) > 0 and max(right, bottom) < 160
            atlas.paste(sprite, (f*160, row*160))
    atlas.save(OUT)
