"""Draw Fudi's six chest states on the 64 px in-game grid."""
from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "card-demo/assets/fudi/ecology/chests"
REVIEW = ROOT / ".local/fudi-look-chest"
INK, TEA, COPPER, BRASS, GOLD, CREAM = (
    "#21131d", "#633620", "#9f5929", "#d88e36", "#ffbf51", "#ffe799")
CLAY = ("#471922", "#7a2430", "#b73732", "#ef6751")
VIOLET = ("#301d45", "#552669", "#863aa1", "#c576d6")
JADE = ("#164954", "#268977", "#70edcc")
AMETHYST = ("#532670", "#ae4eda", "#fbacf7")


def rivet(s, x, y):
    s.rect(x-1, y-1, x+1, y+1, TEA)
    s.rect(x-1, y-1, x, y, BRASS)
    s.px(x-1, y-1, CREAM)


def body(s, wood):
    shade, base, mid, light = wood
    # Foreshortened right side, framed by the two bronze feet.
    s.polygon([(44, 40), (56, 30), (56, 50), (44, 60)], INK)
    s.polygon([(45, 40), (55, 32), (55, 49), (45, 57)], shade)
    for y in (42, 48, 54):
        s.line(46, y, 54, y-7, base)
        s.line(46, y+2, 54, y-5, INK)
    s.line(55, 34, 55, 49, COPPER)
    s.line(45, 57, 55, 49, COPPER)
    s.line(45, 58, 55, 50, TEA)
    s.ellipse(48, 41, 53, 48, INK)
    s.ellipse(49, 42, 52, 47, COPPER)
    s.rect(50, 43, 51, 46, shade)
    s.line(49, 45, 49, 43, BRASS)
    s.line(46, 55, 55, 48, BRASS)
    s.line(54, 47, 54, 50, COPPER)
    s.line(48, 40, 52, 37, COPPER)
    s.px(50, 42, GOLD)
    # Warm red lacquer or purple heartwood. The lid casts a lip shadow.
    s.polygon([(7, 34), (44, 40), (44, 60), (7, 54)], shade)
    for y in (39, 45):
        s.polygon([(9, y), (42, y+5), (42, y+9), (9, y+4)], base)
        s.line(10, y, 38, y+4, mid)
        s.line(11, y+1, 23, y+3, mid)
    s.line(13, 45, 18, 46, light)
    s.line(31, 49, 35, 49, mid)
    s.line(37, 46, 32, 45, shade)
    s.line(16, 42, 19, 43, shade)
    for y, color in enumerate([INK, BRASS, COPPER, TEA], 50):
        s.line(8, y, 44, y+6, color)
    for x, y in [(8, 35), (39, 40)]:
        s.rect(x-1, y, x+5, y+17, INK)
        s.rect(x, y, x+4, y+17, TEA)
        s.rect(x, y+1, x+3, y+16, COPPER)
        s.line(x, y+4, x, y+12, BRASS)
        s.line(x+2, y+7, x+2, y+10, TEA)
        s.polygon([(x-1, y+15), (x+2, y+11), (x+5, y+14), (x+5, y+19), (x-1, y+18)], COPPER)
        s.contour([(x-1, y+17), (x-1, y+15), (x+2, y+11), (x+5, y+14)], GOLD, close=False)
        rivet(s, x+2, y+15)
        s.line(x, y+17, x+4, y+18, TEA)
        s.line(x+1, y+5, x+1, y+10, BRASS)
        s.px(x, y+9, CREAM)
        s.line(x+2, y+4, x+4, y+4, TEA)
        s.line(x+3, y+7, x+3, y+10, TEA)
    s.line(15, 51, 23, 52, GOLD)
    s.line(28, 54, 33, 54, TEA)
    s.line(30, 46, 34, 46, mid)
    s.line(33, 52, 36, 52, mid)
    s.line(44, 42, 44, 58, TEA)
    s.line(45, 42, 45, 57, COPPER)


def domed_lid(s, wood):
    shade, base, mid, light = wood
    s.polygon([(7, 34), (8, 28), (11, 22), (15, 18), (21, 17),
               (51, 22), (55, 25), (56, 31), (44, 41)], base)
    for y, color in [(22, light), (23, light), (24, mid), (25, mid),
                     (26, mid), (27, shade), (28, mid), (31, shade)]:
        s.line(12, y, 44, y+5, color)
    s.line(15, 20, 45, 25, mid)
    s.line(21, 18, 47, 22, light)
    s.line(17, 23, 24, 24, GOLD if wood == CLAY else CREAM)
    s.line(31, 27, 35, 28, light)
    s.line(20, 30, 24, 31, mid)
    s.line(32, 30, 38, 31, mid)
    s.line(31, 23, 36, 24, base)
    s.line(18, 23, 31, 25, light)
    s.line(21, 18, 28, 19, light)
    s.polygon([(43, 40), (44, 33), (47, 27), (51, 23), (55, 25), (56, 31)], INK)
    s.polygon([(46, 36), (48, 30), (52, 25), (54, 27), (55, 31)], shade)
    s.contour([(47, 34), (49, 29), (52, 26), (54, 28)], base, close=False)
    for x, y in [(7, 34), (37, 39)]:
        s.polygon([(x-1, y), (x, y-7), (x+3, y-13), (x+9, y-17), (x+15, y-17),
                   (x+16, y-15), (x+10, y-10), (x+7, y-5), (x+6, y+2)], INK)
        s.polygon([(x, y), (x+1, y-7), (x+4, y-12), (x+9, y-16), (x+15, y-16),
                   (x+10, y-11), (x+6, y-5), (x+5, y+1)], COPPER)
        s.polygon([(x+1, y-5), (x+4, y-12), (x+9, y-16), (x+14, y-16),
                   (x+8, y-11), (x+5, y-5)], BRASS)
        s.contour([(x, y-1), (x+1, y-7), (x+4, y-12), (x+9, y-16), (x+13, y-16)], GOLD, close=False)
        s.line(x+2, y-8, x+6, y-7, GOLD)
        s.line(x+2, y-9, x+5, y-9, CREAM)
        rivet(s, x+3, y-4)
        rivet(s, x+9, y-13)
        s.line(x+6, y-5, x+11, y-12, TEA)
        s.line(x+4, y-6, x+9, y-12, GOLD)
        s.line(x+5, y-8, x+6, y-9, CREAM)
        s.px(x+11, y-16, CREAM)


def open_lid(s, wood):
    shade, base, mid, light = wood
    s.polygon([(17, 9), (54, 15), (57, 18), (56, 31), (44, 40), (7, 34), (20, 24)], INK)
    s.polygon([(18, 10), (53, 16), (56, 31), (21, 25)], COPPER)
    s.polygon([(20, 12), (51, 17), (53, 29), (23, 24)], shade)
    s.polygon([(21, 13), (50, 18), (51, 25), (23, 21)], base)
    s.line(17, 9, 53, 15, GOLD)
    s.line(20, 12, 51, 17, BRASS)
    s.line(23, 16, 50, 20, mid)
    s.line(22, 19, 51, 24, INK)
    for x, y in [(18, 11), (34, 13), (51, 16)]:
        s.line(x, y, x+3, y+12, TEA)
        s.line(x+1, y, x+4, y+12, BRASS)
        rivet(s, x+1, y)
    s.polygon([(7, 34), (20, 24), (56, 30), (44, 40)], BRASS)
    s.polygon([(11, 33), (21, 26), (52, 31), (43, 38)], INK)
    s.polygon([(21, 27), (50, 31), (44, 36), (21, 33)], shade)
    s.line(24, 29, 44, 32, base)
    s.line(9, 33, 20, 25, CREAM)
    s.line(44, 39, 55, 30, GOLD)
    s.polygon([(17, 9), (20, 9), (55, 14), (57, 18), (54, 16)], BRASS)
    s.line(21, 9, 27, 10, CREAM)
    s.line(18, 9, 37, 12, GOLD)
    s.polygon([(31, 9), (37, 10), (38, 15), (37, 17), (32, 16)], TEA)
    s.polygon([(32, 10), (36, 11), (37, 15), (33, 15)], BRASS)
    s.line(32, 10, 33, 15, GOLD)
    rivet(s, 35, 13)
    s.line(25, 23, 50, 27, TEA)
    s.line(21, 24, 53, 29, GOLD)
    for x, y in [(22, 24), (47, 28)]:
        s.rect(x, y-1, x+4, y+1, TEA)
        s.line(x, y-1, x+3, y-1, BRASS)
        s.line(x+1, y-1, x+1, y, CREAM)


def trim(s, accent):
    for i, color in enumerate([INK, GOLD, TEA, accent[0], accent[0], INK]):
        s.line(7, 32+i, 44, 38+i, color)
    for i, color in enumerate([COPPER, TEA, INK]):
        s.line(45, 39+i, 56, 30+i, color)
    for x, y in [(9, 35), (41, 40)]:
        s.rect(x-3, y-2, x+3, y+2, COPPER)
        s.line(x-3, y-2, x+2, y-2, GOLD)
        rivet(s, x, y)
    # Wing-shaped gold inlay framing the jade / amethyst seal.
    for sign in (-1, 1):
        x, y = (14, 37) if sign==-1 else (36, 41)
        s.polygon([(25, 36), (x, y-2), (x-3*sign, y+1), (x, y+3), (25, 44)], TEA)
        s.line(x, y-2, 25, 37, GOLD)
        s.line(x-2*sign, y, 25, 39, BRASS)
        s.line(x, y+3, 25, 43, COPPER)
        s.px(x, y, CREAM)


def seal(s, accent, opened):
    s.polygon([(25, 31), (32, 39), (30, 47), (25, 52), (19, 46), (18, 38)], INK)
    s.polygon([(25, 33), (31, 39), (29, 46), (25, 50), (20, 45), (19, 38)], COPPER)
    s.contour([(25, 49), (20, 45), (19, 38), (25, 32), (31, 39)], GOLD, close=False)
    s.polygon([(25, 34), (30, 39), (25, 45), (20, 39)], TEA)
    s.polygon([(25, 35), (29, 39), (25, 44), (21, 39)], accent[0])
    if not opened:
        s.polygon([(25, 35), (29, 39), (25, 42), (21, 39)], accent[1])
        s.polygon([(25, 35), (27, 39), (25, 41), (21, 39)], accent[2])
        s.line(23, 38, 25, 36, CREAM)
    s.line(25, 49, 29, 45, BRASS)
    s.line(25, 50, 28, 47, GOLD)
    s.line(20, 40, 20, 42, CREAM)
    s.ellipse(23, 44, 27, 48, GOLD)
    s.rect(24, 45, 26, 46, INK)
    s.line(25, 46, 25, 48, INK)
    if opened:
        s.line(22, 39, 25, 42, accent[1])
        s.line(25, 42, 28, 39, accent[1])
        s.line(24, 36, 22, 38, INK)
        s.line(25, 36, 28, 39, INK)


def bind(s):
    # Hand placed links bend at the lid and along the two upper corners.
    paths = [
        [(17, 19), (16, 23), (18, 28), (20, 33), (25, 39), (30, 45), (34, 49), (39, 52), (44, 54), (49, 52), (53, 48), (54, 44)],
        [(7, 50), (12, 48), (17, 46), (21, 43), (25, 39), (29, 36), (33, 32), (36, 28), (40, 24), (45, 23)]
    ]
    for path in paths:
        for x, y in path:
            s.ellipse(x-3, y-3, x+3, y+3, INK)
        for x, y in path:
            s.ellipse(x-2, y-2, x+2, y+2, BRASS)
            s.rect(x-1, y-1, x+1, y+1, TEA)
            s.line(x-1, y-2, x+1, y-2, CREAM)
            s.line(x+1, y+1, x+2, y+1, COPPER)
        for a, b in zip(path, path[1:]):
            s.line(*a, *b, TEA)
            s.line(a[0]-1, a[1], b[0]-1, b[1], GOLD)
    for x, y in ((17, 19), (54, 44), (7, 50), (45, 23)):
        rivet(s, x, y)


def shards(s):
    for x, y, dx, h in [(17, 21, -6, 7), (41, 25, 9, 9), (22, 22, -2, 11), (36, 24, 2, 12)]:
        tip = x+dx, y-h
        left, right = (x+dx//2-3, y-h//2), (x+dx//2+3, y-h//2)
        s.polygon([(x-2, y+2), left, tip, right, (x+2, y+2)], INK)
        s.polygon([(x, y+1), left, tip, right], AMETHYST[0])
        s.polygon([(x, y), left, tip], AMETHYST[1])
        s.line(*left, *tip, AMETHYST[2])
        s.line(*left, x, y, AMETHYST[2])


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    REVIEW.mkdir(parents=True, exist_ok=True)
    keys = ("normal_closed", "normal_open", "mutated_closed", "mutated_guarding", "mutated_cleared", "mutated_open")
    strip = Image.new("RGBA", (64 * len(keys), 64))
    for i, key in enumerate(keys):
        s = Sprite(64, 64)
        wood = VIOLET if key.startswith("mutated") else CLAY
        accent = AMETHYST if key in ("mutated_closed", "mutated_guarding") else JADE
        opened = key.endswith("_open")
        body(s, wood)
        if opened:
            open_lid(s, wood)
        else:
            domed_lid(s, wood)
        trim(s, accent)
        if key in ("mutated_closed", "mutated_guarding"):
            bind(s)
        if key == "mutated_guarding":
            shards(s)
        seal(s, accent, opened)
        s.outline(INK)
        assert len(s.used_colors()) <= 16
        tile = s.composite()
        strip.paste(tile, (64*i, 0))
        tile.resize((256, 256), Image.Resampling.NEAREST).save(OUT/f"{key}.png")
    strip.save(REVIEW/"chests.png")
    strip.resize((1536, 256), Image.Resampling.NEAREST).save(REVIEW/"chests-4x.png")
