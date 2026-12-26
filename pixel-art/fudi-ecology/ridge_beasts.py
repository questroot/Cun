"""朝右的霜牙狼与炭火蜥。脚点 (32, 44)，轮廓含在 64 × 52 格内。"""
from pathlib import Path
import sys

from PIL import ImageDraw

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite


INK = "#181623"
FROST = {
    "k": INK, "s": "#252845", "t": "#364375", "u": "#536eac",
    "i": "#85a7d5", "l": "#bcd9f0", "w": "#f3fcff",
    "b": "#1e5d99", "r": "#158fd1", "o": "#29dafa", "y": "#b3ffff",
    "p": "#ad395d", "e": "#ffb93d",
}
COAL = {
    "k": INK, "s": "#28223a", "t": "#43354b", "u": "#66465a",
    "i": "#9a5c57", "l": "#d3804e", "w": "#fff7c6",
    "b": "#862030", "r": "#d73222", "o": "#ff721d", "y": "#ffcd3a",
    "p": "#ed4353", "e": "#fff35b",
}

# 躯干偏移、颅顶偏移、张口、前后足偏移。扑击的腾空由游戏处理。
WOLF = [
    (-1, 1, -1, 1, 0,  1, 0,  0, 0),
    (-2, 2, -1, 3, 1,  2, 0, -1, 0),
    (-3, 3, -2, 6, 2,  2, 0, -2, 0),
    (-4, 4, -2, 7, 2,  3, 0, -3, 0),
    ( 0, 0,  2,-1, 4,  6,-6, -3, 0),
    ( 1,-1,  3, 0, 5, 11,-7, -7,-5),
    ( 2,-1,  3, 1, 4, 12,-6, -6,-7),
    ( 2, 1,  2, 3, 2,  7,-3, -2,-5),
    ( 2, 3,  2, 5, 1,  5, 0,  1,-2),
    ( 1, 4,  1, 6, 0,  3, 0,  2, 0),
    ( 1, 3,  0, 4, 0,  2, 0,  1, 0),
    ( 0, 1,  0, 2, 0,  0, 0,  0, 0),
    ( 0, 0,  0,-1, 1,  0, 0,  0, 0),
    ( 0, 0,  0, 0, 0,  0, 0,  0, 0),
]
LIZARD = [
    (-1, 0, -1,-1, 1, 0, 0,  0, 0),
    (-1,-1, -2,-3, 2, 0, 0, -1, 0),
    (-2,-2, -3,-5, 4, 1, 0, -1, 0),
    (-3,-2, -4,-6, 5, 1, 0, -2, 0),
    ( 1, 0,  1, 1, 6, 3, 0, -2, 0),
    ( 2, 1,  2, 1, 6, 4, 0, -2, 0),
    ( 1, 1,  1, 2, 5, 4, 0, -2, 0),
    ( 1, 0,  1, 0, 4, 3, 0, -1, 0),
    ( 1, 1,  1, 2, 3, 3, 0, -1, 0),
    ( 0, 2,  1, 3, 2, 2, 0,  0, 0),
    ( 0, 1,  0, 2, 1, 1, 0,  0, 0),
    ( 0, 0, -1, 0, 0, 0, 0,  0, 0),
    ( 0, 0,  0,-1, 0, 0, 0,  0, 0),
    ( 0, 0,  0, 0, 0, 0, 0,  0, 0),
]


def pose(wolf, frame):
    if 14 <= frame < 22 or frame >= 28:
        return (WOLF if wolf else LIZARD)[frame-14 if frame < 22 else frame-20]
    if frame >= 22:
        return [(-3, -2, -4, -3, 3, -3, -3, -2, 0),
                (-1,  1, -2,  1, 1, -1, -1, -1, 0),
                (-2,  3, -3,  5, 2, -2,  0, -3, 0),
                (-3,  4, -3,  7, 0, -3,  0, -4, 0)][frame-22]
    dy = [0, 0, -1, -1, 0, 1][frame] if frame < 6 else (0, -1, -1, 0)[frame % 4]
    return 0, dy, 0, dy, 0, 0, 0, 0, 0


def draw(row, frame):
    wolf = row == 0
    palette = FROST if wolf else COAL
    sprite = Sprite(64, 52)
    ink = ImageDraw.Draw(sprite._img())

    def stamp(x, y, pixels):
        for j, line in enumerate(pixels.splitlines()):
            for i, c in enumerate(line):
                if c != " ":
                    ink.point((x+i, y+j), palette[c])

    def stroke(c, width, *points):
        ink.line(points, palette[c], width)

    if 24 <= frame < 28:
        # 冰晶/炭块沿脊背散开，再落成一堆碎屑。
        step = frame - 24
        for j, h in enumerate((7, 14, 9, 17, 11, 6)):
            x = 16 + j*6 + (j-2)*step
            y = [26, 23, 34, 40][step] - (h if step < 3 else h//5)
            stamp(x, y, " y\nyo\n ob" if j % 2 else " o\n oy\nrob\n b")
            if step >= 2:
                stamp(x-2, 37-j%3+step, " iu\nuttu\ntssst")
        if step >= 2:
            stamp(23, 37, """        ir    i
  ii   uoro  uuut
 uututttbbuuttstti
uttttsststtsssbbstt
 sstsssbobsssttss""")
    if frame not in (26, 27):
        dx, dy, hx, hy, jaw, fx, fy, rx, ry = pose(wolf, frame)
        x, y = 30+dx, (27 if wolf else 32)+dy
        if frame < 6:
            wave = [0, -1, -2, -1, 0, 1][frame]
        elif frame >= 28:
            wave = [3, 2, 1, 0, 1, 2][frame-28]
        else:
            wave = [0, -1, -2, -1, 0, 1, 2, 1][(frame-6) % 8]
        hot = 16 <= frame <= 21
        blink = frame in (4, 22, 24, 25)

        def leg(front, near):
            ax, ay = x+(8 if front else -7)+(0 if near else 3), y+2
            px, py = (40+fx, 42+fy) if front else (19+rx, 42+ry)
            if not near:
                px += 4 if front else 8
                py -= 2
            if 6 <= frame < 14:
                phase = (frame-6 + 4*near + (3 if front else 0)) % 8
                px += [4, 2, 0, -2, -4, -3, 0, 3][phase]
                py += [0, 0, 0, 0, 0, -2, -4, -2][phase]
            knee = ((ax+px)//2+(-3 if front else 3), (ay+py)//2-1)
            ankle = (px-2, py-3)
            stroke("k", 6, (ax, ay), knee, ankle)
            stroke("u" if near else "t", 4, (ax, ay), knee, ankle)
            stroke("i" if near else "u", 2, (ax, ay-1), (knee[0], knee[1]-1))
            if near:
                stamp(px-3, py-3, " iiu\n ilii\nillulw\nuttstt" if wolf else
                      " rru\n rtt\nutuult\ntstkwtw")
            else:
                stamp(px-3, py-2, " ut\nttttu\nssstst")

        leg(True, False)
        leg(False, False)
        if wolf:
            tip = y - 9 + wave + (5 if 18 <= frame <= 21 else 0)
            tail = [(x-8, y-1), (x-15, y-1), (x-19, tip+5), (x-20, tip+1)]
            stroke("s", 8, *tail)
            stroke("u", 6, *tail)
            stroke("i", 3, *((a, b-2) for a, b in tail))
            stamp(x-23, tip-4, """w
wl  l
lll il
llliii
 ililii
 iliuiu
  iuiuu""")
            stamp(x-12, y-6, """             l  ww
   lllllll ililllliill
  liiiiilllliiiwllliii
 liiiiuuiiiuuillliiiuu
iliuuiiiuuuuiiiluuiuttt
iuuiuuuuutttuiuuuttuutt
uuttuuutttuiuuuttttuutt
iutttttuuiuuutttttsssst
 uutttuuiutttttssssttt
  tutttuuttssstttuuui
    tssttsuiiillllli
      tsuuiillillil
           il ii i""")
            stamp(x-4, y-14, """           y
    y      yo
    oy    yor
    yoo   yor
y   yooo oyoob
yo  yoooroyorb
 yoo oyooororb
  yoooyoorrrbb
   yroorrrbbb
    rbbbbb""")
        else:
            tip = y - 3 + wave
            tail = [(x-6, y), (x-12, y+3), (x-18, y+2), (x-21, tip)]
            stroke("s", 7, *tail)
            stroke("u", 5, *tail)
            stroke("r", 2, *((a, b-2) for a, b in tail))
            stamp(x-25, tip-10, """    o
    ro
 o  roo
 ro oyro
 rooyyro
rooywyoo
rooywwyo
 royyyo
  rooo
   rr""")
            stamp(x-21+wave, tip-11, " o\n ro\n ro" if hot else "o\nro")
            stamp(x-11, y-7, """          iiii  ill
      iiliuuuilliuuii
   iiliuutiutuiuuuuutt
  iiuuiutttttttuutttrrr
 uuttutttrrttssttrrooot
iuttttrrooobbtrrooorrtt
uttbrooorrrrroorrbbtstt
ttttrrbttssbbbssstssttt
sttttssstttsttttttttuu
 ssssstttttuuuiiillli
   stuuuiiilllliiiui
     tuuiiuiiiiuuu
       sssstsstt""")
            for i, h in enumerate((4, 7, 10, 8, 6)):
                a = x-10+i*4
                b = y-5-(i in (1, 2, 3))
                h += 2 if hot else 0
                ink.polygon([(a-2, b-h), (a+4, b), (a, b+1)], palette["r"])
                stroke("o", 2, (a-2, b-h), (a+1, b-1))
                stroke("w" if hot else "y", 1, (a-2, b-h), (a+1, b-h//2))
        leg(False, True)
        leg(True, True)
        if wolf:
            stamp(x-11, y-3, """ liiu
liiiuu
iiuuiuu
iuuutuu
 uutttu
  uutu
    u""")
            stamp(x+1, y-7, """        illll
  l  illwwllli
  ililllllllii
  iiiiilliillii
   iiliiliiiiii
  lillliiuuilli
llliiiuuuilllli
  iiuuuiillwili
    uuiillwwlli
   uiillwlllii
  illwwllllii
     lllliii
    illiili
       lii
       ii""")
            a, b = 34+hx, 11+hy
            if jaw:
                stroke("k", jaw+1, (a+9, b+12), (a+17, b+12))
                stroke("p", 2, (a+10, b+13), (a+16, b+12+jaw))
            stamp(a+8, b+12+jaw, "   w    w\niillllllll\n iiiiuuuu")
            stamp(a, b, """  l        l
  il      il
  iul    iul
  iutlllluil
 liuutiiilill
 iliuiuillllii
  liiillllliiii
 ilillliuttttuu
ilillliiutkkkui
  ililiiuutttliillkk
 liliiuiiillllllllkk
ililluuiillwwllllii
   iiuiilllkkwkkwk
  iiiullli   w  w
     lii""")
            if not blink:
                stamp(a+10, b+8, "yww" if hot else "eo")
        else:
            stamp(x-10, y-1, " iiiu\niuuttt\nuuttsu\ntttss\n st")
            a, b = 35+hx, 20+hy
            stroke("t", 8, (x+6, y), (a+6, b+8))
            if jaw:
                ink.polygon([(a+5, b+7), (a+15, b+7),
                             (a+15, b+10+jaw), (a+6, b+11)], palette["b"])
                stroke("o", 2, (a+8, b+9), (a+14, b+8+jaw))
            stamp(a+5, b+9+jaw, "    w   w\nrrooooruutt\n iiiiuiuut\n  ttttttt")
            stamp(a, b, """ ro        i
 rro  iilliuu
  rooiillliiuu
 iiuoruuutttut
  iiuutttkkkkuii
 liiuutssskkkiiuuk
  iuutttttttuuuutt
 iuuurrooorruutttt
 uutrrbttkkwkkkwk
ttttss     w   w""")
            if not blink:
                stamp(a+9, b+4, "eyw\n or" if hot else "eyy\n or")
            if 18 <= frame <= 21:
                stamp(a+12, b+8, "    o  \n oroyyo\nroywwyyy\noyyyyy\n roooro\n    r")
                stamp(a+18, b+10, ["yo\nr", "yyoo\n o", "yoo\n  r", "o\n r"][frame-18])
        if 24 <= frame <= 25:
            for i in range(4):
                stamp(x-9+i*6, y-6+(i%2)*5, " yo\n or\n bb")

    sprite.outline(INK, diagonals=True)
    return sprite.composite()
