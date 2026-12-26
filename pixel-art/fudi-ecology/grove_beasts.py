"""福地林间异兽。朝右，脚点 (32, 44)，每种 34 帧。"""
import sys
from math import cos, sin, radians
from pathlib import Path

from PIL import ImageDraw

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

P = {
    "k": "#181623", "s": "#292940", "t": "#3a465b", "u": "#517582",
    "a": "#164044", "b": "#187054", "c": "#46a858", "d": "#a2d957", "h": "#e3ef8b",
    "r": "#711a42", "v": "#b82752", "p": "#e94468", "i": "#ff8382", "j": "#ffd2a6",
    "m": "#72302e", "n": "#b65123", "o": "#ef882f", "e": "#ffbc52", "f": "#ffe69a",
    "g": "#fff7dc", "x": "#20b2b0", "y": "#95fff0",
}


def stamp(ink, x, y, pattern, facing=1):
    """小部件以左上角或翻转后的右上角定位。"""
    for v, row in enumerate(pattern.splitlines()):
        for u, c in enumerate(row):
            if c != " ":
                ink.point((x + u*facing, y + v), P[c])


def spark(ink, x, y, size, shade):
    ink.line((x-size, y, x+size, y), P[shade])
    ink.line((x, y-size, x, y+size), P[shade])
    ink.point((x, y), P["g"])


def vine(ink, points):
    ink.line(points, P["k"], 5, "curve")
    ink.line(points, P["b"], 3, "curve")
    ink.line([(x, y+1) for x, y in points], P["a"])
    ink.line([(x, y-1) for x, y in points], P["d"])


def blossom(ink, x, y, spread, blink, flare):
    # 后瓣与前瓣错开，花盘偏右。蓄力绽放时显出三根金蕊。
    for dx, dy in [(-4, -7), (4, -7), (8, -3), (-8, -2), (-5, 4), (6, 4), (0, 6)]:
        u = x+dx+round(dx*spread/6)
        v = y+dy+round(dy*spread/7)
        ink.ellipse((u-4, v-4, u+4, v+4), P["r"])
        ink.ellipse((u-4, v-4, u+3, v+2), P["v"])
        ink.ellipse((u-4, v-4, u+2, v), P["p"])
        ink.line((u-4, v-2, u-2, v-4, u+1, v-4), P["i"])
        ink.line((u-2, v-4, u, v-4), P["j"])
        ink.line((u-2, v-3, x, y), P["i"])
        ink.line((u, v-1, x, y), P["r"])
        if dx < -3 and dy <= 0:
            stamp(ink, u-5, v, " pp\nipv\npvr\nvr ")
        if dy > 0:
            stamp(ink, u-2, v+2, "pvvr\nipp\n vi")
    for dx in (-5, 0, 5):
        u, v = x+dx+2, y-9-(dx == 0)*3-spread
        ink.line((x, y-3, u, v+1), P["m"], 2)
        ink.line((x, y-3, u-1, v), P["e"])
        stamp(ink, u-2, v-2, " ge\ngfeo\n eom")
        if flare:
            spark(ink, u-1, v-1, 2, "f")
    stamp(ink, x-5, y-7, """   jip   iji
 jipppijppppi
 ipvvpeegfeppi
 pvpefegggfevv
vppoeoosknneev
iponmkkkkkkkmo
poemksssskkkkm
vpemkkkkkkkkko
vponkkkkkkkkmo
 ronektkksssmo
  rnmnkkkknmo
   rmnoeonm
     rmnnr""")
    if not blink:
        stamp(ink, x, y-1, "ek    ee\n eff  ge\n  ee  o" if not flare else "gf    fg\n ggg  gg\n  gf  f")
    else:
        stamp(ink, x, y, "eon   oe")


def rose(ink, f):
    # 根步与花冠相错半拍。施术先收后扬，甩藤触地，再逐渐抽回。
    dx, dy, reach, lift, spread = (
        [(0, 0, 14, 0, 0), (1, -1, 15, 1, 0), (1, -2, 15, 2, 1),
         (0, -1, 14, 1, 1), (-1, 0, 13, 0, 0), (-1, 1, 13, -1, 0)]
        + [(1, 0, 15, 1, 0), (2, -2, 16, 3, 0), (3, -3, 17, 4, 1),
           (3, -1, 16, 2, 0), (2, 0, 14, 0, 0), (1, -1, 13, -1, 0),
           (0, -3, 12, 0, 1), (0, -2, 13, 1, 1)]
        + [(-1, 2, 13, 1, -1), (-2, 0, 16, 8, 0), (-3, -2, 19, 16, 1),
           (-3, -1, 19, 21, 2), (4, -1, 19, 14, 2), (6, 3, 17, -4, 1),
           (5, 5, 19, -6, 0), (5, 4, 19, -5, 0), (-6, -1, 9, 6, -2),
           (-3, 2, 12, 2, -1), (-4, 4, 10, 0, -2), (-3, 9, 8, -2, -3)]
        + [(0, 0, 0, 0, 0)]*2
        + [(4, 4, 18, -5, -1), (3, 3, 17, -3, -1), (2, 1, 17, 2, 0),
           (1, -1, 16, 4, 1), (0, -2, 15, 3, 0), (0, -1, 14, 2, 0)]
    )[f]
    x, y = 32+dx, 21+dy
    flare = 15 <= f <= 19
    for d in (1, -1):
        gait = (f-6 + (4 if d > 0 else 0)) % 8
        sx, sy = [(3, 0), (1, 0), (-1, 0), (-3, 0), (-4, -1),
                  (-2, -3), (1, -4), (4, -2)][gait] if 6 <= f <= 13 else (0, 0)
        u, v = 32+d*8+sx, 42+sy-(d > 0)
        vine(ink, [(32, 36), (u-d, v-4), (u+d*2, v), (u+d*6, v-1)])
        stamp(ink, u, v-5, "    d\n  hc\n ccb\n bab", d)
    vine(ink, [(32, 39), (x-3, 34), (x+2, y+6), (x, y)])
    stamp(ink, x-12, y+1, """h
 dc
 cdc
  cdcb
   bccb
     bac
     aab""")
    stamp(ink, x-15, y-8, """    d
 h  hc
  dhdcc
  cdcbc
   cbaab
     aaa""")
    stamp(ink, 24, 31, """ d          h
 hc   c   hdc
 bch  dh dccb
  bchcddccbaa
  abbcbbbaa
   dcbccca
  hcbaabbcd
 dcbbaaaabch
 caa      bc""")
    for d in (1, -1):
        u = x + d*reach
        v = 34-lift + (2 if d < 0 else -1)
        mid = (x + d*11, min(35, v+6))
        vine(ink, [(x, y+7), mid, (u, v)])
        stamp(ink, mid[0], mid[1]-3, "   f\n  eo\n om\n m", d)
        stamp(ink, u-d*3, v-7, """      j
     ip
   jipp
  ipvvr
  pvrr
 dcpr
hcbca
  aba""", d)
        if 15 <= f <= 18:
            spark(ink, u+3*d, v-7, 2, "f")
    blossom(ink, x, y, spread, f in (4, 22, 23, 24, 25), flare)
    stamp(ink, x-9, y+5, "d     h\ncdcb dc    d\n bcdchc  dc\n  acbbdcch\n   abcccb\n    aaba")
    if f in (16, 17):
        stamp(ink, x+2, 30, " ac\n cd\ndh\nca\nb")
    if 19 <= f <= 21:
        for u, h in [(47, 3), (52, 7), (57, 5)]:
            top = 41-h*(f-18)
            ink.polygon([(u-3, 43), (u-2, top+6), (u+2, top), (u+1, 43)], P["a"])
            ink.line((u-2, 41, u, top+4, u+2, top), P["b"], 2)
            ink.line((u-2, 42, u, top+5), P["d"])
            ink.line((u+2, top, u, top+5), P["p"], 2)
            ink.line((u+2, top, u-1, top+4), P["i"])
            ink.point((u+2, top), P["g"])
            if f == 21:
                stamp(ink, u-4, 36, "h  a\ndca\n cb")


def wing(ink, x, y, d, tilt, flare):
    # 翼根固定，翼尖、眼斑和下翅尾须绕同一支点翻开。
    c, s = cos(radians(tilt)), sin(radians(tilt))

    def at(u, v):
        u *= 0.70 if d > 0 else 1
        return x + d*round(u*c-v*s), y + round(u*s+v*c)

    def fill(color, *nodes):
        ink.polygon([at(u, v) for u, v in nodes], P[color])

    def vein(color, *nodes):
        ink.line([at(u, v) for u, v in nodes], P[color])

    # 下翅的青斑和末端水滴。
    fill("k", (0, 1), (13, -1), (14, 7), (10, 12), (6, 13), (3, 10))
    fill("s", (1, 1), (12, 0), (13, 6), (9, 10), (6, 12), (4, 8))
    fill("n", (1, 1), (12, 0), (10, 6), (6, 9))
    fill("e", (3, 1), (11, 1), (8, 6), (7, 6))
    vein("x", (12, 6), (9, 9), (6, 10))
    vein("y", (10, 7), (8, 8))
    vein("o", (11, 9), (12, 12), (16, 13), (17, 12))
    vein("e", (12, 10), (14, 12), (16, 12))
    vein("g", (16, 12), (17, 11))
    # 上翅外沿为深蓝斑纹，内侧分三扇透出琥珀色。
    fill("k", (0, 1), (5, -8), (16, -13), (20, -11), (19, -4),
         (16, 2), (11, 5), (6, 5))
    fill("s", (1, 1), (6, -7), (16, -12), (19, -10), (17, -3), (13, 2), (8, 4))
    fill("n", (0, 0), (7, -8), (16, -11), (15, -4), (13, 0), (9, 3))
    fill("g" if flare else "e", (1, -1), (8, -8), (15, -10), (13, -6))
    fill("f" if flare else "o", (3, 0), (14, -6), (13, -2), (8, 1))
    fill("g" if flare else "e", (3, 1), (11, 0), (9, 3))
    vein("f", (4, -6), (9, -10), (16, -13))
    vein("g", (11, -10), (15, -12))
    vein("m", (2, 0), (10, -5), (14, -7))
    vein("m", (1, 0), (8, 0), (13, -2))
    vein("y", (18, -10), (17, -8))
    vein("y", (16, -5), (15, -3))
    vein("x", (14, 0), (11, 2))
    u, v = at(10, -5)
    stamp(ink, u-2, v-2, " ffeg\nfskse\nfkyko\nesxsm\n oon")
    if flare:
        spark(ink, u, v, 3, "f")


def moth(ink, f):
    dx, dy, tilt, swing = (
        [(0, 0, -8, -1), (1, -1, -13, -2), (1, -2, -2, -3),
         (0, -1, 15, -2), (-1, 1, 27, 0), (-1, 1, 10, 1)]
        + [(0, 0, -9, -3), (1, -1, 3, -4), (2, 0, 23, -5), (2, 1, 36, -4),
           (1, 0, 14, -3), (1, -1, 0, -4), (2, 0, 18, -5), (1, 1, 28, -4)]
        + [(-1, 2, 33, 1), (-2, 2, 18, 2), (-3, 0, 3, 3), (-4, -2, -16, 4),
           (4, -1, 5, -3), (5, 0, 20, -6), (3, 1, 37, -5), (1, 2, 29, -3),
           (-5, 0, 46, 4), (-3, 3, 35, 2), (-5, 6, 20, 3), (-4, 9, 9, 0)]
        + [(0, 0, 0, 0)]*2
        + [(1, 2, 28, -1), (0, 1, 10, 0), (0, 0, -6, 1),
           (-1, -1, -13, 2), (-1, -2, 1, 1), (0, -1, 12, 0)]
    )[f]
    x, y = 32+dx, 23+dy
    flare = 16 <= f <= 19
    wing(ink, x+1, y-1, 1, tilt-7, flare)
    wing(ink, x-1, y, -1, tilt, flare)
    # 发光腹茧相对翼根向后摆，环节与末端光点单独画。
    u, v = x-3+swing, y+6
    ink.line((x, y, u, v+5), P["s"], 7)
    stamp(ink, u-5, v-1, """   ssssss
  skmnnmks
 sknoeeonks
 kmefffeomk
 kmofggeonm
 kmoegeeonm
 sknfooonks
  skmnnmks
  uufeeetu
   sooeos
    nmns
     e""")
    if flare:
        spark(ink, u, v+3, 4, "g")
    x += 2
    stamp(ink, x-9, y-1, """ g  y       g
  fyyegggegu
  efggeggefg
 uefeffeeftu
  tu feefes  t
  u  stsst  ux
  e  sgoek  x
 x  u  eng   y
y  x      y""")
    for d in [-1, 1]:
        a = x+1+d*8+swing//2
        b = y-14+tilt//15
        ink.line([(x+2+d*3, y-5), (x+1+d*5, b+2), (a, b)], P["s"], 2)
        ink.line([(x+2+d*3, y-6), (x+d*5, b+2), (a, b)], P["e"])
        stamp(ink, a-1, b-1, " gf\ngfe\n on", d)
    stamp(ink, x-6, y-10, """  u    y    u
  tu uefet ut
   tuegfgetu
  tsssofossts
 ustkksoskkks
 tskskkkkskkk
 tskkkkkkkkkk
 sskkkkkkkkkk
  tsusoosuss
  seftggtfe
   eefggfe""")
    if f in (4, 22, 23, 24, 25):
        stamp(ink, x-2, y-4, "xxx    xx")
    else:
        stamp(ink, x-1, y-5, "fff   ff\n gg   gf" if flare else "xyy   yx\n xy   yx")
    if 14 <= f <= 21:
        reach = [8, 9, 10, 11, 15, 17, 19, 21][f-14]
        for d in (-1, 0, 1):
            a = x+reach-2*abs(d)
            b = y-2+d*(reach-5)
            if f < 18:
                ink.ellipse((a-2, b-2, a+2, b+2), P["o"])
                spark(ink, a, b, 3 if flare else 1, "f")
            else:
                ink.line((a-4, b-3*d, a, b), P["o"], 2)
                spark(ink, a, b, 2 if flare else 1, "f")


def fragments(ink, row, f):
    a, b, c, d, e = ("rijvp", "noefx")[row]
    for i, dx in enumerate((-19, -14, -10, -5, 1, 7, 12, 18)):
        u = 32 + dx
        v = 40 - ([7, 17, 5, 11, 23, 4, 13, 8][i] if f == 26 else i%4)
        stamp(ink, u, v, f"  {c}{d}\n {c}{b}{b}{a}\n{d}{e}{a}{a}\n{a}{a}", -1 if i%2 else 1)
        spark(ink, u-2, v-4-i%3, 1, c)
    stamp(ink, 26, 38, "  acb a  a\n cbarjppba\nabavvpvvaac\n  aaarrba" if row == 0 else
          "  u   nf\n stmeeon u\nuskmoonsxxs\n  skssst")


def draw(row, frame):
    sprite = Sprite(64, 52)
    ink = ImageDraw.Draw(sprite._img())
    if frame in (26, 27):
        fragments(ink, row, frame)
    else:
        (rose, moth)[row](ink, frame)
    if frame in (22, 23):
        u = 42 + (frame-22)*4
        spark(ink, u, 18, 3, "j")
        spark(ink, u+4, 23, 1, "g")
        ink.line((u, 13, u+3, 10), P["i"])
    if frame in (24, 25):
        u = 20-(frame-24)*4
        v = 13+(frame-24)*5
        stamp(ink, u, v, "ji\nipv\n vr" if row == 0 else "gx\nxst\n tu")
        stamp(ink, u+25, v+2, "h\ndca" if row == 0 else "f\neo")
    sprite.outline(P["k"], diagonals=True)
    return sprite.composite()
