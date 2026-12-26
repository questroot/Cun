"""Six ground strikes. Each 64×80 cell is anchored at the foot (32, 68)."""
from math import sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "card-demo/assets/effects/boss-areas"
RAMPS = [
    "581127 a01436 cf1846 ff3831 ff7d2e ffd081 fffff2",
    "092b3d 074848 117867 1cbc75 7de662 d9ff80 f7ffed",
    "112c74 1956af 188cdf 25c6ef 6eeefa c6ffff ffffff",
    "833b31 c7732c eda031 ffc847 ffe98c fff8d1 ffffff",
    "332577 5742ad 886bfc 6da6ff 76eaff dbfdff ffffff",
    "351934 69303d b44d32 f3782a ffb133 ffe286 fffff3",
]


def frame(kind, i):
    ramp = ["#" + c for c in RAMPS[kind].split()]
    art = Image.new("RGBA", (64, 80))
    d = ImageDraw.Draw(art)
    h = (.48, .94, 1, .87, .62, .32, .08, 0)[i]

    def shape(c, *points):
        d.polygon([(32 + round(x), 68 - round(y)) for x, y in points], ramp[c])

    def glint(x, y, r):
        shape(5, (x-r,y), (x,y+1), (x+r,y), (x,y-1))
        shape(6, (x,y+r*1.5), (x+1,y), (x,y-r*1.5), (x-1,y))

    if i < 6:
        if kind == 0:  # Raised sword, fire racing up each edge.
            y = 60*h
            shape(1, (-8,0), (-6,y-13), (0,y), (6,y-13), (8,0))
            shape(3, (-6,0), (-5,y-12), (0,y), (6,y-13), (4,0))
            shape(6, (-5,0), (-4,y-12), (0,y), (0,0))
            shape(5, (0,0), (0,y-1), (4,y-12))
            shape(2, (-3,0), (0,y-16), (3,0))
            shape(5, (-1,0), (0,y-19), (1,0))
            for s in [-1,1]:
                k = sin(i*1.9+s)*4
                shape(2, (s*3,0),(s*13,8),(s*12,21*h),(s*(17+k),37*h),
                      (s*9,27*h),(s*11,30*h),(s*6,25*h),(s*4,7))
                shape(4, (s*5,1),(s*11,11*h),(s*9,21*h),(s*(13+k),32*h),(s*5,20*h))
                shape(5, (s*3,0),(s*9,13*h),(s*6,19*h))
                shape(3, (s*6,0),(s*18,8*h),(s*22,23*h),(s*17,14*h))
            glint(-3, y-8, 4)
        elif kind == 1:  # Hooked thorn and two barbed roots.
            for x,s,r in [(-5,-1,.66),(5,1,.76),(0,1,1)]:
                def thorn(c, *pts):
                    shape(c, *((x+s*(a+(1-r)*b*.8)*r,b*h*r) for a,b in pts))
                thorn(0,(-8,0),(-8,22),(-13,34),(-7,31),(-4,46),(12,61),
                      (5,46),(5,37),(14,43),(5,28),(6,15),(12,23),(7,0))
                thorn(2,(-7,0),(-7,22),(-11,32),(-6,29),(-3,46),(12,61),
                      (3,45),(3,35),(13,42),(2,27),(3,14),(0,0))
                thorn(4,(-6,2),(-6,20),(-1,43),(12,61),(1,44),(-3,22),(2,30))
                thorn(5,(-6,22),(-12,34),(-6,30),(-4,38))
                thorn(5,(3,36),(13,42),(4,33))
                thorn(3,(-1,0),(5,14),(11,22),(4,10))
                thorn(6,(-2,43),(9,58),(0,45))
        elif kind == 2:  # Layered crests break apart into white foam.
            for s,top,w in [(-1,35,14),(1,46,11),(-1,55,1)]:
                x = s*(w+i-2)
                y = top*h
                shape(1,(-9,0),(x-6,y*.64),(x-3,y),(x+5,y),(x+6,y*.57),(9,0))
                shape(2,(-9,0),(x-5,y*.6),(x,y),(x+4,y*.89),(x+6,y*.57),(7,0))
                shape(3,(7,0),(x+3,y*.74),(x+3,y),(x-5,y-4),(x-3,y*.49),(-7,0))
                shape(4,(-5,0),(x-3,y-6),(x+3,y-5),(x+1,y*.46))
                shape(5,(1,0),(x+2,y-4),(x+4,y-2),(x+3,y*.47))
                shape(4,(x-s*6,y*.58),(x-s*4,y+2),(x+s*3,y+4),
                      (x+s*9,y),(x+s*10,y-8),(x+s*6,y-2),(x+s*2,y-2),(x,y*.4))
                for a,b,r in [(-5,-5,2),(-4,0,3),(1,3,4),(6,2,2),(9,-2,2),(10,-7,1)]:
                    u,v = 32+round(x+s*a),68-round(y)-b
                    d.ellipse((u-r,v-r,u+r,v+r),ramp[5])
                    d.ellipse((u-r,v-r,u+r-1,v-1),ramp[6])
                shape(6,(x-s*6,y-3),(x-s*4,y-2),(x-s*4,y*.45))
                shape(5,(x+s*5,y-3),(x+s*8,y-4),(x+s*9,y-11))
            for s in [-1,1]:
                shape(4,(0,0),(s*15,5),(s*23,19*h),(s*26,17*h),(s*22,23*h),(s*14,16*h))
                shape(6,(0,0),(s*9,5),(s*22,23*h),(s*14,16*h))
        elif kind == 3:  # A spear framed by unfurling gold feathers.
            for s in [-1,1]:
                for j in range(4):
                    x = s*(26-3*j)*(.72+.28*h)
                    y = (48-j*10)*h
                    base = (18-j*5)*h
                    shape(1,(0,base-6),(s*8,base-5),(x,y-8),(x,y),(s*10,base+6))
                    shape(3,(0,base-3),(s*9,base-2),(x,y-6),(x,y),(s*10,base+7))
                    shape(4,(s*3,base),(s*12,base+3),(x,y),(s*10,base+8))
                    shape(6,(s*6,base+4),(s*11,base+8),(x,y))
            y = 61*h
            shape(1,(-3,0),(-3,y*.55),(-8,y*.48),(0,y),(8,y*.48),(3,y*.55),(3,0))
            shape(3,(-2,0),(-2,y*.6),(-6,y*.54),(0,y),(6,y*.54),(2,y*.6),(2,0))
            shape(6,(-1,1),(-1,y*.58),(-4,y*.65),(0,y),(3,y*.64),(1,y*.6),(1,1))
            glint(0,y*.69,8)
        elif kind == 4:  # Five facets of a crystal fan.
            for x,w,z in [(-17,6,31),(15,7,43),(2,9,61),(-6,7,27),(10,5,19)]:
                x += (i-2)*x/12
                y = z*h
                a,b = x*.65,y*.7
                shape(0,(x*.48-w,0),(a-w,b),(x,y),(a+w,b),(x*.48+w,0))
                shape(2,(x*.48-w+1,0),(a-w+1,b),(x,y),(a+w-1,b),(x*.48+w-1,0))
                shape(3,(x*.3,0),(a,b-4),(x,y),(a-w,b))
                shape(4,(a-w,b),(x,y),(a,b-3))
                shape(6,(a,b-3),(x,y),(a+w,b))
                shape(5,(x*.3,0),(a,b-3),(a+w,b))
                shape(1,(x*.48+w,0),(a+w-1,b),(a+2,b*.47))
                shape(6,(x,y),(a-w,b),(a-w+3,b+1))
            glint(-4,43*h,4)
        else:  # Hot fissures split the copper basalt.
            for x,w,z in [(12,7,43),(-6,10,56),(-14,7,29),(5,9,22)]:
                x += (i-2)*x/8
                y = z*h
                a,b = x-w,y-6*h
                shape(0,(-w,0),(a,b),(x+1,y),(x+w,b+3*h),(x+w+1,b-9*h),(w,0))
                shape(1,(-w+2,1),(a+2,b),(x,y-9),(x*.6,4))
                shape(2,(0,0),(x,y-7*h),(x+w-1,b+2*h),(x+w-1,b-8*h))
                shape(3,(a,b),(x+1,y),(x+w,b+3),(x+2,b-3))
                shape(5,(a,b),(x+1,y),(x+4,y-2),(a+2,b))
                shape(4,(a,b),(x-3,y*.65),(a+3,y*.51),(x*.45,0),(a+1,y*.55),(x-6,y*.69))
                shape(5,(x*.28,0),(x*.38,10),(x+3,y*.6))
                shape(4,(a,b),(x+3,y*.61),(x+6,y*.63),(x+1,y*.71))
                shape(5,(a,b),(x+4,y*.63),(x+2,y*.68))

    # Impact light and ground spray, then airborne fragments on ballistic arcs.
    if i < 5:
        w = [14,21,24,20,16][i]
        shape(3,(-w,1),(-9,3),(0,7),(7,3),(w,0),(0,-4))
        shape(5,(-w+2,1),(-6,2),(2,5),(7,1),(w-1,0),(4,-2))
        shape(6,(-10,0),(0,3),(10,0),(0,-1))
    rng = Random(24+kind)
    for n in range(18):
        side = -1 if n%2 else 1
        t = i*.14+rng.uniform(.01,.27)
        x = side*(rng.uniform(0,5)+rng.uniform(9,23)*t**.58)
        y = rng.uniform(16,60)*t*(2.2-1.3*t)
        r = rng.uniform(.8,2.7)*(.86-.5*t)
        if y < 1 or r < .36: continue
        if kind == 5 and n%3:
            r *= 1.35
            shape(1,(x-r,y),(x,y+r*2),(x+r*2,y+1),(x+r,y-r))
            shape(4,(x-r,y),(x,y+r*2),(x+r*2,y+1))
        elif n%5==0:
            glint(x,y,r*1.7)
        else:
            shape(3+n%4,(x-r,y),(x,y+2*r),(x+r,y),(x-side*r,y-1.6*r))

    glow = Image.new("RGBA", art.size, ramp[3])
    glow.putalpha(art.getchannel("A").filter(ImageFilter.GaussianBlur(2.6)).point(lambda a: round(a*.76)))
    result = Image.alpha_composite(glow, art)
    result.putalpha(result.getchannel("A").point(lambda a: round(a*(1,1,1,1,.88,.53,.41,.13)[i])))
    return result


DEST.mkdir(parents=True, exist_ok=True)
preview = Image.new("RGB", (512,480), "#142333")
for k in range(6):
    sheet = Image.new("RGBA", (512,80))
    for index in range(8):
        sheet.paste(frame(k,index), (64*index,0))
    sheet.save(DEST / f"H{k+1:02d}.png")
    preview.paste(sheet, (0,k*80), sheet)
folder = ROOT / ".local/boss-areas"
folder.mkdir(parents=True, exist_ok=True)
preview.resize((1024,960), Image.Resampling.NEAREST).save(folder / "eruption-preview.png")
