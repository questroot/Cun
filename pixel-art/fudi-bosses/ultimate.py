"""Eight half-health apparitions. Each row unfolds through frame 5 and recoils on 6–7."""
from random import Random
from math import cos, sin, tau
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/boss-ultimate.png"
RAMPS = [
    "461538 942039 e94637 ff9a42 fff09a",
    "103342 176451 39c785 9aff9f f6ffbc",
    "0e2356 2756a8 21b6dc 7cffff d4fffa",
    "733432 b45a20 fc9d2b ffe383 fffbca",
    "2d2064 5844b5 887bfb 86eaff e7ffff",
    "4e1634 973022 f7551f ffbb36 fff08c",
    "202b6a 0d609b 13b5c1 7af6e6 efffff",
    "38143f 831551 ea2352 ff694c ffdc87",
]
INK, GOLD, LIGHT, WHITE = "#100c24", "#cb7933", "#ffd96a", "#fffde6"


def facet(xy, c, edge=None):
    p.polygon(xy, c, edge)


def gem(x, y, w, h):
    for i, c in enumerate((INK, GOLD, LIGHT, val, WHITE)):
        a, b = max(1, w-2*i), max(1, h-3*i)
        facet([(x-a, y), (x, y-b), (x+a, y), (x, y+b)], c)


def ring(x, y, r, c, width=1):
    p.ellipse((x-r, y-r, x+r, y+r), outline=c, width=width)


# Draw right side first. All paired features share a single axis.
def mirror():
    im.paste(im.crop((60, 0, 120, 112)).transpose(Image.Transpose.FLIP_LEFT_RIGHT), (0, 0))


def sword():
    y = 24 - t
    for i in range(3):
        a, b = y + 13*i, 3 + i*2
        path = [(64, a), (73, a-b), (78, a-2*b), (85, a-2*b+2),
                (94, a-b), (110-i*9, a-3*b+f), (98, a), (103, a-1),
                (90, a+6), (78, a+4), (67, a+b+3)]
        facet(path, mid if not i else dim, INK)
        p.line(path[:6], hot)
        p.line(path[-4:], val)
    p.rectangle((60, 5, 63, 32), dark, INK)
    for y in range(6, 28, 4):
        p.line((60, y+2, 62, y), LIGHT)
    facet([(60, 30), (72, 38), (69, 66), (66, 68), (68, 71), (66, 85), (60, 105)], bright, INK)
    facet([(60, 32), (69, 38), (64, 65), (61, 69), (64, 72), (60, 96)], dim)
    facet([(60, 43), (63, 47), (60, 79)], hot)
    for y in range(49, 80, 11):
        p.line((62, y, 67, y-6), hot)
    a = 33 - 4*t
    facet([(60, 28), (74, 31), (89, a), (84, a+10), (76, 38), (79, 45), (61, 40)], GOLD, INK)
    p.line((60, 28, 74, 31, 88, a), LIGHT, 2)
    mirror()
    gem(60, 8, 7, 5)
    gem(60, 33, 10, 14)
    for x in (53,66):
        p.line((x,49,x,65),val)
    for x in (37,83):
        p.line((x,51,x,69),val)
        gem(x,70,3,6)


def crown():
    x, y = 27 + 4*t, 19 - 2*t
    branch = [(65, 69), (73, 50), (67, y+7), (80, 39), (88, y-7), (85, 34), (x+60, 37),
              (x+62, y), (x+67, 30), (114, 25), (109, 37), (100, 42), (109, 42),
              (99, 51), (86, 52), (76, 61), (99, 59), (84, 68)]
    facet(branch, dim, INK)
    p.line(branch[:11], hot, 2)
    p.line((71, 64, 83, 46, 96, 41, 104, 33), val, 3)
    facet([(78,52),(90,43),(102,41),(91,48)],mid)
    p.line((85,29,84,42,77,48),val)
    p.line((97,36,104,38,111,31),val)
    for a,b in [(65, 42), (78, 12), (101, 62), (112, 19)]:
        gem(a,b,3,6)
    facet([(60, 36), (69, 57), (83, 48), (79, 67), (88, 73), (72, 79), (64, 98), (60, 102)], GOLD, INK)
    facet([(60, 45), (68, 62), (79, 56), (75, 68), (82, 71), (69, 74), (60, 100)], dark)
    facet([(60, 59), (67, 70), (62, 87)], mid)
    facet([(65, 81), (70, 69), (76, 68)], WHITE)
    mirror()
    gem(60, 56, 6, 12)


def cannon():
    for i in range(10):
        a = tau*i/10 + f*0.10
        def at(r, b):
            return (60+r*cos(a+b), 56+r*sin(a+b))
        facet([at(14, -.20), at(47, -.22), at(51, .04), at(38, .28), at(14,.25)], dark, INK)
        facet([at(30, -.18), at(47, -.19), at(40, -.04), at(32, .07)], mid)
        p.line([at(34,-.16), at(48,-.19), at(50, .02)], bright, 2)
        p.line([at(28, 0), at(45, .1)], GOLD, 2)
    for r,c,w in [(33,INK,21),(31,dim,12),(30,hot,2),(27,GOLD,2),(24,dark,4),(19,val,2),(15,mid,2)]:
        ring(60,56,r,c,w)
    r = int(4 + 3*t)
    p.ellipse((60-r,56-r,60+r,56+r), WHITE, hot, 3)
    p.line((60-r*3,56,60+r*3,56),WHITE)
    for i in range(8):
        a = tau*i/8 - f*.23
        gem(round(60+24*cos(a)), round(56+24*sin(a)), 3, 4)


def wings():
    for i in reversed(range(6)):
        x, y = 115 - i*6, int(30 - t*5 + i*12)
        a = 47 + 4*i
        facet([(60,a),(x-13,y+4),(x,y),(x-4,y+12),(x-13,y+18),(68,a+12)], dim, INK)
        facet([(65,a),(x-14,y+6),(x-1,y+2),(x-9,y+13),(70,a+7)], val)
        p.line((65, a, x-12, y+5, x-1, y+1), bright, 2)
        p.line((70,a+4,x-4,y+6), WHITE)
        p.line((76,a+6,x-6,y+12), mid)
    facet([(60, 14), (68, 39), (86,26), (70,54), (74,65), (60, 105)], GOLD, INK)
    facet([(60, 18), (65, 45), (69, 59), (60, 101)], hot)
    facet([(60, 26),(60, 94),(64, 62)],mid)
    mirror()
    p.ellipse((37,7,82,24), outline=hot, width=4)
    p.ellipse((37,7,82,24), outline=WHITE)
    gem(60, 51, 10, 20)
    for d in (-1,1):
        for j in range(3):
            x,y = 60+d*(20+10*j), 86-j*8+f
            p.line((x,y-16,x,y),LIGHT)
            gem(x,y,3,7)


def book():
    p.ellipse((18, 9, 101, 92), outline=val, width=2)
    for i in range(8):
        x, y = 60 + round(41*cos(tau*i/8)), 50 + round(41*sin(tau*i/8))
        gem(x,y,4,5)
    facet([(60,44),(111,30),(106,86),(88,85),(60,98)], GOLD, INK)
    for j in range(4):
        x, y = 105-j*2, 27-j*2
        facet([(60,40-j),(75,32-j),(x,y),(x-3,77-j),(76,80-j),(60,90-j)], dim, bright)
    facet([(73,39),(91,32),(89,69),(73,76)],mid)
    p.line((61,38,82,10+f,82,65,61,88),hot,2)
    for i in range(6):
        y = 43+i*6
        p.line((70,y,92-i%3*3,y-6),hot)
        p.line((80,y-3,81,y-4),dim)
    mirror()
    ring(60,59,21,INK,12)
    ring(60,59,20,hot,2)
    gem(60,59,13,22)
    facet([(60,44),(63,58),(60,72),(57,58)],dim)
    gem(60,59,3,5)


def bell():
    ring(60,18,13,INK,6)
    ring(60,18,12,LIGHT,3)
    facet([(60,18),(77,21),(84,32),(88,68),(98,80),(97,91),(60,100)],dark,INK)
    facet([(64,25),(75,25),(81,31),(85,70),(95,89),(71,91)],dim)
    for i in range(3):
        y = 37 + 13*i
        gem(75+i, y, 5, 6)
    for y,x in [(29,85),(69,90),(80,98),(89,99)]:
        p.line((60,y+7,x,y),INK,7)
        p.line((60,y+7,x,y),GOLD,5)
        p.line((60,y+6,x,y-1),LIGHT,2)
    facet([(65,74),(72,67),(66,47),(68,54),(72,33),(74,53),(84,46),(78,65),(87,62),(80,78)],mid)
    facet([(68,71),(69+f%3,61),(73,65),(76+f%3,51),(80,69),(72,75)],val)
    p.line((75,44,72,55,76,59,71,71),hot,2)
    mirror()
    gem(60,50,8,17)
    p.ellipse((22,88,97,104),INK,hot,3)
    p.ellipse((36,92,83,101),val,bright,2)
    p.line((60,91,60,96+2*t),WHITE,4)
    for x in (32,88):
        p.line((x,40,x,65),val)
        gem(x,39,3,5)
        gem(x,61,4,7)


def tide():
    for i in range(2):
        x,y = 75 + i*12 + 2*t, 11 + i*26
        path = [(60,102),(88,94),(107,84),(115,y+27),(105,y+34),(104,y+16),
                (x+11,y+4),(x-8,y),(x-19,y+9),(x-14,y+19),
                (x-14,y+11),(x-5,y+8),(x+3,y+17),(x+2,y+39),(60,y+57)]
        facet(path, (dark,dim)[i],INK)
        p.line([(104,y+33),(100,y+19),(x+7,y+4),(x-8,y+1),(x-16,y+9),(x-15,y+17)],hot,5)
        p.line([(104,y+33),(100,y+19),(x+7,y+4),(x-8,y+1),(x-16,y+9),(x-15,y+17)],bright,2)
        facet([(x-10,y+13),(x-9,y+6),(x+2,y+3),(x+5,y+8),(x+11,y+11),
               (x+6,y+9),(x+6,y+16),(x+1,y+11),(x,y+18),(x-3,y+12),(x-8,y+15)],hot)
        for j in range(8):
            u,v = x-7+j*2, y+12+(f*2+3*j)%11
            p.ellipse((u-1,v-1,u+1,v+1), bright)
        p.line([(x+5,y+11),(x+12,y+23),(x+10,y+37),(x-4,y+51)],mid,5)
        p.line([(x+6,y+14),(x+9,y+22),(x+8,y+35),(x-7,y+51)],val,2)
        facet([(103,y+42),(106,y+16),(111,y+8),(107,y+31),(114,y+28)],val)
    p.line((65,92,84,83,92,71,89,61),val,2)
    p.line((71,94,89,82,98,68),mid,2)
    p.line((62,102,88,95,104,82,114,62),mid,5)
    p.line((62,102,88,95,104,82,114,62),hot,2)
    mirror()
    for i,c in enumerate((INK,bright,dim,mid,hot)):
        ring(60,68,22-i*3,c,4)
    gem(60,68,9,15)
    p.line((60,20,60,84),bright)
    gem(60,35,4,8)


def wolf():
    p.ellipse((27,9,92,74),dim,hot,2)
    p.ellipse((32,14,87,69),mid,bright,2)
    facet([(60,21),(77,29),(100,6),(94,37),(110,32),(99,48),(111,53),(93,61),(106,72),
           (83,70),(94,83),(72,79),(60,69)],dark,INK)
    facet([(79,34),(98,10),(87,40)],mid)
    facet([(82,31),(98,10),(87,28)],bright)
    facet([(60,21),(78,36),(94,33),(84,44),(99,45),(83,52),(93,56),(71,66),(60,57)],dim)
    facet([(60,31),(73,40),(91,35),(81,53),(64,59)],INK)
    facet([(64,43),(75,43),(86,39),(75,50),(69,50)],hot)
    p.line((66,44,74,44,83,41),WHITE,2)
    facet([(75,42),(74,48),(76,45)],INK)
    for x,y in [(83,41),(83,54),(78,65)]:
        facet([(x-3,y+3),(x+5,y+1),(x+14,y-5),(x+7,y+5),(x+12,y+7),(x+1,y+9)],dim)
        p.line((x,y+2,x+14,y-5,x+11,y+1),mid)
    p.line((87,36,104,10,96,38),val)
    h = 79 + 5*t if f != 5 else 75
    facet([(60,57),(82,54),(84,66),(74,h),(60,h+4)],INK,dim)
    facet([(60,55),(76,53),(80,63),(69,60),(60,64)],dim)
    facet([(60,54),(69,55),(60,62)],INK)
    p.line((60,53,67,53),val,2)
    for x,y,l in [(61,63,5),(66,62,6),(73,61,15),(78,60,6)]:
        facet([(x-2,y),(x+2,y),(x-2,y+l)],bright)
    facet([(60,h-3),(68,h-13),(68,h-5),(75,h-16),(71,h-3),(60,h+2)],hot)
    p.line((83,60,78,68,79,72,69,h-1),mid,2)
    p.line((94,16,91,25,95,22,88,39),mid,2)
    mirror()
    gem(60,30,5,11)

def wisps(sheet, row):
    """Small trailing spirits share the top of the charge vortex's palette."""
    tile = Image.new("RGBA", (96,64))
    q = ImageDraw.Draw(tile)
    q.polygon([(1,6),(10,7),(5,2),(15,5),(21,3),(30,9),(21,16),(9,14),(2,17),(11,11)],INK)
    q.polygon([(2,6),(19,7),(20,4),(29,9),(20,13),(21,9)],val)
    q.line((7,13,15,11,21,12),mid)
    q.line((20,7,26,9,21,10),hot,2)
    q.ellipse((46,14,81,49),INK,dark,3)
    for j in range(3):
        pts = []
        for i in range(25):
            a = j*tau/3 + i*.17
            r = 29 - i
            pts.append((63+r*cos(a),32+r*sin(a)))
        q.line(pts,INK,8)
        q.line(pts,dim,5)
        q.line(pts[4:],mid,4)
        q.line(pts[10:],val,2)
        q.line(pts[17:],hot)
    q.ellipse((60,29,66,35),WHITE,val)
    sheet.paste(tile, (row*96,896))

def build():
    global im, p, dark, dim, mid, val, hot, bright, f, t
    sheet = Image.new("RGBA", (960,960))
    for row, draw in enumerate((sword,crown,cannon,wings,book,bell,tide,wolf)):
        dark,dim,mid,val,hot = ["#"+s for s in RAMPS[row].split()]
        bright = WHITE
        wisps(sheet,row)
        for f,t in enumerate((0,1,2,3,4,4,3,2)):
            im = Image.new("RGBA", (120,112))
            p = ImageDraw.Draw(im)
            draw()
            # Loose outward sparks and a broken edge as the apparition is spent.
            rng = Random(row * 137)
            for j in range(28):
                x = rng.randint(6, 113)
                y = (rng.randint(0,90) - f*(1+j%3)) % 90 + 11
                if im.getpixel((x,y))[3] == 0:
                    p.line((x,y,x-1,y+3), mid, 2)
                    p.line((x,y,x,y+1), hot)
            if f >= 6:
                for j in range((f-5)*78):
                    x,y = rng.randrange(120),rng.randrange(112)
                    r = rng.randint(2,5)*(f-5)
                    facet([(x-r,y-2),(x,y-r),(x+r//2,y+2),(x-r,y+r)],(0,0,0,0))
            mask = im.getchannel("A")
            rim = Image.new("RGBA", im.size, INK)
            rim.putalpha(mask.filter(ImageFilter.MaxFilter(3)))
            rim.alpha_composite(im)
            halo = Image.new("RGBA",im.size, mid)
            glow = im.convert("L").filter(ImageFilter.GaussianBlur(2.5))
            halo.putalpha(glow.point(lambda x: min(x*2,190)))
            halo.alpha_composite(rim)
            sheet.paste(halo,(120*f,112*row))
    sheet.save(OUT)


if __name__ == "__main__":
    build()
