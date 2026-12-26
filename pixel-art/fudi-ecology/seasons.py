"""福地风景。树木与小景分别画在 112 和 56 像素格上，统一烘焙成 224 格。"""
from pathlib import Path
from random import Random
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/fine/scenery"
KINDS = ("camphor", "pine", "charred_pine", "snow_pine", "reeds", "lotus", "shrub")
CELL = 224
SPRING, SUMMER, AUTUMN, WINTER = range(4)
INK = "#14222b"
BARK = ("#2e2130", "#502e35", "#854639", "#bb7041", "#eab059", "#ffe79e")
CHAR = ("#1e1a2c", "#35283c", "#534256", "#965039", "#f27b2f", "#ffe08b")
LEAF = ("#123039", "#165144", "#27704c", "#64a348", "#accd58", "#e5ec89")
JADE = ("#10293a", "#134344", "#1a6c60", "#2f9762", "#7dc956", "#dbea82")
FALL = ("#3a2035", "#772538", "#b53e2d", "#ea6825", "#ffa63a", "#ffe582")
STRAW = ("#392332", "#754234", "#a55a2e", "#d68d39", "#f2bb56", "#fff0a8")
PINE = ("#132839", "#16404b", "#226056", "#42885b", "#85b654", "#d5e376")
SAGE = ("#14253b", "#16405a", "#196160", "#488967", "#87a44e", "#d4d671")
ICE = ("#182438", "#20435a", "#366b73", "#539184", "#8dbd92", "#dbeab1")
SNOW = ("#32456b", "#5c7ca5", "#78adcb", "#afe1ea", "#e0f6ec", "#fff9d7")
PINK = ("#672145", "#ae3353", "#eb5265", "#ff9e8a", "#ffd7ae", "#fff9da")


def branch(s, path, bark, snow=False):
    """每个控制点给出中心和半径，树皮亮边沿左侧转过横枝。"""
    for inset in range(5):
        for (x, y, r), (u, v, w) in zip(path, path[1:]):
            n = max(abs(x-u), abs(y-v))
            for i in range(n+1):
                a = x + round((u-x)*i/n)
                b = y + round((v-y)*i/n)
                t = r + round((w-r)*i/n)
                if inset == 0:
                    s.circle(a, b, t, bark[0], True)
                elif inset == 1 and t:
                    s.circle(a, b, t-1, bark[1], True)
                elif inset == 2 and t > 1:
                    s.circle(a-1, b-1, t-2, bark[2], True)
                elif inset == 3 and t:
                    if abs(x-u) < abs(y-v):
                        s.line(a-t+1, b, a-t+1+t//3, b, bark[3])
                        if t > 4:
                            s.px(a-t+1, b, bark[4])
                            s.line(a-1, b, a, b, bark[1])
                            s.px(a+1, b, bark[3])
                    else:
                        s.line(a, b-t+1, a, b-t+1+t//3, bark[3])
                elif inset == 4 and snow and abs(x-u) > abs(y-v) and i < n-1:
                    s.line(a, b-t-2, a, b-t, SNOW[2])
                    s.line(a, b-t-2, a, b-t-1, SNOW[4])
                    if i < n//2:
                        s.px(a, b-t-2, SNOW[5])


def flower(s, x, y, big):
    if big:
        for u, v in [(0, -2), (-2, -1), (2, -1), (1, 2), (-1, 2)]:
            s.circle(x+u, y+v, 1, PINK[1], True)
            s.rect(x+u-1, y+v-1, x+u, y+v, PINK[3])
            s.px(x+u-1, y+v-1, PINK[5])
    s.circle(x, y, 1, PINK[2], True)
    s.px(x, y-1, PINK[4])
    s.px(x-1, y, PINK[5])
    s.px(x, y, STRAW[5])


def crown(s, x, y, width, height, leaves, needles, snow):
    """叶片成簇。背光暗面连成大块，顶部留出几束完整的暖边。"""
    rng = Random(31*x + y)
    for dx in range(-width+4, width-2, 4):
        arch = round(height * (1 - (dx / width)**2))
        h = y - arch + rng.randrange(-2, 2)
        bottom = y + arch//2 + rng.randrange(1, 5)
        s.rect(x+dx-3, h, x+dx+3, bottom-2, leaves[0])
        s.circle(x+dx, bottom-2, 3, leaves[0], True)
        if needles:
            s.line(x+dx+1, bottom-3, x+dx-3, bottom+2, leaves[0])
            s.line(x+dx+2, bottom-3, x+dx+4, bottom, leaves[0])
    for dy in (5, 2, -1):
        for dx in range(width-4, -width+1, -4):
            u = x + dx
            v = y - round(height * (1 - (dx / width)**2)) + dy + rng.randint(-2, 2)
            mid = 3 - dy//3 - int(dx > width//3) - int(dx > width*0.7)
            mid = max(1, mid)
            paint = SNOW if snow and dy < 0 else leaves
            if paint == SNOW:
                mid = 4 - int(dx > 1)
            s.circle(u, v+2, 3, paint[mid-1], True)
            s.circle(u-1, v, 3, paint[mid], True)
            s.line(u-3, v+1, u-1, v-2, paint[mid+1])
            s.line(u-2, v-2, u, v-2, paint[mid+1])
            s.line(u+1, v+2, u+4, v+1, paint[mid-1])
            if needles and paint != SNOW:
                s.line(u, v, u-5, v+3, paint[mid])
                s.line(u, v-1, u-5, v+1, paint[mid+1])
                s.line(u-1, v, u+2, v-4, paint[mid])
                s.line(u-1, v+1, u, v-2, paint[mid+1])
            elif paint == SNOW:
                s.line(u+1, v-1, u+1, v+4, paint[mid])
                s.px(u+1, v+4, paint[2])
            else:
                s.line(u-2, v+1, u, v, paint[mid-1])
                s.line(u+1, v, u+3, v-2, paint[mid+1])
                s.px(u-1, v+3, paint[mid+1])


def tree(s, kind, season):
    broad = kind == "camphor"
    burnt = kind == "charred_pine"
    frost = season == WINTER
    bark = CHAR if burnt else BARK
    if broad:
        trunk = [(54, 94, 9), (60, 79, 7), (54, 65, 6), (48, 56, 5),
                 (46, 40, 4), (50, 25, 3), (39, 21, 2), (35, 11, 1), (25, 10, 0)]
        arms = [
            [(45, 44, 3), (28, 41, 2), (24, 30, 1), (11, 24, 1), (8, 15, 0)],
            [(31, 42, 2), (19, 48, 2), (10, 44, 1), (6, 50, 0)],
            [(17, 47, 1), (13, 56, 1), (18, 63, 0)],
            [(58, 73, 5), (69, 58, 4), (76, 44, 3), (92, 41, 2), (98, 30, 0)],
            [(70, 57, 2), (81, 60, 2), (93, 54, 1), (101, 58, 0)],
            [(75, 45, 2), (70, 26, 1), (82, 18, 0)],
            [(49, 27, 2), (60, 20, 2), (61, 11, 1), (69, 7, 0)],
            [(47, 31, 2), (35, 30, 1), (32, 21, 0)],
            [(36, 14, 1), (42, 8, 0), (41, 4, 0)],
        ]
        bunches = [(26, 32, 20, 12), (63, 27, 19, 12), (47, 18, 23, 10),
                   (47, 44, 15, 8), (17, 53, 14, 9), (30, 46, 18, 14),
                   (69, 50, 16, 9), (87, 43, 18, 12), (92, 60, 15, 10)]
        leaves = (LEAF, JADE, FALL, ICE)[season]
    elif burnt:
        trunk = [(54, 94, 8), (54, 75, 6), (59, 58, 5), (57, 42, 4),
                 (55, 32, 3), (58, 17, 2), (54, 7, 0)]
        arms = [
            [(58, 58, 3), (40, 61, 2), (23, 57, 1), (9, 62, 0)],
            [(56, 34, 2), (41, 29, 1), (21, 26, 0)],
            [(57, 48, 3), (37, 40, 2), (15, 40, 1)],
            [(57, 47, 2), (71, 43, 2), (81, 32, 1), (90, 28, 0)],
            [(73, 41, 1), (87, 39, 1), (99, 43, 0)],
            [(56, 70, 3), (74, 64, 2), (93, 71, 1), (104, 70, 0)],
            [(74, 64, 1), (80, 57, 1), (84, 49, 0)],
            [(56, 38, 2), (65, 26, 2), (63, 11, 0)],
            [(65, 26, 1), (77, 18, 1), (88, 20, 0)],
            [(55, 79, 2), (34, 77, 1), (23, 85, 0)],
        ]
        bunches = [(46, 18, 12, 7), (36, 29, 14, 6), (25, 43, 18, 6),
                   (18, 62, 14, 7), (31, 76, 12, 6), (72, 65, 14, 6)]
        leaves = (PINE, JADE, SAGE, ICE)[season]
    else:
        trunk = [(60, 95, 8), (66, 86, 7), (77, 76, 6), (72, 63, 6),
                 (59, 53, 5), (44, 45, 4), (42, 35, 3), (56, 25, 2), (52, 12, 0)]
        arms = [
            [(72, 63, 3), (83, 56, 3), (99, 55, 1)],
            [(69, 61, 3), (55, 62, 2), (45, 57, 2), (26, 62, 0)],
            [(45, 44, 3), (32, 38, 3), (24, 43, 2), (11, 42, 0)],
            [(45, 43, 2), (60, 35, 2), (73, 36, 2), (82, 32, 0)],
            [(55, 25, 2), (33, 26, 1), (20, 21, 0)],
        ]
        bunches = [(73, 33, 20, 8), (47, 17, 22, 9), (32, 25, 19, 7),
                   (24, 43, 17, 7), (34, 37, 14, 8), (85, 55, 21, 8),
                   (90, 61, 16, 6), (35, 65, 22, 8), (47, 59, 13, 6)]
        leaves = (LEAF, PINE, SAGE, ICE)[season]
    snow_pine = kind == "snow_pine"
    if snow_pine:
        bunches = [(62, 20, 15, 11), (40, 25, 19, 8), (21, 42, 16, 8),
                   (68, 35, 19, 9), (38, 42, 18, 10), (29, 51, 17, 7),
                   (85, 57, 18, 11), (47, 62, 17, 9)]
    winter = snow_pine or frost
    for arm in arms:
        branch(s, arm, bark, winter)
        if (frost and broad) or burnt:
            x, y, _ = arm[-2]
            d = 1 if x > 51 else -1
            if y < 15:
                continue
            s.contour([(x, y), (x+d, y-6), (x+6*d, y-10)], bark[1], False)
            s.line(x+d, y-6, x-d*2, y-11, bark[0])
    branch(s, trunk, bark, winter)
    x, y, _ = trunk[0]
    for dx, dy in [(-25, 1), (25, 5), (-20, 9), (12, 12), (-6, 13)]:
        branch(s, [(x, y-4, 5), (x+dx//2, y+dy//2, 3), (x+dx, y+dy, 0)], bark, winter)
    if burnt:
        for x, y in [(49, 78), (55, 65), (60, 59), (58, 43), (51, 90), (33, 59)]:
            s.contour([(x, y-5), (x+1, y-2), (x-1, y+1), (x, y+4)], CHAR[4], False)
            s.line(x, y, x+1, y-2, CHAR[5])
    if not burnt:
        for dx, dy in [(-19, 4), (-11, 8), (17, 7), (14, 3), (-12, 0)]:
            u, v = x+dx, y+dy
            cover = SNOW if winter else leaves
            s.ellipse(u-4, v-1, u+4, v+2, cover[0])
            s.ellipse(u-3, v-2, u+3, v, cover[2])
            s.line(u-3, v-1, u-1, v-3, cover[3])
            s.line(u, v-2, u+2, v-2, cover[4])
            s.px(u-2, v-3, cover[5])
        u, v = (56, 76) if broad else (70, 76)
        s.ellipse(u-3, v-4, u+3, v+4, BARK[1])
        s.ellipse(u-2, v-4, u+3, v+2, BARK[3])
        s.ellipse(u-2, v-3, u+2, v+1, BARK[0])
        s.line(u-2, v, u-1, v+2, BARK[4])
        s.line(u+1, v, u+2, v-2, BARK[2])
        s.contour([(u+4, v-5), (u+6, v+1), (u+3, v+7), (u-3, v+10)], BARK[1], False)
        s.contour([(u-3, v+5), (u-1, v+4), (u+4, v+1)], BARK[4], False)
        s.contour([(x+4, y-6), (x+6, y), (x+9, y+2)], BARK[1], False)
        s.contour([(x+3, y-6), (x+5, y), (x+8, y+2)], BARK[3], False)
        s.line(x, y, x-3, y+6, BARK[1])
        s.line(x+1, y, x-2, y+6, BARK[3])
    if broad and frost:
        for u, v in [(19, 48), (39, 21), (82, 59), (92, 41), (60, 20)]:
            s.line(u-3, v-5, u, v-5, SNOW[5])
            s.line(u-3, v-4, u-1, v-4, SNOW[3])
            s.line(u-2, v-3, u-2, v+2, SNOW[2])
        return
    if broad:
        for u, v, n in [(13, 57, 17), (17, 56, 10), (26, 49, 11), (39, 46, 10),
                        (82, 57, 12), (88, 61, 19), (93, 63, 11), (96, 62, 15)]:
            s.line(u, v, u, v+n, leaves[1])
            s.line(u+1, v, u+1, v+n, INK)
            for i in range(3, n, 3):
                d = 1 if i%2 else -1
                s.line(u, v+i, u+2*d, v+i+2, leaves[3])
                s.px(u+d, v+i, leaves[4])
    for x, y, w, h in bunches:
        snowy = frost or snow_pine and (season != SUMMER or y < 42)
        crown(s, x, y, w, h, leaves, not broad, snowy)
        if not broad:
            if season == AUTUMN and x % 2 and not burnt:
                for u, v in [(x-5, y+7), (x, y+9)]:
                    s.ellipse(u-2, v-2, u+2, v+3, BARK[0])
                    s.ellipse(u-1, v-2, u+1, v+2, BARK[2])
                    s.line(u-1, v-1, u+1, v-2, BARK[4])
                    s.line(u-1, v+1, u+1, v, BARK[3])
            for dx in range(-w+6, w-1, 7):
                u = x+dx
                v = y + 1 - abs(dx)//7 + (dx*x)%3
                for i in range(3):
                    s.line(u+i, v+i, u-5+i, v+5+i, leaves[1+i%2])
                    s.line(u+i+1, v+i, u+i+4, v+4+i, leaves[2-i%2])
                s.line(u-3, v+1, u-6, v+4, leaves[3])
        if broad:
            for dx in range(-w+6, w-1, 8):
                u = x+dx
                v = y+2-abs(dx)//6
                s.line(u, v, u-4, v+2, leaves[2])
                s.line(u+1, v+1, u-1, v+3, leaves[3])
                s.line(u+3, v+1, u+4, v+3, leaves[1])
    if broad and season == SUMMER:
        for u, v in [(22, 22), (40, 14), (64, 19), (83, 40), (19, 50), (85, 56)]:
            s.line(u, v, u+3, v+4, leaves[1])
            s.line(u, v, u-3, v+4, leaves[1])
            for dx in (-3, 2):
                s.circle(u+dx, v+4, 2, LEAF[0], True)
                s.circle(u+dx, v+3, 1, LEAF[3], True)
                s.px(u+dx-1, v+2, LEAF[5])
    if broad and season == SPRING:
        for x, y in [(16, 44), (22, 24), (35, 17), (54, 10), (48, 29), (65, 23),
                     (38, 42), (25, 51), (77, 38), (93, 44), (99, 57), (68, 47)]:
            flower(s, x+4, y+3, False)
            flower(s, x-4, y+2, False)
            flower(s, x, y, True)


def lotus(s, season):
    leaves = (LEAF, JADE, STRAW, STRAW)[season]
    for u, v in [(15, 13), (36, 8), (44, 18)]:
        s.line(28, 51, u, v, leaves[0])
        s.line(27, 51, u-1, v, leaves[3])
        if season >= AUTUMN:
            s.polygon([(u-4, v), (u+4, v), (u+1, v+5), (u-2, v+4)], leaves[1])
            s.line(u-4, v, u-1, v+4, leaves[3])
            s.ellipse(u-5, v-2, u+4, v+1, leaves[4])
            s.line(u-4, v-2, u+2, v-2, SNOW[5] if season == WINTER else leaves[5])
            for x in [u-3, u, u+2]:
                s.px(x, v-1, leaves[0])
        elif u == 15 and season == SUMMER:
            for dx, dy in [(-7, -6), (6, -7), (0, -9), (-10, -2), (9, -3),
                           (-7, 3), (8, 2), (-2, 3), (4, 4)]:
                x, y = u+dx, v+dy
                a, b = (1, -2) if abs(dx) > 4 else (2, 1)
                s.polygon([(u, v+3), (u+dx//2-a, v+dy//2-b), (x, y),
                           (u+dx//2+a, v+dy//2+b)], PINK[2])
                s.line(u, v+2, x, y, PINK[4])
                s.line(u+1, v+1, x+1, y, PINK[3])
                s.line(u-1, v+2, x-1, y, PINK[3])
                s.line(x, y, x-dx//3, y-dy//3, PINK[5])
            s.ellipse(u-3, v-1, u+2, v+2, STRAW[3])
            s.rect(u-2, v-1, u+1, v, STRAW[5])
        else:
            s.ellipse(u-3, v-2, u+2, v+4, PINK[1])
            s.polygon([(u-3, v+2), (u, v-5), (u+1, v+2)], PINK[3])
            s.line(u-2, v+1, u, v-4, PINK[4])
            s.line(u-2, v+4, u+1, v+4, leaves[2])
    for x, y, w in [(30, 22, 8), (14, 29, 11), (39, 33, 12), (24, 43, 9)]:
        h = w//2
        if season == WINTER:
            y += 5
            h = 2
        s.line(27, 50, x, y, leaves[2])
        s.ellipse(x-w, y-h, x+w, y+h+1, leaves[0])
        s.ellipse(x-w, y-h, x+w-1, y+h-1, leaves[1])
        s.ellipse(x-w, y-h, x+w-3, y+h-2, leaves[2])
        for dx, dy in [(-w+2, -2), (-w//2, -h+1), (0, -h), (w-4, -h//2), (w-4, 2), (-5, h-2)]:
            s.line(x, y, x+dx, y+dy, leaves[3])
        s.line(x-3, y, x-7, y-1, leaves[4])
        s.line(x-2, y+1, x-6, y+h, leaves[0])
        s.line(x-w+2, y-h+2, x-w//2, y-h, leaves[4])
        s.line(x-w//2, y-h, x+1, y-h, SNOW[5] if season == WINTER else leaves[5])
        if season < AUTUMN:
            s.line(x-4, y-2, x-2, y-2, SNOW[3])
            s.px(x-4, y-3, SNOW[5])
            s.px(x+4, y+1, SNOW[4])
            for dx, dy in [(-w+2, 1), (w-4, -3), (w-2, 1), (w//2, h-1)]:
                s.line(x, y, x+dx, y+dy, leaves[3])
            s.line(x-2, y, x-6, y+h, leaves[0])
            s.line(x-3, y, x-7, y+h-2, leaves[4])
            s.line(x-1, y, x-1, y+2, leaves[4])
            s.line(x+1, y-1, x+3, y-3, leaves[4])
            s.line(x+w-3, y-3, x+w-1, y-1, leaves[3])


def reeds(s, season):
    leaves = (LEAF, JADE, STRAW, STRAW)[season]
    for i, (x, y, d) in enumerate([(16, 8, -1), (28, 12, 1), (39, 16, 1),
                                    (11, 18, -1), (31, 23, -1), (44, 26, 1)]):
        s.line(22+i, 51, x, y, leaves[1])
        s.line(21+i, 51, x-1, y, leaves[4])
        if season == SPRING and i > 1:
            continue
        plume = (LEAF, STRAW, STRAW, SNOW)[season]
        for j in range(7):
            u = x + d*j
            v = y + (j-5)**2//5 - 3 + j*i%2
            s.line(u, v, u+d, v+3-j//2, plume[2])
            s.line(u, v+1, u+d, v-2+j//3, plume[4])
            if j%2:
                s.line(u, v, u-d, v-2, plume[5])
            else:
                s.line(u, v+1, u+d, v+3, plume[3])
    for i, (x, y, u, v) in enumerate([(13, 23, 3, 24), (40, 23, 47, 30), (16, 18, 8, 15),
                                        (36, 18, 42, 10), (28, 27, 22, 20), (22, 22, 16, 30),
                                        (12, 32, 4, 39), (42, 29, 51, 38), (30, 31, 36, 35),
                                        (18, 34, 12, 45), (35, 37, 44, 46), (22, 39, 16, 49)]):
        a, b = 24+i%7, 50
        if season == WINTER:
            y = min(y+9, 46)
            v = y+5
        d = 1 if x > 26 else -1
        s.polygon([(a-2, b), (x-1, y), (u, v), (x+2, y+2), (a+2, b)], leaves[1])
        s.line(a, b, x, y, leaves[2])
        s.line(a-1, b, x-1, y, leaves[3])
        s.line(a+1, b, x+1, y, leaves[2])
        s.line(a-2, b, x-2, y, leaves[2])
        s.line(x+1, y+1, u, v, leaves[2])
        s.line(x+1, y+2, u, v, leaves[1])
        s.line(x-1, y, u, v, leaves[4])
        s.line(x, y, x-d*2, y+4, leaves[4])
        s.px(x, y, leaves[5])


def shrub(s, season):
    leaves = (LEAF, JADE, FALL, ICE)[season]
    for x, y in [(12, 10), (44, 16), (29, 8), (10, 30), (37, 32)]:
        side = 1 if x > 26 else -1
        branch(s, [(26, 51, 2), (x-side*5, y+12, 1), (x, y, 0)], BARK)
        s.line(x, y+4, x-side*4, y, BARK[2])
        s.line(x-side*2, y+8, x+side*6, y+6, BARK[1])
        if season == WINTER:
            s.line(x-side*2, y+7, x+side*4, y+5, SNOW[4])
    if season < WINTER:
        for x, y in [(12, 13), (27, 15), (42, 19), (19, 24), (32, 29), (12, 36), (41, 36), (26, 41)]:
            for u, v in [(-8, -4), (8, -3), (-3, -8), (5, -7), (-6, 5), (7, 6)]:
                a, b = x+u, y+v
                s.polygon([(x, y+2), (x+u//2-3, y+v//2), (a, b),
                           (x+u//2+2, y+v//2-2)], leaves[1])
                s.line(x, y, a, b, leaves[2])
                s.line(x+1, y, a, b, leaves[3])
                s.line(a, b, a-u//2, b-v//2-1, leaves[4])
                s.px(a, b, leaves[5])
                s.line(a, b, a-u//3, b-v//3, leaves[4])
                s.line(a+1, b, a-u//2+1, b-v//2, leaves[3])
                s.line(a-1, b, a-u//2-1, b-v//2, leaves[2])
    for x, y in [(12, 12), (42, 19), (29, 14), (10, 31), (37, 35)]:
        if season == SPRING:
            flower(s, x, y, True)
            flower(s, x+4, y+2, False)
            flower(s, x-3, y+4, False)
            continue
        for dx, dy in [(0, 0), (4, 1), (2, 4)][:1 if season == WINTER else 3]:
            a, b = x+dx, y+dy
            s.circle(a, b, 2, PINK[0], True)
            s.rect(a-1, b-1, a+1, b, PINK[1] if season == SUMMER else FALL[2])
            s.px(a-1, b-1, PINK[5])
            s.px(a, b-1, PINK[3])


def scenery(kind, season):
    if kind in ("camphor", "pine", "charred_pine", "snow_pine"):
        s = Sprite(112, 112)
        tree(s, kind, season)
    else:
        s = Sprite(56, 56)
        {"reeds": reeds, "lotus": lotus, "shrub": shrub}[kind](s, season)
        for x, height in [(19, 2), (25, 4), (31, 3), (35, 2)]:
            if kind == "shrub":
                s.line(x, 51, 26, 49, BARK[1])
                s.line(x, 50, 26, 48, BARK[3])
                s.line(x+1, 50, x+3, 51-height, LEAF[3] if season < AUTUMN else STRAW[3])
            else:
                ramp = SNOW if season == WINTER else ICE
                s.line(x-3, 52-height, x+4, 52-height, ramp[2])
                s.line(x-2, 52-height, x, 52-height, ramp[4])
                s.px(x+2, 51-height, ramp[5])
                s.line(24, 52, 30, 52, ramp[3])
    s.outline(INK)
    return s.composite().resize((CELL, CELL), Image.Resampling.NEAREST)


if __name__ == "__main__":
    sheet = Image.new("RGBA", (CELL*len(KINDS), CELL*4))
    for i, kind in enumerate(KINDS):
        for j in range(4):
            frame = scenery(kind, j)
            left, top, right, bottom = frame.getbbox()
            assert min(left, top) > 0 and max(right, bottom) < CELL, (kind, j)
            sheet.paste(frame, (i*CELL, j*CELL))
    sheet.save(OUT/"seasons.png", optimize=True)
