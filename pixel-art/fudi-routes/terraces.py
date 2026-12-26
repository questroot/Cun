"""Stone fronts follow the actual traversable landings. World units per texel: 2.5."""
from pathlib import Path
from math import sin
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/routes"
STONE = ["#231f2b", "#353035", "#494043", "#625256", "#7e6659", "#998361",
         "#b19b79", "#d3bd90", "#ffe5ac", "#453f36", "#475244", "#718052", "#a6974a"]
RNG = random.Random(1405)


def pave(d, ground):
    # The staggered apron joins the stair landing to the mirror and the beacon.
    rng = random.Random(731)
    slab = ("#625256", "#7e6659", "#8a765f", "#998361", "#a69070", "#b19b79")
    for row, y in enumerate(range(12, 187, 10)):
        x = 118
        while x < 233:
            w = 10 if x == 118 and row % 2 else rng.randint(15, 22)
            cx, cy = x + w//2, y + 5
            edge = min(abs(cx - 174) - 33 + max(0, 40-cy, cy-147),
                       abs(cy - 122) - 46 + max(0, cx-165))
            if not ground[y:y+10, x:x+w].all():
                x += w
                continue
            if edge < rng.randint(-8, 9):
                r = x+w-1
                chip = rng.choice((1, 1, 2, 4))
                tone = rng.choice((2, 3, 3, 4))
                d.polygon([(x+1,y),(r-chip,y),(r,y+chip),(r,y+8),(r-1,y+9),
                           (x+chip,y+9),(x,y+9-chip),(x,y+1)], STONE[3])
                d.polygon([(x+1,y),(r-chip,y),(r-1,y+chip),(r-1,y+8),
                           (x+chip,y+8),(x,y+8-chip),(x,y+1)], slab[tone])
                d.line((x+1,y,r-chip,y),slab[tone+1])
                d.line((x,y+1,x,y+4),slab[tone+1])
                for _ in range(3):
                    u, v = rng.randint(x+2,r-4), rng.randint(y+2,y+7)
                    d.line((u,v,u+rng.randrange(3),v),slab[tone+rng.choice((-1,1))])
                if chip == 4 and edge > -17:
                    d.line([(r-4,y),(r-6,y+3),(r-5,y+4),(r-7,y+5)], STONE[3])
                if edge > -11 and rng.randrange(3):
                    a = rng.randint(x, r-8)
                    d.polygon([(a,y+9),(a+2,y+6),(a+7,y+9)], STONE[10])
                    d.line((a+1,y+7,a+4,y+7),STONE[11])
                    d.point((a+6,y+8), STONE[12])
            elif edge < 18 and rng.randrange(2):
                a, b = rng.randint(x,x+w-8), rng.randint(y+1,y+6)
                r = a+rng.randint(3,6)
                d.polygon([(a,b),(r-2,b),(r,b+2),(a,b+3)],STONE[3])
                d.line((a,b,r-2,b-1),STONE[6])
                d.line((a,b+1,r-2,b+1),STONE[4])
                d.line((a+5,b+3,a+7,b+3),STONE[11])
            x += w


def landing(area, left, top, width, height, center, radius, rise):
    img = Image.new("RGBA", (width, height))
    d = ImageDraw.Draw(img)
    paths = Image.open(OUT / f"{area}-paths.png")
    region = paths.crop((left//5, top//5, (left+width*2.5)//5, (top+height*2.5)//5))
    clearance = np.asarray(region.resize(img.size, Image.Resampling.BILINEAR))
    solid = clearance[:, :, 0] >= 32
    base = np.arange(height)[:, None]
    # Take the southern lip, avoiding separate roads further down the valley.
    inside = solid & (base < (center[1]+radius+26-top)/2.5)
    rim = np.where(inside, base, 0).max(axis=0)
    rim = Image.fromarray(rim.astype("uint8")[None, :]).filter(ImageFilter.GaussianBlur(2))
    ys = np.asarray(rim)[0].astype(int)
    wall = Image.new("RGBA", img.size)
    face = ImageDraw.Draw(wall)
    for x, y in enumerate(ys):
        dist = (x*2.5 + left - center[0]) / radius
        weight = min(1, (1.05 - dist)*5, (1.48 + dist)*3)
        if area == "kilnwood":
            weight = min(weight, (x-98)/22)
        if area == "causeway":
            weight = min(weight, (x-26)/20)
        if area == "refuge" and dist < -0.75:
            weight = min(1, (x*2.5+left-2685)/215)
        if weight <= 0 or y < 2 or (x>width*.5 and y<height*.32): continue
        h = int(rise * weight)
        for j in range(h+19):
            t = j/(h+19)
            if y+j < height and clearance[y+j,x].max() < 46:
                d.line((x+round(j*.22), y+j,x+round(j*.22)+2,y+j), (11, 14, 24, int(168*(1-t*t)*weight)))
        for j in range(-4, h):
            # No wall over the original lane, a repaired deck or a standable tile.
            if j+y < 0 or j+y >= height or clearance[y+j, x].max() > 47: continue
            row, v = divmod(j-4, 9)
            brick, u = divmod(x+row*8, 17)
            bit = (brick*17+row*7+brick*row)%7
            light = 4 + (bit < 3) - int(1.65*max(j,0)/rise) - int(dist>.46)
            if v==0 or u==0 or (u==1 and v==8): light=1
            elif v==1 or u==1: light+=1
            elif v==8 or u==16: light-=1
            if j<4: light = [4,6,7,6,8,5,4,1][j+4] - int(x%19==0)*2
            if j==h-1: light=0
            if RNG.random()<.12 and j>4: light += RNG.choice((-1,1))
            if j>4 and sin(x*.30)+sin(x*.09+j*.12)>1.42+j*.02:
                light = RNG.choice((9,10,10,11))
            face.point((x,y+j), STONE[max(0,light)])
    img.alpha_composite(wall)
    if area == "refuge":
        # Use the raw five-unit cells, just like Maps.walkable. The offset of 32
        # encodes the ground edge, with another 22 units of clearance for feet.
        ground = np.asarray(region.resize(img.size, Image.Resampling.NEAREST))[:, :, 0] >= 32
        pave(d, ground)
        for i in range(8):
            x = 38+i*10
            rows = np.flatnonzero(ground[:, x:x+10].all(axis=1))
            y, end = int(rows[0]), int(rows[-1])+1
            assert np.all(ground[y:end, x:x+10])
            d.rectangle((x,end,x+9,end+9+i*3),STONE[3])
            for k in range(6):
                yy = y + (end-y)*k//6
                last = y + (end-y)*(k+1)//6-1
                tone = RNG.choice((5,6,6))
                d.rectangle((x,yy,x+9,last),STONE[tone])
                d.line((x,yy,x+8,yy-2),STONE[4])
                d.line((x,yy,x,last),STONE[2])
                d.line((x+1,yy,x+1,last),STONE[4])
                d.line((x+2,yy,x+2,last-1),STONE[7])
                for _ in range(6):
                    d.point((x+RNG.randint(3,9),yy+RNG.randint(0,15)),STONE[tone+RNG.choice((-1,1))])
            for yy in (y, end):
                d.rectangle((x,yy-4,x+9,yy),STONE[3])
                if yy == end:
                    d.line((x,yy,x,yy+8+i*3), STONE[1])
                    for step in range(5,9+i*3,7):
                        d.line((x,yy+step,x+9,yy+step-1),STONE[2])
                        d.line((x+1,yy+step+1,x+9,yy+step),STONE[4])
                d.rectangle((x,yy-4,x+8,yy-1),STONE[6])
                d.line((x,yy-4,x+8,yy-4),STONE[8])
                if i in (0,7):
                    if yy == end:
                        yy += 14
                    d.rectangle((x-1,yy-15,x+9,yy),STONE[1])
                    d.rectangle((x,yy-11,x+8,yy-1),STONE[4])
                    d.rectangle((x+2,yy-9,x+6,yy-3),"#24534e")
                    d.polygon([(x+4,yy-9),(x+6,yy-6),(x+4,yy-3),(x+2,yy-6)],STONE[8])
                    d.rectangle((x-2,yy-17,x+10,yy-12),STONE[6])
                    d.rectangle((x-1,yy-16,x+9,yy-14),STONE[7])
                    d.line((x-1,yy-17,x+9,yy-17),STONE[8])
    img.save(OUT / f"{area}-terrace.png", optimize=True)


if __name__ == "__main__":
    landing("refuge", 2600, 1920, 412, 308, (3212, 2160), 365, 44)
    landing("causeway", 940, 2050, 292, 174, (1296, 2100), 240, 32)
    landing("kilnwood", 3090, 1980, 340, 206, (3542, 2016), 340, 31)
