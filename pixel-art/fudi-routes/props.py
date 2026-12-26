"""福地野外交互物件。原图 80×80，脚底锚点 (40, 80)，游戏内以两倍显示。"""

from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "card-demo/assets/fudi/routes"
REVIEW = ROOT / ".local/routes"

# 左上方暖光，背阴处偏冷。木器、铜饰与砖石共用一组暗部。
INK, SLATE, IRON, GREY, SILVER, IVORY = (
    "#191e2c", "#34394b", "#49596d", "#778996", "#bacbc4", "#fff1ca")
BARK, UMBER, OAK, HONEY, GOLD = "#472931", "#773c31", "#b36837", "#e19b48", "#ffd67a"
WINE, RED, SCARLET = "#7d2634", "#be352e", "#f96838"
PINE, JADE, AQUA, MINT = "#154551", "#197975", "#4cc5af", "#adfff1"


def gem(s, x, y, r, c):
    s.polygon([(x-r, y), (x, y-r), (x+r, y), (x, y+r)], c)


def spark(s, x, y):
    s.line(x, y-3, x, y+3, MINT)
    s.line(x-2, y, x+2, y, MINT)
    gem(s, x, y, 1, IVORY)


def bolt(s, x, y):
    s.rect(x-1, y-1, x+1, y+1, BARK)
    s.rect(x-1, y-1, x, y, HONEY)
    s.px(x-1, y-1, IVORY)


def post(s, x, top, bottom):
    s.rect(x-3, top, x+4, bottom, BARK)
    s.rect(x-2, top+1, x+2, bottom-2, UMBER)
    s.rect(x-2, top+1, x, bottom-2, OAK)
    s.line(x-2, top+4, x-2, bottom-10, HONEY)
    s.rect(x-2, top, x+3, top+1, HONEY)
    s.line(x-2, top, x+1, top, GOLD)
    s.line(x, bottom-13, x, bottom-7, UMBER)
    for y in [top+2, bottom-6]:
        s.rect(x-4, y, x+5, y+4, INK)
        s.rect(x-3, y+1, x+4, y+3, SLATE)
        s.rect(x-3, y+1, x, y+3, GREY)
        s.line(x-3, y+1, x+2, y+1, SILVER)
        bolt(s, x+1, y+2)


def plank(s, x, y, w):
    end = x + w - 1
    s.rect(x, y, end, y+6, BARK)
    s.rect(x, y, end, y+4, UMBER)
    s.rect(x+1, y, end-3, y+3, OAK)
    s.line(x, y, end-2, y, HONEY)
    s.line(x, y+2, x+4, y+2, UMBER)
    s.line(x+4, y+2, x+9, y+3, UMBER)
    s.line(end-12, y+2, end-6, y+2, HONEY)
    s.line(x+2, y+4, x+8, y+4, OAK)


def sluice(s):
    for x in [32, 47]:
        s.rect(x, 27, x+2, 53, BARK)
        s.line(x, 27, x, 53, GOLD)
    for y in [47, 53, 59, 65]:
        plank(s, 17, y, 46)
    for x in [25, 54]:
        s.rect(x-2, 46, x+2, 71, INK)
        s.rect(x-1, 47, x+1, 70, SLATE)
        s.line(x-1, 47, x-1, 67, GREY)
        for y in [50, 58, 66]:
            bolt(s, x, y)
    for x in [14, 64]:
        post(s, x, 20, 73)
    plank(s, 7, 28, 66)
    for x in [24, 53]:
        s.rect(x, 26, x+3, 36, BARK)
        for i in range(3):
            s.line(x, 27+i*3, x+3, 28+i*3, GOLD)
            s.line(x, 28+i*3, x+3, 29+i*3, OAK)
    # 八辐手轮，外圈包铜。
    for dx, dy in [(0, 19), (19, 0), (14, 14), (14, -14)]:
        for offset, color in enumerate([BARK, GOLD, HONEY, UMBER, BARK], -2):
            x = offset if dy else 0
            y = 0 if dy else offset
            s.line(40-dx+x, 31-dy+y, 40+dx+x, 31+dy+y, color)
    for r, c in [(15, INK), (14, UMBER), (13, HONEY), (12, OAK), (11, BARK)]:
        s.circle(40, 31, r, c)
    for dx, dy in [(0, 13), (13, 0), (9, 9), (9, -9)]:
        for d in [-1, 1]:
            bolt(s, 40+d*dx, 31+d*dy)
    for r, c in [(6, BARK), (5, HONEY), (4, GOLD), (3, JADE)]:
        s.circle(40, 31, r, c, fill=True)
    gem(s, 39, 30, 2, AQUA)
    s.px(39, 29, IVORY)
    for x, width in [(20, 7), (35, 11), (51, 9)]:
        s.rect(x, 68, x+width, 73, PINE)
        s.rect(x+1, 69, x+width-3, 74, JADE)
        s.line(x+width-2, 72, x+width, 74, JADE)
        s.line(x+2, 69, x+2, 73, AQUA)
        s.line(x-3, 74, x+width+2, 74, AQUA)
        s.line(x-1, 73, x+3, 73, IVORY)


def bridge_kit(s):
    # 木槌、打入木桩的撬杆。
    for dx in range(5):
        s.line(48+dx, 60, 61+dx, 31, [BARK, HONEY, OAK, UMBER, BARK][dx])
    s.polygon([(53, 24), (72, 32), (68, 41), (49, 33)], BARK)
    s.polygon([(53, 25), (70, 32), (67, 39), (50, 32)], OAK)
    s.polygon([(53, 25), (70, 32), (68, 34), (52, 28)], HONEY)
    for x, y in [(54, 25), (68, 31)]:
        s.line(x, y, x-3, y+8, SLATE)
        s.line(x+1, y, x-2, y+8, SILVER)
    for x, y in [(14, 40), (9, 49), (13, 58), (7, 67)]:
        s.polygon([(x, y), (x+8, y-4), (x+58, y-4), (x+50, y)], HONEY)
        s.line(x+9, y-3, x+45, y-3, GOLD)
        s.polygon([(x+50, y), (x+58, y-4), (x+58, y+2), (x+50, y+6)], BARK)
        s.line(x+51, y+1, x+56, y-2, OAK)
        plank(s, x, y, 51)
    for x in [23, 45]:
        s.rect(x-1, 40, x+5, 74, BARK)
        s.rect(x, 39, x+3, 73, OAK)
        s.line(x+1, 38, x+7, 35, GOLD)
        s.line(x+2, 39, x+9, 35, HONEY)
        for y in range(39, 73, 4):
            s.line(x, y+1, x+3, y-1, GOLD)
            s.line(x, y+2, x+3, y, HONEY)
    for y in [66, 63, 60]:
        for i, color in enumerate([BARK, OAK, HONEY, GOLD, UMBER, BARK]):
            s.ellipse(47+i, y+i//2, 72-i, y+9-i//2, color, fill=False)
    s.contour([(49, 63), (47, 65), (47, 73), (49, 75), (57, 75)], GOLD, close=False)
    for y in [46, 49]:
        s.rect(22, y, 28, y+2, WINE)
        s.line(22, y, 28, y, SCARLET)
    s.polygon([(24, 51), (18, 58), (14, 60), (15, 56), (21, 50)], RED)
    s.line(16, 57, 21, 51, SCARLET)


def pedestal(s, x, y, w):
    end = x+w
    s.polygon([(x+5, y), (end-5, y), (end, y+5), (end, y+10),
               (end-5, y+12), (x+5, y+12), (x, y+10), (x, y+5)], SLATE)
    s.polygon([(x+5, y), (end-5, y), (end, y+5), (end-6, y+7),
               (x+5, y+7), (x, y+5)], GREY)
    s.line(x+3, y+3, x+7, y+1, SILVER)
    s.line(x+6, y+7, end-7, y+7, SILVER)
    s.line(x+7, y+7, x+12, y+7, IVORY)
    s.rect(x+4, y+8, end-8, y+10, IRON)
    s.line(end-10, y+8, end-12, y+10, SLATE)


def totem(s):
    pedestal(s, 16, 62, 48)
    pedestal(s, 23, 56, 34)
    for side in [-1, 1]:
        x = 40+side*14
        s.polygon([(x, 54), (x+side*6, 49), (x+side*7, 39), (x+side*3, 42),
                   (x+side*2, 46), (x-side*4, 48)], SLATE)
        s.line(x+side*7, 39, x+side*3, 42, GOLD)
        s.line(x+side*3, 42, x+side*1, 47, HONEY)
        s.line(x+side*1, 47, x-side*4, 49, OAK)
        s.line(x+side*6, 49, x, 54, IRON)
    s.polygon([(28, 28), (40, 19), (52, 28), (54, 60), (51, 62), (29, 62), (26, 60)], SLATE)
    s.polygon([(28, 28), (40, 20), (49, 28), (49, 60), (27, 60)], IRON)
    s.polygon([(28, 28), (34, 26), (32, 59), (27, 59)], GREY)
    s.contour([(27, 45), (28, 28), (34, 24)], SILVER, close=False)
    s.polygon([(40, 23), (50, 31), (48, 43), (40, 56), (32, 43), (30, 31)], PINE)
    s.contour([(33, 34), (40, 41), (47, 34)], HONEY, close=False)
    for x in [29, 50]:
        s.line(x, 31, x, 39, HONEY)
        s.line(x, 51, x, 56, OAK)
    for y in [46, 53, 59]:
        gem(s, 40, y, 3, SLATE)
        gem(s, 40, y, 2, AQUA)
        s.px(40, y-1, MINT)
    # 破开的石顶托起浮晶。
    for side in [-1, 1]:
        s.polygon([(40+side*5, 35), (40+side*15, 29), (40+side*17, 18),
                   (40+side*12, 21), (40+side*11, 26)], SLATE)
        s.line(40+side*17, 18, 40+side*12, 21, GOLD)
        s.line(40+side*12, 22, 40+side*11, 26, HONEY)
        s.line(40+side*11, 26, 40+side*6, 31, GOLD)
        s.line(40+side*14, 29, 40+side*15, 23, GREY)
    s.polygon([(40, 5), (49, 19), (40, 35), (31, 19)], JADE)
    s.polygon([(40, 5), (31, 19), (40, 23)], MINT)
    s.polygon([(40, 5), (49, 19), (40, 23)], AQUA)
    s.polygon([(31, 19), (40, 23), (40, 35)], AQUA)
    s.contour([(40, 5), (36, 18), (40, 35), (44, 18)], IVORY)
    s.line(32, 19, 48, 19, MINT)
    spark(s, 29, 13)
    spark(s, 53, 10)


def survivor(s):
    # 包扎额头的旅人，左臂撑地，右臂抱着受伤的膝盖。
    skin, shade = "#ffca8b", "#c4714f"
    s.polygon([(35, 46), (45, 46), (53, 53), (55, 65), (49, 68), (41, 58)], PINE)
    s.polygon([(46, 48), (51, 52), (53, 60), (50, 58)], JADE)
    s.rect(50, 65, 55, 69, shade)
    s.rect(52, 67, 57, 69, skin)
    s.polygon([(28, 43), (42, 44), (48, 53), (50, 67), (44, 72),
               (24, 70), (21, 54)], SLATE)
    s.polygon([(27, 43), (42, 45), (47, 55), (38, 62), (25, 60)], JADE)
    s.polygon([(28, 46), (39, 59), (45, 49), (39, 47)], PINE)
    s.line(41, 57, 45, 50, AQUA)
    s.polygon([(21, 62), (29, 59), (39, 68), (37, 73), (18, 72)], PINE)
    s.polygon([(23, 62), (31, 66), (29, 70), (17, 70)], JADE)
    s.polygon([(20, 65), (23, 71), (19, 73), (13, 72), (13, 68)], BARK)
    s.line(14, 68, 18, 66, OAK)
    s.rect(14, 71, 19, 71, UMBER)
    s.polygon([(37, 65), (40, 55), (46, 54), (51, 61), (57, 69), (51, 74),
               (45, 70), (38, 72)], INK)
    s.polygon([(39, 65), (41, 56), (45, 55), (53, 66), (49, 71), (46, 66),
               (43, 64), (42, 69), (39, 70)], SLATE)
    s.polygon([(42, 56), (45, 55), (48, 61), (44, 63), (41, 59)], IRON)
    s.polygon([(45, 64), (50, 61), (54, 66), (49, 69)], SILVER)
    s.line(46, 64, 49, 62, IVORY)
    s.line(50, 64, 52, 65, RED)
    s.polygon([(49, 70), (55, 66), (58, 69), (62, 69), (63, 73), (53, 74)], BARK)
    s.line(50, 70, 54, 67, OAK)
    s.rect(55, 70, 60, 71, UMBER)
    s.line(57, 69, 60, 69, OAK)
    s.polygon([(28, 46), (24, 49), (21, 59), (25, 64), (36, 65),
               (41, 60), (36, 55), (30, 55)], PINE)
    s.polygon([(27, 47), (24, 50), (22, 57), (28, 62), (34, 61), (36, 56),
               (28, 57), (30, 52)], JADE)
    s.line(24, 51, 26, 49, AQUA)
    s.line(24, 57, 27, 59, AQUA)
    s.line(34, 56, 36, 61, IVORY)
    s.polygon([(36, 56), (42, 54), (45, 56), (43, 60), (38, 61)], shade)
    s.polygon([(36, 56), (42, 54), (44, 56), (38, 59)], skin)
    # 暗红围巾从颈边垂到身后。
    s.polygon([(34, 43), (40, 47), (38, 52), (28, 48), (21, 49),
               (17, 57), (14, 54), (12, 57), (15, 48), (23, 43)], WINE)
    s.polygon([(14, 53), (17, 47), (27, 45), (35, 49), (22, 47)], RED)
    s.circle(29, 25, 5, INK, fill=True)
    s.rect(26, 22, 31, 24, SLATE)
    s.line(32, 25, 26, 28, RED)
    s.line(32, 26, 26, 29, WINE)
    s.polygon([(26, 29), (31, 26), (39, 26), (46, 32), (47, 41), (44, 39),
               (42, 46), (34, 47), (28, 44), (26, 46), (24, 41), (23, 33)], INK)
    s.polygon([(24, 35), (27, 29), (34, 27), (41, 29), (31, 30)], SLATE)
    s.line(26, 32, 31, 29, IRON)
    s.polygon([(31, 35), (44, 36), (44, 42), (42, 46), (36, 46), (31, 43)], shade)
    s.polygon([(32, 36), (43, 37), (43, 43), (41, 45), (36, 45), (32, 42)], skin)
    s.rect(29, 39, 31, 41, shade)
    s.polygon([(24, 34), (34, 31), (43, 32), (45, 36), (35, 35), (24, 38)], SILVER)
    s.polygon([(24, 34), (34, 31), (42, 32), (34, 34), (24, 36)], IVORY)
    s.line(38, 32, 40, 34, RED)
    s.line(39, 32, 40, 33, WINE)
    s.line(32, 35, 31, 39, INK)
    s.line(33, 34, 32, 37, INK)
    s.line(34, 40, 36, 40, INK)
    s.line(36, 40, 37, 39, INK)
    s.line(41, 39, 42, 40, INK)
    s.px(43, 40, INK)
    s.line(38, 44, 40, 44, UMBER)


def crate(s, x, y, w):
    for offset in range(0, 21, 7):
        plank(s, x, y+offset, w)
    for dx in range(-1, 4):
        color = [BARK, HONEY, OAK, OAK, UMBER][dx+1]
        s.line(x+4, y+16+dx, x+w-6, y+2+dx, color)
    for left in [x, x+w-5]:
        s.rect(left, y, left+4, y+20, UMBER)
        s.rect(left+1, y+1, left+2, y+18, OAK)
        s.line(left, y+1, left, y+16, HONEY)
        for h in [3, 16]:
            bolt(s, left+2, y+h)
    s.line(x, y, x+w-1, y, GOLD)
    s.line(x, y+19, x+w-1, y+19, OAK)


def supplies(s):
    # 归航营地的燕尾旗与十字补给包。
    post(s, 31, 12, 69)
    gem(s, 31, 8, 5, OAK)
    gem(s, 31, 7, 4, HONEY)
    gem(s, 30, 6, 2, GOLD)
    s.polygon([(34, 14), (44, 11), (51, 11), (60, 15), (70, 14),
               (62, 24), (70, 34), (60, 36), (45, 32), (34, 36)], WINE)
    s.polygon([(35, 15), (45, 12), (51, 12), (60, 16), (67, 16), (60, 23),
               (66, 32), (56, 33), (53, 30), (44, 30), (35, 33)], RED)
    s.polygon([(35, 15), (46, 12), (40, 16), (35, 26)], SCARLET)
    s.contour([(35, 31), (45, 28), (51, 28), (60, 32), (65, 31)], GOLD, close=False)
    s.contour([(36, 16), (45, 13), (51, 13), (60, 17)], GOLD, close=False)
    gem(s, 46, 21, 6, WINE)
    s.rect(45, 16, 47, 26, IVORY)
    s.rect(41, 20, 51, 22, IVORY)
    crate(s, 36, 45, 28)
    crate(s, 13, 53, 33)
    s.polygon([(20, 51), (18, 44), (21, 39), (38, 39), (42, 44), (40, 51)], PINE)
    s.rect(21, 40, 37, 48, JADE)
    s.line(22, 41, 36, 41, AQUA)
    for x in [24, 34]:
        s.rect(x, 39, x+2, 51, UMBER)
        s.line(x, 40, x, 47, HONEY)
        bolt(s, x+1, 47)
    s.polygon([(43, 69), (46, 57), (52, 53), (51, 49), (58, 47), (57, 53),
               (65, 58), (68, 69), (63, 73), (46, 73)], OAK)
    s.polygon([(45, 68), (47, 58), (53, 53), (61, 58), (64, 67), (59, 71), (47, 71)], HONEY)
    s.line(47, 59, 50, 56, GOLD)
    s.rect(51, 52, 58, 54, WINE)
    s.line(51, 52, 58, 52, RED)
    s.rect(53, 59, 55, 68, RED)
    s.rect(50, 63, 58, 65, RED)


def brazier(s, lit=True):
    for side in [-1, 1]:
        x = 40+side*12
        s.polygon([(x, 52), (x+side*7, 72), (x+side*2, 74), (x-side*6, 56)], SLATE)
        s.line(x+side*2, 69, x+side*6, 68, HONEY)
        s.line(x+side*1, 68, x+side*5, 67, GOLD)
    s.polygon([(18, 43), (62, 43), (57, 58), (48, 65), (32, 65), (23, 58)], INK)
    s.polygon([(20, 45), (59, 45), (55, 57), (48, 63), (31, 63), (24, 57)], SLATE)
    s.polygon([(23, 48), (33, 51), (36, 63), (29, 60)], IRON)
    s.line(20, 44, 26, 57, HONEY)
    s.line(59, 44, 53, 57, OAK)
    for x in [29, 34, 40, 46, 51]:
        y = 56-abs(x-40)//3
        gem(s, x, y, 3, INK)
        if lit:
            gem(s, x, y, 2, RED)
            gem(s, x, y-1, 1, GOLD)
    s.rect(30, 63, 50, 66, BARK)
    s.rect(31, 63, 48, 64, OAK)
    s.line(32, 63, 44, 63, GOLD)
    s.ellipse(15, 34, 65, 49, BARK)
    s.ellipse(15, 34, 65, 47, OAK)
    s.ellipse(16, 33, 64, 45, GOLD)
    s.line(23, 44, 35, 45, IVORY)
    if not lit:
        s.ellipse(18, 34, 62, 43, INK)
        for x, y in [(28, 35), (39, 34), (50, 35), (34, 38), (45, 39)]:
            s.polygon([(x-6, y), (x-3, y-4), (x+4, y-3), (x+6, y+1),
                       (x+4, y+3), (x-4, y+3)], SLATE)
            s.polygon([(x-6, y), (x-3, y-4), (x+4, y-3), (x, y)], IRON)
            s.line(x-4, y-2, x-2, y-4, GREY)
            s.line(x+2, y+2, x+5, y+1, INK)
        return
    s.ellipse(18, 34, 62, 43, WINE)
    s.ellipse(21, 36, 58, 43, RED)
    # 炉火中心留白，火舌向右上卷。
    s.polygon([(24, 39), (22, 33), (24, 25), (28, 32), (32, 27), (31, 17),
               (36, 22), (37, 14), (46, 5), (43, 15), (49, 22), (50, 29),
               (56, 21), (56, 30), (60, 28), (55, 39), (46, 42), (34, 42)], RED)
    s.polygon([(25, 38), (24, 31), (29, 35), (33, 29), (33, 22), (37, 26),
               (39, 15), (43, 10), (42, 17), (48, 27), (47, 33), (54, 27),
               (52, 35), (56, 33), (52, 40), (43, 42), (33, 41)], SCARLET)
    s.polygon([(30, 39), (30, 35), (32, 37), (36, 30), (37, 34), (41, 18),
               (45, 29), (43, 35), (50, 32), (47, 39), (43, 41), (35, 41)], "#ffb62d")
    s.polygon([(35, 40), (39, 35), (39, 31), (42, 36), (46, 35), (42, 41)], IVORY)
    for x, y in [(23, 19), (32, 10), (54, 15), (60, 23)]:
        s.line(x, y, x+1, y-2, SCARLET)


def brazier_cold(s):
    brazier(s, lit=False)


def well(s):
    for x in [18, 61]:
        post(s, x, 25, 60)
    # 井圈由错缝石材砌成。
    s.ellipse(11, 55, 69, 74, SLATE)
    s.rect(11, 48, 69, 64, SLATE)
    for step in [0, 7, 14]:
        s.ellipse(11, 40+step, 69, 58+step, IRON)
        s.ellipse(11, 39+step, 63, 58+step, GREY)
    for y in [49, 56]:
        s.ellipse(11, y-7, 69, y+12, SLATE, fill=False)
    for x, y in [(17, 57), (30, 60), (46, 60), (62, 57), (21, 65), (37, 68), (55, 66)]:
        s.line(x, y-1, x, y+4, SLATE)
        s.line(x+1, y, x+1, y+3, SILVER)
    s.ellipse(9, 34, 71, 55, SLATE)
    s.ellipse(9, 33, 71, 53, GREY)
    s.ellipse(9, 32, 71, 50, SILVER)
    s.ellipse(16, 34, 64, 47, INK)
    s.ellipse(17, 37, 63, 47, PINE)
    s.ellipse(23, 41, 57, 47, JADE)
    for x, y in [(23, 44), (28, 46), (45, 43)]:
        s.line(x, y, x+7, y, AQUA)
    for x, y in [(18, 45), (32, 47), (48, 47), (60, 45)]:
        end = x+(-3 if x<40 else 3)
        s.line(x, y+1, end, y+4, IRON)
        s.line(x-1, y+1, end-1, y+4, IVORY)
    s.line(21, 49, 28, 50, IVORY)
    plank(s, 9, 19, 61)
    s.rect(68, 21, 71, 31, UMBER)
    s.rect(69, 29, 76, 32, OAK)
    s.line(69, 29, 75, 29, GOLD)
    bolt(s, 69, 21)
    s.line(41, 23, 41, 42, BARK)
    s.line(40, 23, 40, 42, GOLD)
    s.rect(32, 16, 48, 28, BARK)
    for x in range(32, 48, 3):
        s.line(x+2, 17, x, 26, HONEY)
        s.line(x+3, 17, x+1, 25, OAK)
        s.line(x+2, 18, x+1, 21, GOLD)
    # 墨青色瓦檐和小吊桶。
    s.polygon([(4, 16), (12, 17), (30, 8), (50, 8), (68, 17), (76, 16),
               (72, 21), (9, 21)], BARK)
    s.polygon([(4, 15), (12, 16), (29, 7), (51, 7), (68, 16), (76, 15),
               (72, 19), (9, 19)], PINE)
    for x in range(10, 71, 6):
        s.line(x, 17, (x-40)//2+40, 8, JADE)
        s.line(x, 16, (x-40)//2+40, 7, AQUA)
        s.line(x, 17, x+2, 17, SILVER)
        s.line(x+2, 16, (x-40)//2+42, 8, JADE)
    s.rect(25, 6, 55, 8, OAK)
    s.line(25, 6, 54, 6, GOLD)
    s.line(9, 19, 71, 19, HONEY)
    s.ellipse(51, 47, 65, 65, INK, fill=False)
    s.ellipse(50, 47, 64, 65, GOLD, fill=False)
    s.polygon([(48, 57), (67, 57), (65, 72), (61, 74), (54, 74), (50, 71)], BARK)
    s.polygon([(50, 58), (64, 58), (63, 72), (53, 72)], OAK)
    s.line(53, 58, 55, 71, HONEY)
    s.line(60, 59, 60, 71, UMBER)
    s.ellipse(48, 54, 67, 60, HONEY)
    s.ellipse(50, 55, 65, 58, PINE)
    s.line(53, 58, 61, 58, AQUA)
    for y in [62, 69]:
        s.line(51, y, 64, y, SLATE)
        s.line(51, y+1, 57, y+1, SILVER)


def ore_cart(s):
    for y in [64, 70]:
        s.rect(11, y, 72, y+3, BARK)
        s.line(11, y, 71, y, GREY)
        s.line(12, y, 19, y, SILVER)
    # 车厢后沿及棱角分明的矿石。
    s.rect(14, 34, 70, 43, IRON)
    s.line(14, 34, 69, 34, SILVER)
    for x, y, r in [(52, 27, 9), (36, 25, 11), (21, 33, 7), (62, 34, 6),
                    (46, 37, 9), (31, 36, 8)]:
        s.polygon([(x-r, y), (x-2, y-r), (x+r-3, y-r+2), (x+r, y+4),
                   (x+1, y+r), (x-r, y+r-3)], SLATE)
        s.polygon([(x-r, y), (x-2, y-r), (x+r-3, y-r+2), (x-1, y+1)], GREY)
        s.polygon([(x-r, y), (x-1, y+1), (x+1, y+r), (x-r, y+r-3)], IRON)
        s.line(x-r+1, y, x-2, y-r, SILVER)
        s.line(x-2, y-r, x+2, y-r+1, IVORY)
        s.line(x-r+3, y+1, x-2, y+2, SLATE)
        s.line(x-2, y-r+2, x-4, y-r+5, SILVER)
        s.line(x+2, y, x+r-3, y-4, OAK)
        s.line(x+1, y+2, x+3, y, GOLD)
        s.line(x-2, y+5, x+1, y+3, HONEY)
    s.polygon([(8, 40), (66, 40), (72, 36), (64, 59), (58, 64), (16, 64)], INK)
    s.polygon([(10, 42), (63, 42), (57, 59), (16, 59)], UMBER)
    s.polygon([(65, 42), (71, 38), (63, 57), (59, 60)], IRON)
    for y in [44, 51]:
        s.rect(16, y, 57, y+4, OAK)
        s.line(25, y, 55, y, HONEY)
        s.line(24, y+3, 31, y+3, UMBER)
    s.rect(7, 38, 65, 43, SLATE)
    s.rect(8, 39, 64, 40, GREY)
    s.line(8, 38, 63, 38, SILVER)
    s.line(65, 38, 71, 35, GREY)
    s.line(65, 39, 71, 36, SLATE)
    for side in [-1, 1]:
        x = 36 + side*22
        for i in range(7):
            s.line(x+i-3, 41, x+i-3-side*5, 59, [INK, GREY, IRON, IRON, SLATE, SLATE, INK][i])
        bolt(s, x, 42)
        bolt(s, x-side*4, 55)
    gem(s, 36, 51, 8, BARK)
    gem(s, 36, 51, 7, HONEY)
    gem(s, 36, 51, 6, WINE)
    s.line(33, 55, 39, 47, IVORY)
    s.line(34, 55, 40, 47, HONEY)
    s.contour([(34, 47), (38, 47), (41, 50), (41, 52)], IVORY, close=False)
    for x in [23, 51]:
        for r, color in [(9, INK), (8, SLATE), (7, GREY), (6, SLATE),
                         (5, INK), (3, OAK), (2, HONEY)]:
            s.circle(x, 65, r, color, fill=True)
        s.line(x-5, 60, x-2, 58, SILVER)
        s.rect(x-2, 63, x-1, 64, GOLD)


def bench(s):
    for x in [14, 65]:
        post(s, x, 16, 74)
    for y in [54, 61]:
        plank(s, 16, y, 48)
    plank(s, 7, 49, 66)
    s.line(8, 49, 71, 49, GOLD)
    s.rect(29, 50, 51, 71, PINE)
    s.rect(31, 50, 49, 68, JADE)
    s.line(32, 69, 48, 69, HONEY)
    s.ellipse(34, 58, 46, 65, GOLD)
    s.rect(33, 57, 47, 59, JADE)
    s.line(33, 59, 47, 59, IVORY)
    s.line(37, 65, 43, 65, GOLD)
    for x in [36, 40, 44]:
        s.contour([(x, 57), (x+1, 55), (x, 53)], IVORY, close=False)
    for x, y in [(23, 44), (42, 44)]:
        s.rect(x-8, y-3, x+8, y+3, UMBER)
        s.ellipse(x-8, y-5, x+8, y, HONEY)
        for dx, dy in [(-4, -3), (4, -3), (0, -7)]:
            s.circle(x+dx, y+dy, 4, OAK, fill=True)
            s.circle(x+dx, y+dy, 3, GOLD if x == 23 else SCARLET, fill=True)
            s.line(x+dx-2, y+dy-1, x+dx, y+dy-2, IVORY)
        s.rect(x-8, y-1, x+8, y, HONEY)
        s.line(x-7, y+2, x+6, y+2, OAK)
    s.ellipse(54, 37, 64, 48, PINE)
    s.ellipse(54, 38, 61, 45, JADE)
    s.rect(57, 33, 60, 35, RED)
    s.rect(56, 35, 61, 37, HONEY)
    s.line(56, 39, 55, 41, AQUA)
    # 帘檐、金边和成对的小灯笼。
    s.rect(12, 8, 67, 12, BARK)
    s.line(12, 8, 67, 8, HONEY)
    for i in range(7):
        x, top = 5+i*10, 12+i*8
        base, light, shade = (RED, SCARLET, WINE) if i%2 == 0 else (GOLD, IVORY, OAK)
        s.polygon([(top, 10), (top+7, 10), (x+9, 23), (x+9, 28),
                   (x+7, 31), (x+2, 31), (x, 28), (x, 23)], shade)
        s.polygon([(top, 10), (top+6, 10), (x+8, 22), (x, 22)], base)
        s.line(top+1, 11, x+1, 21, light)
        s.rect(x+1, 24, x+8, 28, base)
        s.line(x+2, 29, x+7, 29, HONEY)
    s.line(5, 23, 74, 23, HONEY)
    for x in [10, 69]:
        s.rect(x-2, 31, x+2, 35, UMBER)
        s.ellipse(x-5, 33, x+5, 44, WINE)
        s.ellipse(x-5, 34, x+3, 42, RED)
        s.ellipse(x-3, 34, x+1, 42, SCARLET)
        s.line(x-2, 36, x-2, 39, GOLD)
        s.line(x-3, 44, x+3, 44, HONEY)
        s.rect(x-1, 45, x+1, 47, RED)


def sign(s):
    post(s, 39, 16, 74)
    for d, y in [(1, 22), (-1, 39)]:
        root, tip = 40-d*21, 40+d*28
        s.polygon([(root, y), (tip-9*d, y), (tip, y+7), (tip-9*d, y+14),
                   (root, y+14)], BARK)
        s.polygon([(root+d, y+1), (tip-9*d, y+1), (tip-2*d, y+7), (tip-9*d, y+12),
                   (root+d, y+12)], OAK)
        s.line(root+d, y+1, tip-9*d, y+1, GOLD)
        s.line(tip-9*d, y+1, tip-2*d, y+7, HONEY)
        s.line(root+d, y+3, root+d*8, y+3, HONEY)
        s.line(root+2*d, y+10, tip-14*d, y+10, UMBER)
        s.line(root+6*d, y+10, root+11*d, y+9, UMBER)
        s.line(40+d*6, y+4, 40+d*10, y+4, HONEY)
        for dx in [-1, 0, 1]:
            s.contour([(tip-(12+dx)*d, y+3), (tip-(7+dx)*d, y+7),
                       (tip-(12+dx)*d, y+11)], IVORY, close=False)
        for x in [root+4*d, 40]:
            bolt(s, x, y+6)
    s.polygon([(40, 53), (49, 54), (54, 59), (65, 60), (60, 62),
               (62, 65), (53, 63), (47, 58), (37, 59), (30, 66),
               (18, 67), (23, 63), (20, 61), (28, 61)], PINE)
    s.polygon([(39, 54), (48, 54), (53, 59), (60, 60), (52, 61),
               (46, 56), (35, 58), (29, 64), (23, 65), (24, 63), (29, 62)], JADE)
    s.line(28, 62, 35, 56, AQUA)
    gem(s, 39, 56, 4, JADE)
    gem(s, 38, 55, 2, AQUA)
    for x in [24, 45]:
        s.ellipse(x, 69, x+10, 74, SLATE)
        s.ellipse(x+1, 69, x+7, 72, GREY)
        s.line(x+2, 70, x+5, 69, SILVER)


def mirror(s):
    pedestal(s, 16, 62, 48)
    s.polygon([(25, 65), (32, 59), (36, 49), (44, 49), (48, 59), (55, 65)], BARK)
    s.polygon([(29, 64), (34, 60), (37, 49), (43, 49), (46, 61), (50, 64)], OAK)
    s.line(37, 54, 34, 61, GOLD)
    s.line(33, 62, 30, 64, HONEY)
    for r, color in [(24, BARK), (23, OAK), (22, HONEY), (21, BARK), (18, OAK),
                     (17, GOLD), (16, PINE), (15, JADE)]:
        s.circle(40, 31, r, color, fill=True)
    for x, y in [(9, 17), (17, 9), (14, 14)]:
        for a, b in [(-1, -1), (-1, 1), (1, -1), (1, 1)]:
            gem(s, 40+x*a, 31+y*b, 2, OAK)
            gem(s, 40+x*a-1, 31+y*b-1, 1, GOLD)
    for x, y in [(40, 9), (18, 31), (62, 31), (40, 53)]:
        gem(s, x, y, 7, BARK)
        gem(s, x, y, 6, HONEY)
        gem(s, x-1, y-1, 4, GOLD)
        gem(s, x, y, 4, PINE)
        gem(s, x, y, 3, AQUA)
        gem(s, x-1, y-1, 1, IVORY)
    # 天光掠过斑驳的镜面。
    s.ellipse(26, 17, 50, 41, AQUA)
    s.polygon([(26, 29), (39, 17), (45, 18), (27, 36)], MINT)
    s.polygon([(29, 39), (49, 20), (51, 23), (31, 41)], MINT)
    s.line(33, 42, 51, 24, IVORY)
    s.polygon([(38, 45), (51, 33), (49, 39), (43, 45)], AQUA)
    spark(s, 34, 22)
    spark(s, 48, 37)
    for x in [13, 67]:
        s.line(x, 34, x, 45, GOLD)
        gem(s, x, 45, 3, HONEY)
        gem(s, x-1, 44, 1, IVORY)
        s.rect(x-2, 48, x+2, 54, WINE)
        s.rect(x-1, 48, x, 53, RED)


def cache(s):
    # 有封蜡与铜扣的扁木匣。
    s.polygon([(19, 48), (25, 41), (61, 41), (65, 46), (65, 66), (58, 73), (19, 73)], BARK)
    s.polygon([(20, 48), (26, 42), (61, 42), (64, 46), (58, 50)], OAK)
    for y in [49, 58, 65]:
        plank(s, 20, y, 39)
        s.line(59, y, 64, y-4, HONEY)
        s.line(59, y+2, 63, y-1, UMBER)
    s.rect(20, 55, 58, 58, BARK)
    s.line(21, 55, 57, 55, HONEY)
    for x in [23, 50]:
        s.rect(x, 49, x+5, 71, BARK)
        s.rect(x+1, 49, x+4, 70, OAK)
        s.rect(x+1, 50, x+3, 69, HONEY)
        s.polygon([(x, 49), (x+5, 42), (x+9, 42), (x+5, 49)], GOLD)
        for y in [52, 66]:
            bolt(s, x+2, y)
    s.rect(34, 52, 44, 63, BARK)
    s.rect(35, 53, 43, 62, HONEY)
    s.line(35, 54, 42, 54, GOLD)
    s.circle(39, 58, 5, WINE, fill=True)
    s.circle(38, 57, 4, RED, fill=True)
    gem(s, 38, 57, 3, GOLD)
    gem(s, 38, 57, 1, IVORY)
    for x, y in [(18, 72), (61, 72), (26, 74)]:
        for d, h in [(-1, 9), (1, 7)]:
            s.polygon([(x, y), (x+d*10, y-h), (x+d*4, y-h+1)], PINE)
            s.line(x, y, x+d*9, y-h, JADE)
            s.line(x+d*6, y-h+2, x+d*8, y-h, AQUA)


def lumber(s):
    # 未捆扎的松柴堆，火焰由地图按事件状态叠加。
    for x, y in [(18, 65), (36, 65), (53, 65), (25, 52), (43, 52), (34, 39)]:
        s.polygon([(x-6, y-7), (x+9, y-13), (x+15, y-12), (x+19, y-7),
                   (x+19, y), (x+5, y+7)], BARK)
        s.polygon([(x-5, y-7), (x+9, y-12), (x+14, y-11), (x+17, y-7),
                   (x+7, y-2)], UMBER)
        s.line(x-2, y-7, x+11, y-12, OAK)
        s.line(x+5, y-5, x+14, y-8, OAK)
        s.line(x+8, y+1, x+13, y-1, UMBER)
        for r, color in [(9, BARK), (8, UMBER), (7, OAK), (6, HONEY), (4, OAK), (3, HONEY)]:
            s.circle(x, y, r, color, fill=True)
        s.line(x-6, y-2, x-3, y-5, GOLD)
        s.line(x, y+1, x+2, y-1, OAK)
        s.line(x+2, y+4, x+5, y+5, UMBER)
    for x, y in [(23, 68), (36, 40), (56, 68)]:
        s.line(x-2, y-2, x, y+1, UMBER)
        s.line(x, y+1, x+1, y+1, BARK)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    REVIEW.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (400, 240), "#576862")
    for i, (draw, radius) in enumerate([
        (sluice, 31), (bridge_kit, 31), (totem, 24), (survivor, 23), (supplies, 28),
        (brazier, 19), (well, 29), (ore_cart, 32), (bench, 32), (sign, 18),
        (mirror, 25), (cache, 26), (lumber, 27), (brazier_cold, 19),
    ]):
        s = Sprite(80, 80)
        draw(s)
        s.outline(INK)
        name = draw.__name__.replace("_", "-")
        prop = s.composite()
        assert len(s.used_colors()) <= 16
        shadow = Sprite(80, 80)
        shadow.ellipse(40-radius, 69, 41+radius, 77, (18, 22, 35, 102))
        shadow.ellipse(45-radius, 71, 36+radius, 76, (18, 22, 35, 165))
        sprite = Image.alpha_composite(shadow.composite(), prop)
        sprite.save(OUT / f"{name}.png")
        sprite.resize((320, 320), Image.Resampling.NEAREST).save(REVIEW / f"{name}.png")
        sheet.paste(sprite, (i%5*80, i//5*80), sprite)
    sheet.resize((800, 480), Image.Resampling.NEAREST).save(REVIEW / "props.png")
