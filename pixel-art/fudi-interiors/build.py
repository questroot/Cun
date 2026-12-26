"""Redraw the six 320 x 144 interior backdrops. Native art is scaled 4x in Fudi."""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

root = Path(__file__).resolve().parents[2]
assets = root / "card-demo/assets/fudi/interiors"
previews = root / ".local/fudi-interiors/art"
for folder in (assets, previews):
    folder.mkdir(parents=True, exist_ok=True)

ink, shade, dark, clay, wood, oak, honey, gold, paper, snow = range(10)
wine, red, orange, yellow, fir, leaf, mint, blue, teal, ice = range(10, 20)
base = """171421 28202f 422b37 623c39 86513c b96e48 de9958 ffc868 ffe4a6 fff6d9
742f36 bb4334 ff7936 fff573 215152 3b805f 96c95e 334262 45869a 89dfda"""
floors = {
    "grove": "312332 513235 75473c 955a45 a8674d bc7f50",
    "post": "242335 32334a 414058 4f5067 5d6174 74798a",
    "chamber": "111e31 21293d 2c384e 3b4753 475871 5b6881",
    "quarry": "2a1f29 3d2930 50363b 5d4247 765050 91615a",
    "hoist": "231e2f 322835 423849 534451 715661 93685f",
    "archive": "161631 222247 2d2d59 393a70 4b4f86 62669e 908edd bcadff e0e2ff",
}


def disk(x, y, rad, color):
    s.circle(x, y, rad, color, fill=True)


def lantern(x, y, cold=False):
    stem, body, edge = (17, 18, 19) if cold else (wine, red, orange)
    r(x - 1, 0, x, y, ink)
    r(x - 4, y - 2, x + 4, y + 15, ink)
    r(x - 2, y + 14, x + 1, y + 19, stem)
    r(x - 3, y + 13, x + 3, y + 13, honey)
    e(x - 6, y, x + 6, y + 12, stem)
    e(x - 5, y, x + 4, y + 10, body)
    e(x - 4, y + 1, x + 1, y + 10, edge)
    r(x - 2, y + 2, x, y + 8, snow if cold else gold)
    r(x - 4, y - 1, x + 4, y - 1, gold)


def window(x, sky, light):
    r(x - 16, 9, x + 16, 44, ink)
    r(x - 15, 10, x + 15, 40, wood)
    r(x - 13, 12, x + 13, 39, sky)
    r(x - 13, 12, x + 13, 22, light)
    for dx in range(-12, 14, 6):
        r(x + dx, 12, x + dx + 1, 39, dark)
    for dy in (16, 34):
        l(x - 13, dy, x + 13, dy, clay)
    r(x - 17, 40, x + 17, 42, clay)
    l(x - 17, 40, x + 17, 40, honey)


def shelves(x, y, count, mail=False):
    end = x + count * 12
    r(x - 2, y - 3, end + 2, y + 36, ink)
    r(x - 1, y - 2, end, y + 34, clay)
    l(x - 1, y - 2, end, y - 2, honey)
    for row in range(3):
        sy = y + row * 11
        for sx in range(x, end, 12):
            r(sx, sy, sx + 10, sy + 8, dark)
            l(sx, sy, sx + 10, sy + 1, ink)
            if mail:
                color = rng.choice((clay, wood, oak))
                r(sx + 1, sy + 2, sx + 9, sy + 7, color)
                r(sx + 3, sy + 3, sx + 6, sy + 4, paper)
                r(sx + 4, sy + 5, sx + 5, sy + 6, dark)
            else:
                for dx in (1, 4, 7):
                    h = rng.randrange(3)
                    r(sx + dx, sy + 1 + h, sx + dx + 1, sy + 8, rng.choice([teal, red, oak, fir, blue, wood]))
                    l(sx + dx, sy + 2 + h, sx + dx + 1, sy + 2 + h, honey)
        l(x, sy + 9, end, sy + 9, wood)
    r(x - 1, y + 33, end, y + 33, wood)


def box(x, y, w, h, ribbon=False):
    e(x - 2, y - 4, x + w + 3, y + 2, 20)
    r(x, y - h, x + w, y, ink)
    r(x + 1, y - h + 2, x + w - 1, y - 1, wood)
    r(x + 2, y - h + 2, x + w - 3, y - 3, oak)
    r(x + 1, y - h + 1, x + w - 1, y - h + 3, honey)
    if ribbon:
        r(x + w//2 - 1, y - h, x + w//2 + 1, y - 1, gold)
        r(x + 1, y - h//2 - 1, x + w - 1, y - h//2, gold)
        r(x + w//2 - 1, y - h//2 - 1, x + w//2 + 1, y - h//2 + 1, red)
    else:
        l(x, y - 1, x + w - 1, y - h + 3, clay)
        l(x, y - 2, x + w - 1, y - h + 2, honey)


def floor(name):
    # Taller shadow seams at the walls and along the front sill.
    r(0, 0, 319, 143, 20)
    for y in range(4, 58, 8):
        for x in range(-12 if y % 16 == 4 else 0, 320, 24):
            c = rng.choice([21, 22])
            r(x, y, x + 22, y + 6, c)
            l(x, y, x + rng.randint(7, 20), y, c + 1)
    r(0, 1, 319, 6, ink)
    r(0, 2, 319, 3, clay)
    r(0, 50, 319, 57, ink)
    r(0, 51, 319, 54, 21)
    plank = name == "grove"
    for y in range(58, 144, 7 if plank else 12):
        step = 48 if plank else 24
        for x in range(-step//2 if y % 8 < 4 else 0, 320, step):
            c = rng.choice([22, 23, 23, 23, 24])
            if y == 58 or x < 12 or x > 295:
                c -= 1
            r(x, y, x + step - 1, y + (6 if plank else 11), 21)
            r(x + 1, y, x + step - 1, y + (5 if plank else 10), c)
            l(x + 2, y, x + rng.randrange(8, step), y, c + 1)
            dx = x + rng.randrange(3, step - 9)
            l(dx, y + 3, dx + (7 if plank else 3), y + 3, c - 1)
            if plank:
                l(dx + 3, y + 4, dx + 12, y + 4, c + 1)
    for x in (0, 307):
        r(x, 0, x + 12, 143, ink)
        r(x + 2, 0, x + 9, 143, 21)
        r(x + 3, 0, x + 4, 143, 23)
        for y in (11, 49, 93, 132):
            r(x, y, x + 12, y + 5, ink)
            r(x + 1, y + 1, x + 11, y + 3, wood)
            r(x + 2, y + 1, x + 8, y + 1, honey)
            r(x + 5, y + 2, x + 7, y + 3, gold)
    r(0, 140, 319, 143, ink)
    r(14, 140, 305, 140, 25)


def table(x, y, half):
    e(x - half - 2, y - 6, x + half + 2, y + 2, 20)
    for dx in (-half + 2, half - 5):
        r(x + dx, y - 8, x + dx + 3, y, ink)
        l(x + dx + 1, y - 7, x + dx + 1, y - 2, wood)
    r(x - half, y - 16, x + half, y - 4, ink)
    r(x - half + 1, y - 15, x + half - 1, y - 6, wood)
    r(x - half + 1, y - 15, x + half - 1, y - 8, oak)
    r(x - half + 2, y - 15, x + half - 3, y - 14, honey)
    l(x - half, y - 9, x + half, y - 9, honey)


def guest(x, y, coat, light):
    r(x - 8, y - 28, x + 8, y - 14, ink)
    r(x - 7, y - 24, x + 7, y - 14, coat)
    r(x - 6, y - 22, x - 3, y - 14, light)
    r(x + 5, y - 22, x + 7, y - 14, light)
    disk(x, y - 30, 8, ink)
    disk(x, y - 38, 4, ink)
    r(x - 4, y - 36, x + 3, y - 36, light)
    r(x - 5, y - 31, x + 5, y - 23, honey)
    r(x - 4, y - 31, x + 3, y - 24, paper)
    for dx in (-3, 2):
        l(x + dx, y - 29, x + dx, y - 27, ink)
        l(x + dx - 1, y - 26, x + dx, y - 26, orange)
    r(x - 5, y - 34, x + 1, y - 32, dark)
    table(x, y, 24)
    for dx in (-7, 6):
        r(x + dx, y - 17, x + dx + 2, y - 15, paper)
    e(x - 4, y - 14, x + 5, y - 11, dark)
    e(x - 4, y - 15, x + 4, y - 12, snow)
    r(x + 12, y - 18, x + 16, y - 13, ice)
    l(x + 12, y - 18, x + 16, y - 18, fir)


def kitchen():
    for x in (53, 104, 216, 267):
        window(x, teal, ice)
    for x in (23, 79, 129, 191, 241, 297):
        lantern(x, 8 if x % 3 else 16)
    for x in (57, 263):
        table(x, 62, 29)
        for dx in (-17, 0, 17):
            cx = x + dx
            e(cx - 8, 44, cx + 8, 52, clay)
            e(cx - 8, 43, cx + 7, 49, honey)
            for ox, oy in [(-4, 0), (3, -1), (0, 2)]:
                disk(cx + ox, 42 + oy, 4, wine if x > 160 else fir)
                disk(cx + ox, 41 + oy, 3, red if x > 160 else leaf)
                r(cx + ox - 2, 39 + oy, cx + ox, 40 + oy, orange if x > 160 else mint)
    r(141, 3, 179, 35, ink)
    for y in range(6, 33, 5):
        for x in range(142, 179, 9):
            r(x, y, x + 7, y + 3, clay)
    r(135, 37, 185, 62, ink)
    r(137, 40, 183, 60, 21)
    for x in (142, 178):
        r(x - 2, 41, x + 2, 58, wood)
        r(x - 3, 44, x + 3, 46, honey)
    for x in range(151, 171, 4):
        poly([(x - 3, 56), (x + 1, rng.randrange(39, 48)), (x + 3, 57)], orange)
        r(x - 1, 51, x + 1, 56, yellow)
    e(138, 24, 182, 44, ink)
    e(141, 25, 178, 40, blue)
    e(137, 22, 183, 34, ice)
    e(139, 23, 181, 32, ink)
    e(141, 25, 179, 32, gold)
    for x in (148, 159, 171):
        e(x - 2, 27, x + 3, 30, leaf)
        for y in range(8, 23):
            dx = round(math.sin(y * .44 + x) * 2)
            r(x + dx, y, x + dx + 1, y, paper)
    for x in (15, 284):
        box(x, 134, 19, 19)
        box(x, 117, 15, 14)
    guest(74, 111, 14, 15)
    guest(246, 111, 10, 11)


def letter(x, y):
    r(x - 8, y - 5, x + 8, y + 5, dark)
    r(x - 7, y - 4, x + 7, y + 4, paper)
    l(x - 7, y - 4, x, y + 1, oak)
    l(x, y + 1, x + 7, y - 4, oak)
    disk(x, y + 1, 2, red)
    s.px(x, y, gold)


def post():
    for x in (25, 210):
        shelves(x, 17, 7, True)
        table(x + 42, 62, 20)
        letter(x + 42, 46)
    for x in (119, 201):
        lantern(x, 10)
    shelves(135, 17, 4)
    r(130, 55, 190, 58, dark)
    r(133, 54, 187, 55, honey)
    table(70, 111, 28)
    for x in (55, 60, 65):
        letter(x, 94)
    r(81, 89, 87, 99, ink)
    l(83, 91, 94, 76, snow)
    l(84, 88, 91, 77, paper)
    l(84, 90, 96, 77, ice)
    for x in (237, 258, 279):
        box(x, 116, 21, 22, True)
    box(247, 95, 28, 20, True)


def chamber():
    for x in (22, 92, 167, 237):
        shelves(x, 14, 5)
    for x in (85, 160, 230):
        lantern(x, 18, True)
    for x in (28, 239):
        for y in (75, 106, 134):
            box(x, y, 30, 29, True)
            box(x + 29, y, 23, 24, True)
    table(160, 89, 30)
    for dx in (-13, -6, 4):
        letter(160 + dx, 72 + dx // 4)
    r(177, 61, 180, 77, snow)
    e(177, 55, 180, 61, orange)
    l(178, 57, 178, 60, yellow)


def valve(x, y):
    box(x - 13, y, 26, 24)
    for radius, color in ((14, ink), (12, honey), (11, red), (9, 20)):
        disk(x, y - 21, radius, color)
    for t in range(6):
        dx, dy = round(math.cos(t * math.pi / 3) * 11), round(math.sin(t * math.pi / 3) * 11)
        l(x, y - 21, x + dx, y - 21 + dy, orange)
        l(x + 1, y - 21, x + 1 + dx, y - 21 + dy, red)
    disk(x, y - 21, 4, clay)
    disk(x - 1, y - 22, 3, gold)


def forge(up):
    for x in (33, 84, 200):
        r(x, 0, x + 13, 58, ink)
        r(x + 1, 0, x + 9, 55, wood)
        r(x + 2, 0, x + 5, 55, oak)
        for y in (12, 43):
            r(x - 2, y, x + 15, y + 6, blue)
            r(x - 1, y, x + 14, y + 1, teal)
            r(x + 2, y, x + 5, y + 1, gold)
    r(225, 4, 295, 67, ink)
    r(230, 5, 290, 63, blue)
    r(234, 5, 286, 63, 20)
    for x in (240, 280):
        for y in range(2, 56, 7):
            r(x - 1, y, x + 2, y + 5, oak, fill=False)
            l(x, y + 3, x, y + 7, honey)
    table(260, 74, 34)
    for x in (233, 245, 257, 269, 281):
        poly([(x, 65), (x + 6, 65), (x + 10, 70), (x + 4, 70)], gold)
    for dy in (0, 9):
        tip = 32 + dy if up else 18 + dy
        for y in range(4):
            l(251, tip + y, 260, tip + y + (7 if up else -7), gold)
            l(260, tip + y + (7 if up else -7), 269, tip + y, gold)
    r(115, 6, 178, 62, ink)
    r(119, 6, 174, 60, 22)
    for y in range(7, 60, 9):
        for x in range(119, 175, 14):
            r(x, y, x + 12, y + 7, clay)
            l(x, y, x + 12, y, wood)
    for x in (114, 173):
        r(x, 5, x + 5, 63, ink)
        r(x, 5, x + 3, 62, blue)
        l(x, 5, x, 61, teal)
        for y in (7, 25, 54):
            r(x - 1, y, x + 5, y + 3, wood)
            r(x + 1, y, x + 3, y + 1, honey)
    if up:
        r(126, 0, 166, 51, ink)
        r(134, 0, 158, 26, blue)
        r(138, 0, 143, 26, teal)
        r(123, 23, 169, 34, blue)
        r(123, 23, 169, 25, ice)
        r(126, 52, 166, 57, blue)
        r(131, 49, 161, 52, orange)
        r(133, 48, 159, 50, yellow)
        valve(75, 91)
        valve(184, 91)
    else:
        e(124, 11, 170, 56, ink)
        r(124, 32, 170, 56, ink)
        for x in range(129, 168, 4):
            poly([(x - 2, 54), (x, rng.randrange(19, 42)), (x + 6, 54)], red)
            poly([(x - 1, 54), (x + 1, rng.randrange(28, 45)), (x + 4, 54)], orange)
            r(x - 1, rng.randrange(42, 49), x + 2, 54, yellow)
        for x in range(129, 168, 9):
            r(x, 37, x + 2, 56, ink)
            l(x, 38, x, 54, wine)
        valve(60, 80)
    for x in (21, 277):
        box(x, 135, 23, 20)
        box(x, 118, 18, 16)


def archive():
    for x in (22, 202):
        shelves(x, 14, 8)
    for x in (19, 123, 197, 301):
        lantern(x, 9, True)
    for rad, color in ((39, ink), (36, 25), (34, 20), (32, 26), (31, 21)):
        disk(160, 28, rad, color)
    for t in range(16):
        x = round(160 + 26 * math.sin(t * math.pi / 8))
        y = round(28 + 26 * math.cos(t * math.pi / 8))
        disk(x, y, 2 if t % 4 == 0 else 1, 28)
        l(x, y, 160, 28, 24)
    disk(160, 28, 17, 20)
    disk(160, 28, 15, 26)
    disk(160, 28, 14, 22)
    disk(160, 28, 11, 28)
    disk(164, 24, 10, 22)
    for x in (153, 164):
        r(x, 65, x + 2, 139, 21)
        l(x, 65, x, 139, 26)
    r(158, 59, 162, 139, 25)
    l(160, 57, 160, 139, ice)
    for y in (68, 92, 116):
        poly([(160, y - 6), (164, y), (160, y + 6), (156, y)], ice)
        l(160, y - 4, 160, y + 4, snow)
    for x, y, sign in [(48, 102, "moon"), (121, 77, "star"), (109, 124, "sun")]:
        for cx in (x, 320 - x):
            for radius, color in ((17, 20), (15, 26), (14, 22), (13, 21)):
                e(cx - radius, y - radius + 3, cx + radius, y + radius - 3, color)
            c = ice if cx > 160 else gold
            if sign == "moon":
                disk(cx, y, 7, c)
                disk(cx + 3, y - 2, 6, 21)
            elif sign == "sun":
                disk(cx, y, 5, c)
                for dx, dy in ((9, 0), (0, 9), (6, 6), (-6, 6)):
                    for d in (-1, 1):
                        disk(cx + dx * d, y + dy * d, 1, c)
            else:
                poly([(cx, y + 10), (cx - 4, y), (cx, y - 10), (cx + 4, y)], c)
                poly([(cx + 9, y), (cx, y - 3), (cx - 9, y), (cx, y + 3)], c)


for name, colors in floors.items():
    rng = random.Random(name)
    s = Sprite(320, 144, palette=["#" + c for c in (base + " " + colors).split()])
    r, l, e, poly = s.rect, s.line, s.ellipse, s.polygon
    floor(name)
    if name == "grove":
        kitchen()
    elif name == "post":
        post()
    elif name == "chamber":
        chamber()
    elif name == "archive":
        archive()
    else:
        forge(name == "hoist")
    s.save_png(assets / f"{name}.png")
    s.save_png(previews / f"{name}.png", scale=4)
    print(name, s.stats(print_=False))
