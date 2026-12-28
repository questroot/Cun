"""Small seasonal gardens along Fudi's streets, paths and riverbanks. Roots at (24, 43)."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain/flowers.png"
LEAVES = [
    ("#233c37", "#326246", "#589056", "#94b752", "#c7d977"),
    ("#193839", "#255c4a", "#368361", "#74ae5a", "#b2d76c"),
    ("#493138", "#754334", "#af5936", "#e48b3e", "#ffc762"),
    ("#29394d", "#405264", "#607581", "#a1b9bf", "#eaf6f9"),
]
PETALS = [
    ("#8a3649", "#df6071", "#ffaaa0"), ("#975324", "#f39b2f", "#ffe786"),
    ("#4a477a", "#8571d0", "#d2c1ff"), ("#507779", "#c0e3dd", "#fffbe4"),
]
POTS = [
    ("#342439", "#794334", "#be6440", "#f99c55"),
    ("#332435", "#643932", "#9c573a", "#da9859"),
    ("#152a3f", "#255162", "#388481", "#91ccc2"),
    ("#27233d", "#483761", "#755983", "#b78aa6"),
]


def planter(d, k):
    ink, dark, mid, high = POTS[k]
    w = [10, 9, 14, 11][k]
    for i, color in enumerate([ink, dark, mid]):
        a, b = 24-w+i, 24+w-i
        d.polygon([(a, 31+i), (a+3, 41-i), (a+6, 43-i), (b-6, 43-i),
                   (b-3, 41-i), (b, 31+i)], color)
    d.line([(24-w+3, 34), (24-w+4, 38), (24-w+6, 40)], high, 2)
    d.line([(24+w-2, 34), (24+w-4, 39), (26, 41)], dark, 2)
    d.rectangle((24-w, 31, 24+w, 34), ink)
    d.rectangle((25-w, 31, 23+w, 33), mid)
    d.line((25-w, 32, 25, 32), high)
    d.line((19, 42, 29, 42), ink)
    d.line((20, 41, 28, 41), dark)
    d.line((19, 36, 29, 36), "#f4c66b")
    d.polygon([(24, 35), (27, 37), (24, 40), (21, 37)], dark)
    d.polygon([(24, 35), (26, 37), (24, 39), (22, 37)], "#f4c66b")
    d.point((24, 37), ink)


def bloom(d, x, y, color, small):
    shade, body, light = PETALS[color]
    if small:
        d.line((x-1, y, x+1, y), shade, 2)
        d.line((x, y-1, x, y+1), body)
        d.point((x-1, y), light)
    else:
        d.ellipse((x-3, y-2, x+3, y+3), shade)
        for dx, dy in [(-2, -1), (1, -1), (0, -2), (0, 1), (2, 1), (-2, 1)]:
            d.rectangle((x+dx-1, y+dy-1, x+dx, y+dy), body)
            d.line((x+dx-1, y+dy-1, x+dx, y+dy-1), light)
    d.point((x, y), "#fff295")


def tuft(k, season):
    img = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(img)
    rng = Random(670+k)
    ink, shade, green, sun, tip = LEAVES[season]
    if k in (7, 8, 9) and season == 2:
        ink, shade, green, sun, tip = ("#503a31", "#805434", "#a47d36", "#d1ad52", "#f8df98")
    root = 31 if k < 4 else 43
    if k < 4:
        planter(d, k)
    # Layered fans, long wetland blades and narrow bamboo leaflets.
    spread = [15, 12, 17, 15, 18, 17, 14, 16, 17, 17, 14, 15][k]
    height = [16, 21, 13, 19, 20, 11, 16, 30, 22, 13, 24, 15][k]
    heads = []
    for i in range(20):
        x = 24+rng.randint(-spread+5, spread-5)
        y = root-rng.randint(0, 4)
        dx = rng.randint(-spread, spread)
        h = rng.randint(height//2, height)
        u = 24+dx
        v = max(4, root-h+abs(dx)//3)
        mid = (x+u)//2, (y+v)//2-3
        if i < 8:
            heads.append((u, max(4, v-3)))
        if k in (1, 6, 7, 8, 10):
            d.line([(x, y), mid, (u, v)], shade, 2)
            d.line([mid, (u, v)], sun if i % 3 else tip)
        if k in (1, 4, 10):
            d.line([(x, y), mid, (u, v)], ink)
            for j in range(1, 6):
                a, b = x+(u-x)*j//6, y+(v-y)*j//6
                tail = a + (-1 if j%2 else 1)*(7-j//2)
                d.polygon([(a, b), (tail, b-4), ((tail+a)//2, b)], shade)
                d.line((a, b-1, tail, b-4), [green, sun, tip][(i+j)%3])
        else:
            width = 1 if k in (7, 8) else 3
            a, b = mid
            d.polygon([(x, y), (a-width, b+1), (u, v), (a+width, b)], ink)
            d.polygon([(x, y-1), (a-width+1, b), (u, v), (a+width-1, b)], shade if i%2 else green)
            d.line([(a, b), (u, v)], sun if i%3 else tip)
            if k not in (7, 8):
                d.line((a, b, x, y-1), green)
    if k in (7, 8):
        for i, (x, y) in enumerate([(11, 15), (18, 10), (23, 18), (29, 6), (36, 12)]):
            if k == 8:
                y += 7
            if season == 0:
                y += 4
            dx = -2 if x < 24 else 2
            d.line((x, y+3, x-dx*2, root-2), green)
            d.line((x, y+5, x+dx, y-2), shade, 3)
            d.line((x-1, y+4, x+dx-1, y-2), tip if k == 8 or season == 3 else ("#e7da89" if season == 0 else "#e09b49"), 2)
            d.point((x+dx, y-3), "#fffad6")
    elif k in (0, 2, 3, 5, 6, 9, 11) and season != 3:
        flower = {0: 0, 2: 3, 3: 2, 5: 3, 6: 2, 9: 1, 11: 0}[k]
        if season == 2:
            flower = 0 if k in (0, 3, 9) else 1
        if k in (0, 2, 3, 11):
            heads = [(13, root-12), (16, root-20), (21, root-14), (26, root-height-3),
                     (31, root-11), (29, root-16), (36, root-15), (22, root-9)]
        for i, (x, y) in enumerate(heads):
            d.line((x, y, x + (24-x)//3, y+6), shade)
            if k == 6:
                d.line((x, y, 24, root-3), shade)
                for j in range(3):
                    bloom(d, x+j%2, y+2*j, flower, True)
            else:
                bloom(d, x, y, flower, i%3 != 0 or k in (5, 9))
    if season == 1 and k in (0, 2, 3, 5, 6, 9, 11):
        for x, rise in [(17, 7), (30, 10), (22, 12)]:
            bloom(d, x, root-rise, flower, k in (5, 6, 9))
    if season == 3 or k == 10:
        for i, (x, y) in enumerate(heads):
            if k in (10, 0, 3):
                bloom(d, x+1, y+4, 0, True)
            if season == 3:
                d.line((x-2, y+3, x+2, y+3), sun, 2)
                d.line((x-1, y+2, x+1, y+2), tip)
    if k >= 4:
        for i in range(21):
            x = rng.randint(6, 41)
            y = rng.randint(40, 44)
            d.line((x, y, x+2, y-1), rng.choice((shade, green, sun)))
    return img


sheet = Image.new("RGBA", (48*12, 48*4))
for season in range(4):
    for kind in range(12):
        sheet.alpha_composite(tuft(kind, season), (kind*48, season*48))
sheet.save(OUT, optimize=True)
