"""铜钳岩蟹、潮铃水母，右向。每帧 64×52，脚点 (32,44)。"""
import sys
from math import cos, pi, sin
from pathlib import Path

from PIL import ImageDraw

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite


INK = "#171428"
JADE = ["#29243d", "#183c48", "#176064", "#258e81", "#69c7a4", "#caf1bc"]
COPPER = ["#512233", "#8f3830", "#cd572d", "#ee8b31", "#ffbe57", "#ffed98"]
IRIS = ["#302054", "#49327e", "#6642a1", "#9063d7", "#bf89ec", "#fcd1ff"]
SEA = ["#233067", "#3157a8", "#348ddb", "#62dff5", "#c1fffa", "#ffffff"]


def stamp(ink, x, y, rows, palette):
    for j, line in enumerate(rows.splitlines()):
        for i, c in enumerate(line):
            if c != " ":
                ink.point((x + i, y + j), palette[int(c, 16)])


def claw(ink, x, y, gap, far):
    # Both halves pivot at the copper rivet. The cutting teeth overlap on the snap.
    reach = 10 if far else 14
    for side in (1, -1):
        tip = gap * side
        ridge = [(x + u, y + side * v + round(tip * u / 14))
                 for u, v in [(0, 0), (0, 3), (4, 6), (8, 6), (reach, 3), (reach, 0),
                              (reach - 3, 2), (7, 1), (6, 2), (4, 0)]]
        ink.polygon(ridge, COPPER[1], INK)
        ink.line(ridge[1:5], COPPER[2 if far or side == 1 else 4], 2)
        ink.line([(u, v - side * 2) for u, v in ridge[2:5]], COPPER[2])
        ink.line(ridge[4:7], COPPER[5 if not far else 3])
        if side == -1:
            ink.line(ridge[2:4], COPPER[5])
    if not far and gap == 0:
        stamp(ink, x+4, y-4, """ab98
9ba98765
 987789ab
  6  686
 7786789a
997768899
89778""", JADE + COPPER)
    stamp(ink, x - 3, y - 4, """  555
 43ba93
 4a67991
3b63a6a1
2a6b5631
1974362
 179981
  1010""", JADE + COPPER)


def crab(ink, f):
    # Body, pincer travel and jaw opening.
    if f < 14:
        i = f if f < 6 else f - 6
        lift = [0, -1, -1, 0, 1, 1, 0, -1][i]
        pose = (0, lift, 0, lift, [2, 3, 4, 3, 2, 1, 2, 3][i])
    else:
        pose = {
            14: (-1, 1, -2, -1, 4), 15: (-2, 2, -4, -4, 6),
            16: (-3, 2, -5, -6, 8), 17: (-4, 1, -5, -7, 9),
            18: (4, -1, 8, -4, 0), 19: (5, 0, 9, -3, 0),
            20: (4, 1, 7, -2, 0), 21: (3, 2, 5, 1, 1),
            22: (-4, -2, -4, -3, 1), 23: (-2, 2, -2, 1, 0),
            24: (-2, 3, -4, 2, 1), 25: (-3, 6, -7, 5, 0),
            28: (3, 2, 4, 2, 1), 29: (2, 3, 3, 3, 2), 30: (1, 2, 1, 2, 3),
            31: (0, 0, -1, 0, 4), 32: (0, -1, -1, -1, 4), 33: (0, 0, -1, 0, 3),
        }[f]
    dx, dy, reach, up, gap = pose
    x, y = 28 + dx, 26 + dy
    for i, leg in enumerate([32, 38, 11, 18, 25, 34]):
        walk = (f - 6 + i * 4) % 8
        stride, height = ([(3,0),(1,0),(0,0),(-2,0),(-3,0),(-1,-2),(1,-3),(3,-2)][walk]
                          if 6 <= f < 14 else (0, 0))
        toe = (leg + stride, (41 if i < 2 else 43) + height)
        knee = (toe[0] + (3 if leg < 30 else -4), y + 4 + i % 3 + height)
        elbow = (x + (leg - 28) // 2, y + 3)
        ink.line([elbow, knee, toe], INK, 5)
        ink.line([elbow, knee, toe], JADE[2], 3)
        ink.line([elbow, knee, toe], JADE[4 if i > 1 else 3])
        stamp(ink, knee[0]-2, knee[1]+2, "431\n33\n2", JADE)
        stamp(ink, knee[0] - 2, knee[1] - 2, " ba9\na993\n 712", JADE + COPPER)
        stamp(ink, toe[0]-2, toe[1]-4, " 543\n ba9\n 792\n 22\n 1", JADE + COPPER)
    claw(ink, x + 12, y - 7 - gap // 3, 0 if 18 <= f <= 20 else 3 + gap // 3, True)
    stamp(ink, x - 14, y - 15, """        5       b
       54   5  ba
   5  543  543a93
   45433445439a321
   34443ba943ab9421
  54327a997432789322
 b54379234492127a9441
 aa37934554392217a92212
 7a944433323a99778a92321
 27993222278baa9999322221
   79aa987a98557899aa99711
  132799aa8214421166799881
  123112779922100000000000
  124321116700000000000000
   12211111700000000000001
   3211112267120000000011
    21122218a944222244221
     110111179a977977982
       001110129553121
          0011111111""", JADE + COPPER)
    stamp(ink, x-16, y-8, "   5\n 54\n 434\n  224\n  1136\n  5437\n   992\n   121", JADE + COPPER)
    for k in (1, 9):
        if f == 4 or 22 <= f <= 25:
            ink.line((x+k, y-2, x+k+3, y-2), JADE[3])
        else:
            eye = "#fffbd9" if 14 <= f < 20 else "#91fff4"
            ink.rectangle((x+k, y-3, x+k+2, y-2), eye)
            ink.point((x+k+1, y-1), eye)
    arm = (36 + reach, 35 + up)
    ink.line([(x - 6, y + 1), (x - 8, y + 8), arm], INK, 9)
    ink.line([(x - 6, y + 1), (x - 8, y + 8), arm], JADE[2], 6)
    stamp(ink, x-9, y+7, " 4    4\n3433443\n1222321\n 21112", JADE)
    ink.line([(x - 8, y + 6), (arm[0], arm[1] - 2)], JADE[4], 2)
    stamp(ink, x-5, y+5, "419   4\n338  54\n22ba994\n 289881\n 2111", JADE + COPPER)
    stamp(ink, x - 10, y + 2, """  54
 544337
b43327a
a9227a8
 9aa92
  771""", JADE + COPPER)
    stamp(ink, x-1, y+6, "  44\n  395\n 1139\n   22", JADE + COPPER)
    claw(ink, *arm, gap, False)
    if f in (18,19):
        stamp(ink, arm[0]+6, arm[1]-10, "   5\n5  5 5\n a5ba\n  454", JADE + COPPER)
        stamp(ink, arm[0]+8, arm[1]+6, " aa\n  b5\n  5", JADE + COPPER)


def jelly(ink, f):
    if f < 14:
        i = f if f < 6 else f - 6
        y = [22,20,19,20,22,23,24,23][i]
        x = 32
        width = [16,15,14,15,16,17,18,17][i]
    else:
        x, y, width = {
            14:(32,21,14), 15:(32,19,12), 16:(32,19,11), 17:(32,20,10),
            18:(32,24,20), 19:(32,25,19), 20:(32,24,18), 21:(32,23,17),
            22:(27,19,14), 23:(30,24,17), 24:(30,27,16), 25:(29,33,13),
            28:(32,23,17), 29:(32,22,16), 30:(32,20,15), 31:(32,19,14),
            32:(32,20,15), 33:(32,21,16),
        }[f]
    # Long and short tassels flow behind the crown.
    phase = 2*pi*f / (6 if f < 6 else 8)
    for i, offset in enumerate([0,-10,10,-5,6]):
        length = [18,15,13,19,17][i] if f < 24 or f >= 28 else 9
        cord = []
        for j in range(length):
            drag = j // 3 if 6 <= f < 14 else 0
            bend = round(sin(j * .42 + phase + i * 1.7) * j * .21)
            cord.append((x + round(offset * width / 16) + bend - drag, y + j))
        ink.line(cord, IRIS[0], 4)
        ink.line(cord, IRIS[3], 2)
        ink.line(cord, SEA[3] if i in (1,2) else IRIS[4])
        tx, ty = cord[-1]
        stamp(ink, tx - 1, ty - 1, " 9\naba\n 9", IRIS + SEA)
        if i in (1, 2):
            stamp(ink, tx - 1, ty - 2, "989\n a", IRIS + SEA)
    ink.ellipse((x-width+1,y-6,x+width-1,y+5), IRIS[0])
    height = 14 + (16-width)//2
    for j in range(height):
        r = round(width * (1-((height-j-1)/height)**2)**.5)
        for u in range(-r,r+1):
            q = u / r
            c = SEA[2] if q < 0.4 else SEA[1]
            if q < -.7 or q > .82:
                c = IRIS[2]
            if -.69 < q < -.4 and j < height*.7:
                c = SEA[3]
            if -.12 < q < .05 or .48 < q < .61:
                c = SEA[3] if j < height*.7 else SEA[1]
            if j >= height-4:
                c = IRIS[3] if q < .5 else IRIS[2]
            if j == 0 or (j < 4 and -.92 < q < -.25):
                c = SEA[4]
            ink.point((x+u, y-height+j), c)
    for p in range(-width,width+1):
        rim = y - 2 + round(cos((p / width)*3*pi)*1.6)
        ink.line((x+p, rim-2, x+p, rim+1), IRIS[2], 1)
        ink.point((x+p,rim), IRIS[5])
        ink.point((x+p,rim-1), IRIS[4])
    stamp(ink, x-4, y-height-1, """    b
   ab9
  94249
 8245428
  82428
   818
    5""", IRIS + SEA)
    stamp(ink, x-width//2, y-height+4, " bb\nbb\na     5", IRIS + SEA)
    for u in (-width*2//3, width*2//3):
        stamp(ink, x+u-1, y-9, " 5\n595\n 4", IRIS + SEA)
    stamp(ink, x-2, y-7, "  a  5\n 59a\n  4", IRIS + SEA)
    stamp(ink, x-6, y-1, """  278888888872
 27866666666872
 18866666666681
 1166666666661
  21266666612
   122444421
     11221
       5
      454
      121
      3a3
       5""", IRIS + SEA)
    for u in (-2, 6):
        ink.rectangle((x+u, y+1, x+u+2, y+(1 if f in (4,22,23,24,25) else 3)),
                      SEA[5 if 14 <= f < 20 else 4])
        ink.point((x+u+1, y+1), SEA[5])
        if f not in (4,22,23,24,25):
            ink.point((x+u+1, y+4), SEA[3])
    for u in (-width+3, width-2):
        stamp(ink, x+u-2, y-4, "  5\n 454\n45954\n 454\n  3", IRIS + SEA)
    jewel = IRIS + SEA + [COPPER[2], COPPER[4], COPPER[5]]
    stamp(ink, x, y+5, "c   c\n cd1d\n  eec\n  d8d\n de9ec\n cede1\n  1c", jewel)
    stamp(ink, x-3, y-height+2, "d     d\n cd edc\n  ded\n   c", jewel)
    if 14 <= f <= 17:
        for i in range(4):
            a = (i + .4) * pi/2 + (f-14)*.42
            px, py = x + round(15*cos(a)), y + round(14*sin(a))
            ink.line((px,py-2,px,py+2),SEA[4])
            ink.line((px-2,py,px+2,py),SEA[4])


def draw(row, frame):
    sprite = Sprite(64, 52)
    ink = ImageDraw.Draw(sprite._img())
    if frame in (26, 27):
        palette = (JADE + COPPER) if row == 0 else (IRIS + SEA)
        for i, h in enumerate([2, 9, 4, 13, 8, 5, 11]):
            x = 32 + (i-3) * (4 if frame == 26 else 6) + i%2
            y = 41 - (h if frame == 26 else [1,3,0,5,3,1,2][i])
            stamp(ink, x-2, y, "  5\n 543\n4321\n 21" if i % 2 else "  ba\n a98\n977\n 6", palette)
            if frame == 26:
                stamp(ink, x-2, y - h, "a\n7", palette)
    else:
        (crab, jelly)[row](ink, frame)
    sprite.outline(INK, diagonals=True)
    if row == 1 and 18 <= frame <= 21:
        r = (15,21,25,27)[frame-18]
        ring = [(32 + round((r+i%3)*cos(i*pi/15)), 24 + round((r*.48+i%3)*sin(i*pi/15))) for i in range(31)]
        ink.line(ring, SEA[1], 3)
        ink.line(ring, SEA[3 if frame == 21 else 5])
        for i in (2, 9, 18, 25):
            x, y = ring[i]
            stamp(ink, x-2, y-3, "    9\n   a\n  b\n 985a\n  a\n 9", IRIS + SEA)
    return sprite.composite()
