"""万影化龙。向右 12 帧，咬合点 (138, 65)，帧号 6 合颌（从 0 计），末帧透明。"""
from math import cos, sin, tau
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/ink-dragon.png"
CELL = (192, 128)
INK, SCALE, RIDGE, SLATE = "#120e1d", "#261832", "#49304b", "#805264"
WINE, RED, VERMILION, FIRE = "#59152e", "#a21e38", "#ec3441", "#ff7338"
BRONZE, GOLD, SUN, WHITE = "#ad5134", "#ffb34d", "#fff19b", "#fffced"


def wake(d, f):
    # 黑焰的数股尾迹先分叉，越接近颈部越粗。
    flare = [0.44, .6, .74, .86, .96, 1, .74, .93, .98, .78, .51][f]
    for i, (stop, offset, thickness) in enumerate([
            (17, -21, 11), (13, 16, 10), (8, -6, 14), (32, 26, 9), (44, -28, 7)]):
        strand = []
        for x in range(stop, 130):
            u = (x-stop)/(130-stop)
            a = x*.064 + i*4.2 + f*.65
            width = (u**.7*thickness+sin(a*2)*1.6*u+sin(a*6)*1.1*u)*flare
            y = 64 + (offset*(1-u*.64)+sin(a)*(19-11*u)+sin(a*2.4+i)*4+sin(x*.44+i+f)*1.1)*flare
            strand.append((x, y, width))
        # 枝状墨痕和沿着主焰回卷的火星
        for j in range(i*5+3, len(strand)-12, 12):
            x, y, w = strand[j]
            s = -1 if (j+f//3)%2 else 1
            t = sin(.7*j+f*.84)*5
            a, b = max(5,x-17), y+s*(w+6+t)
            d.polygon([(a,b),(x-3,b-s*6),(x-4,b-s*3),(x+8,y),(x,y+s*2)], INK)
            d.line([(a+2,b),(x-4,b-s*5),(x+4,y)], RED if j%3 else RIDGE)
            d.line([(x-3,b-s*3),(x+1,b-s*7)], VERMILION if j%3 else SLATE)
        for top, bottom, color in [(-1, 1, INK), (-.9, .2, SCALE), (-.9, -.58, WINE),
                                   (-.64, -.44, RED), (-.39, -.15, RIDGE)]:
            d.polygon([(x,round(y+w*top)) for x,y,w in strand]
                      + [(x,round(y+w*bottom)) for x,y,w in reversed(strand)], color)
        for j, (x, y, w) in enumerate(strand[3::9]):
            if (j+f+i)%3 == 1:
                d.polygon([(x-7,y-w-3),(x,y-w),(x+5,y-w-1),(x+7,y-w+2)], VERMILION)
    for i in range(8):
        x = 37 + i*11
        y = 62 + sin(i*.89+f*.76)*15*flare
        d.arc((x-9, y-9, x+10, y+10), 55, 150, RIDGE, 2)


def jaws(d, f):
    # 两颌绕同一关节开合。髯须和鬃毛滞后，合口时前冲。
    size = [.61, .86, .96, 1, 1, 1, .98, .96, .89][f-1]
    gape = [.02, .22, .58, .88, 1, 0, .1, .16, .2][f-1]
    hinge = [113, 102, 98, 98, 100, 109, 102, 97, 93][f-1]
    angle = 0

    def xy(x, y):
        return (round(hinge+size*(x*cos(angle)-y*sin(angle))),
                round(65+size*(x*sin(angle)+y*cos(angle))))

    def poly(color, *pts):
        d.polygon([xy(x,y) for x,y in pts], color)

    def stroke(color, *pts, width=1):
        d.line([xy(x,y) for x,y in pts], color, width)

    # 颈鬃和重叠的颊鳞
    for i in range(14):
        a = 1.28+i*.235
        length = 42+9*sin(i*2.7+f*.87)
        fork = 8*sin(i+f*1.2)

        def tuft(r, b):
            return round(r*cos(a)+b*sin(a)), round(r*sin(a)-b*cos(a))

        poly(INK, (5,0), tuft(24,10), tuft(length, fork), tuft(34,-5), tuft(44,-10), tuft(18,-9))
        poly(WINE, (-3,0), tuft(26,8), tuft(length-1,fork), tuft(33,0), tuft(20,-5))
        poly(VERMILION, tuft(20,6), tuft(length,fork), tuft(31,3))
        poly(SCALE, tuft(11,8), tuft(39,-5), tuft(18,-6), (4,-1))
        stroke(FIRE if i%2 else RED, tuft(length, fork), tuft(33,3), tuft(27,3))
        stroke(RIDGE,tuft(12,-4),tuft(22,-7),tuft(32,-7))
        if i%3 == 0:
            stroke(VERMILION,tuft(length+2, fork-2),tuft(length+5, fork),tuft(length+5,fork+4))

    # 口腔保留镂空，让咬合点的目标可见。
    poly(INK, (-24,-12), (15,-15), (25,-7), (25,4), (10,19), (-18,24))
    poly(RED, (11,-11), (27,-9), (19,-2), (21,4), (31,13), (12,10))
    poly(FIRE, (18,-2), (28,-7), (21,-2), (24,6))
    angle = .73*gape
    poly(INK, (-7,5),(14,-1),(34,3),(58,2),(66,-3),(67,5),(61,12),(51,13),(37,18),(16,17),(-5,11))
    poly(RIDGE, (4,8),(31,8),(51,5),(65,3),(59,10),(42,11),(26,16))
    poly(SCALE, (18,11),(39,11),(58,8),(46,13),(33,13),(11,16))
    poly(VERMILION, (5,1),(35,3),(62,1),(56,6),(31,7),(12,5))
    stroke(GOLD, (19,3),(36,5),(54,4),(64,1))
    poly(RED, (23,4),(35,-2),(48,-3),(54,-7),(65,-10),(54,-4),(50,0),(36,3))
    stroke(FIRE,(31,1),(43,-3),(50,-3),(56,-8),(61,-9))
    for x, length in [(19,5),(28,6),(38,7),(47,9),(57,16)]:
        poly(BRONZE,(x-5,4),(x,3-length),(x+1,4))
        poly(SUN,(x-4,2),(x,3-length),(x-1,3))
    flutter = 5*sin(f*.93)
    stroke(FIRE, (10,15), (19,16), (34,13), (39,11))
    stroke(BRONZE, (21,12),(35,10),(45,10),(55,8),(61,7))
    stroke(FIRE, (41,15),(48,12),(56,12),(64,8))
    poly(INK, (39,12),(54,10),(56,20+flutter),(49,14),(46,26+flutter),(40,18),(20,27))
    stroke(RED,(52,12),(47,13),(44,21+flutter),(42,15),(27,23))
    tuft_x = 33 - 6*sin(f*.9)
    poly(INK,(55,10),(tuft_x+9,19),(tuft_x-6,22),(tuft_x-15,29+flutter),(tuft_x-13,23),(35,14))
    stroke(VERMILION,(58,10),(tuft_x+10,18),(tuft_x,19),(tuft_x-9,23))
    stroke(FIRE,(58,10),(tuft_x+10,18),(tuft_x+3,18))
    stroke(RED, (45,12),(40,17),(28,21),(22,27+flutter),(25,30+flutter))
    # 角向后分叉，以金色断纹划分角节。
    angle = -.55*gape
    for dx, dy in [(14,-7),(-7,1)]:
        def horn(c, *path):
            poly(WINE if dx>0 and c==BRONZE else c, *((x+dx,y+dy) for x,y in path))

        horn(INK, (18,-19),(5,-42),(-9,-44),(-21,-52),(-16,-42),(-29,-42),
             (-50,-52),(-43,-43),(-31,-37),(-4,-33),(2,-22))
        horn(BRONZE, (11,-25),(4,-40),(-9,-42),(-20,-51),(-13,-41),(-29,-41),
             (-49,-51),(-40,-43),(-28,-39),(-4,-36))
        horn(GOLD, (3,-38),(1,-40),(-15,-41),(-28,-41),(-49,-51),(-39,-44),(-29,-40))
        for j in range(4):
            x = -20+7*j+dx
            stroke(INK,(x,-41+dy),(x-2,-37+dy),(x-2,-34+dy))
            stroke(GOLD,(x+1,-41+dy),(x,-38+dy),(x-1,-37+dy))

    # 眉弓、鼻梁与獠牙
    poly(INK, (-12,6),(-19,-15),(-8,-31),(8,-35),(26,-30),(39,-18),(49,-17),
         (58,-26),(67,-25),(72,-21),(72,-14),(66,-4),(71,1),(55,-2),(42,0),(30,-3),(14,3))
    poly(RIDGE, (-14,-9),(-4,-27),(12,-31),(25,-26),(36,-16),(54,-15),(60,-21),
         (67,-19),(66,-12),(61,-7),(45,-7),(38,-10),(18,-5),(-5,-2))
    poly(SCALE, (-16,-14),(-6,-20),(17,-22),(36,-14),(54,-11),(61,-16),(67,-14),
         (59,-6),(44,-5),(37,-8),(11,0),(-6,4))
    poly(WINE,(11,0),(30,-8),(43,-6),(59,-5),(64,-8),(61,-2),(42,0),(35,-3),(15,2))
    for x,y,w,l in [(23,-3,4,6),(31,-5,5,9),(40,-4,4,7),(48,-3,5,10),(65,-6,4,7)]:
        poly(INK,(x-w-1,y),(x+2,y-1),(x,y+l-4),(x-w,y+l+2))
        poly(BRONZE,(x-w,y),(x+1,y-1),(x-1,y+l-4),(x-w,y+l))
        poly(SUN,(x-w+1,y),(x,y),(x-1,y+l-5),(x-w,y+l))
        stroke(WHITE,(x,y+1),(x-1,y+l-5),(x-w,y+l))
    poly(INK,(49,-4),(62,-6),(60,8),(56,14),(49,19),(53,12),(53,2))
    poly(BRONZE,(50,-4),(61,-5),(59,8),(55,14),(50,18),(54,11),(54,3))
    poly(SUN,(54,-4),(60,-5),(59,6),(55,13),(51,17),(55,9))
    stroke(WHITE,(60,-4),(59,6),(55,13),(51,17))
    stroke(VERMILION,(11,1),(27,-6),(35,-7),(45,-4),(57,-5),(66,-9),width=2)
    stroke(GOLD,(29,-7),(34,-7),(44,-5),(59,-6),(66,-9))
    poly(VERMILION, (31,-19),(37,-18),(50,-16),(59,-25),(67,-24),(70,-20),(64,-23),(57,-20),(52,-13),(41,-14))
    stroke(GOLD, (26,-27),(39,-18),(50,-16),(59,-25),(67,-24),(70,-20))
    poly(INK, (56,-13),(61,-18),(65,-18),(65,-15),(61,-15))
    stroke(FIRE,(60,-17),(63,-18),(64,-18))
    stroke(SLATE,(54,-15),(59,-20),(66,-20),(68,-17))
    stroke(BRONZE,(38,-13),(42,-13),(45,-10),(52,-12))
    poly(RED, (31,-21),(36,-24),(34,-29),(41,-24),(43,-17))
    stroke(GOLD,(34,-29),(41,-24),(43,-17))
    poly(RED,(1,-21),(-9,-19),(-16,-26),(0,-23))
    stroke(RED, (4,-13),(-8,-15),(-11,-17))
    poly(INK, (-9,-25),(9,-23),(29,-17),(36,-12),(14,-8),(4,-13))
    poly(VERMILION, (-4,-23),(13,-22),(31,-13),(16,-11),(7,-16))
    poly(GOLD, (4,-21),(17,-20),(30,-13),(14,-14))
    poly(WHITE, (9,-20),(18,-19),(26,-15),(16,-15))
    poly(WINE, (-22,-36),(3,-29),(-6,-38),(21,-29),(36,-16),(17,-21),(-3,-22))
    poly(VERMILION, (-25,-38),(5,-27),(0,-33),(19,-28),(36,-16),(17,-23),(-2,-24))
    stroke(GOLD, (-16,-34),(6,-26),(17,-25),(28,-20))
    stroke(WHITE, (10,-20),(13,-19),(15,-18))
    stroke(INK, (21,-18),(19,-14),width=2)
    stroke(WHITE, (22,-17),(23,-17))
    stroke(SLATE, (10,-9),(16,-10),(19,-10))
    poly(RED,(1,-14),(-12,-17),(-6,-16),(-14,-21),(-15,-27),(-9,-21))
    stroke(FIRE,(-15,-27),(-13,-22),(-8,-17))
    # 飘须从鼻翼向前卷，沿下颌回摆。
    curl = [(59,-11),(71,-8),(77,0),(78,10),(75,17),(62,24+flutter),
            (58,30+flutter),(59,36+flutter),(62,38+flutter),(66,36+flutter)]
    stroke(INK, *curl, width=3)
    stroke(GOLD, *curl)
    stroke(WHITE, *curl[:3])

    stroke(VERMILION, (34,-14),(42,-13),(44,-11))
    angle = 0
    for i in range(3):
        x, y = 14-5*i, -9+8*i
        poly(INK,(x,y),(x-7,y+9),(x-29,y+11),(x-37,y+6),(x-13,y+4))
        poly(RIDGE,(x,y),(x-10,y+8),(x-29,y+9),(x-14,y+5))
        stroke(VERMILION,(x-31,y+7),(x-12,y+4),(x,y))
        stroke(SLATE,(x-20,y+8),(x-11,y+6),(x-8,y+4))
        stroke(GOLD if i==0 else FIRE,(x-16,y+5),(x-9,y+3),(x-7,y+3))


def frame(f):
    img = Image.new("RGBA", CELL)
    if f == 11:
        return img
    d = ImageDraw.Draw(img)
    wake(d, f)
    if 0 < f <= 9:
        jaws(d, f)
    if f < 2:
        for r, c in [(22,INK),(20,WINE),(16,RED),(15,INK)]:
            d.ellipse((138-r,65-r,138+r,65+r),c)
        for i in range(3):
            path = []
            for j in range(46):
                a = tau*i/3+j*.048+f
                r = 4+j*.37
                path.append((138+r*cos(a),65+r*sin(a)))
            d.line(path,VERMILION,4)
            d.line(path,FIRE,2)
            d.line(path[:28],SUN)
        for j in range(4):
            a = tau*j/4-.41*f
            path = []
            for i in range(19):
                r = 19+sin(i*.15)*6
                path.append((138+r*cos(a+i*.07),65+r*sin(a+i*.07)))
            d.line(path,INK,3)
            d.line(path[3:14],VERMILION,2)
            d.line(path[5:9],GOLD)
    if f == 6:
        d.polygon([(44,67),(131,60),(188,65),(133,70)],FIRE)
        d.polygon([(57,66),(131,63),(188,65),(133,67)],WHITE)
        d.polygon([(123,105),(135,62),(153,18),(141,65)],SUN)
        d.polygon([(123,105),(137,63),(153,18),(139,65)],WHITE)
    rng = Random(440)
    for i in range(36):
        x = (rng.randrange(180)-f*rng.randrange(3,9))%170+10
        y = 64 + sin(i*4+.52*f)*rng.randrange(25,55)
        d.line((x-4,y+1,x,y),VERMILION if i%3 else GOLD)
        if i%8==0:
            d.line((x-1,y-2,x-1,y+2), FIRE)
            d.point((x-1,y), WHITE)
    # 仅亮部泛光，轮廓保持硬边。
    embers = img.getchannel("R").point(lambda r:min(255,max(0,2*r-208)))
    glow = Image.new("RGBA",CELL,VERMILION)
    glow.putalpha(embers.filter(ImageFilter.GaussianBlur(4)).point(lambda a:min(120,round(a*.81))))
    ImageDraw.Draw(glow).rectangle((0,0,191,127),outline=0,width=2)
    img = Image.alpha_composite(glow,img)
    if f >= 8:
        for y in range(CELL[1]):
            for x in range(CELL[0]):
                if sin(x*.32+y*.24)+sin(y*.7+x*.1)+sin(y*.3-x*.15) < (f-8)*1.7-1.7:
                    img.putpixel((x,y),(0,0,0,0))
        img.putalpha(img.getchannel("A").point(lambda a:a*[.89,.63,.34][f-8]))
    return img


if __name__ == "__main__":
    sheet = Image.new("RGBA", (CELL[0]*12, CELL[1]))
    for f in range(12):
        sheet.paste(frame(f), (f*CELL[0], 0))
    sheet.save(OUT)
