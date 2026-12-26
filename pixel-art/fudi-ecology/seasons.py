"""Seasonal crowns from Fudi's original scenery, plus drawn blooms and winter wood."""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageColor

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/fine/scenery"
KINDS = ("camphor", "pine", "charred_pine", "snow_pine", "reeds", "lotus", "shrub")
CELL = 224
BARK = ("#292637", "#5b3f43", "#906143", "#d2975c")
FROST = ("#657397", "#a2c7de", "#e4f6f4")
FALL = ("#261935", "#6e273b", "#b84329", "#ef8936", "#ffcb50", "#fff4b4")
BUD = ("#421e40", "#b94958", "#de797d", "#ffb6a6", "#fff2d5")
PINE = ("#162136", "#153d46", "#307050", "#6bab52", "#c4cf54", "#ffec99")
GOLD = ("#281925", "#624035", "#946740", "#c78a3f", "#f2cf74", "#fff3bf")
rng = np.random.default_rng(751)


def grade(image, palette, amount):
    """Repaint the sunlit and shaded planes separately, keeping the painted relief."""
    rgba = np.array(image)
    colors = np.array([ImageColor.getrgb(c) for c in palette])
    light = rgba[:, :, :3] @ [.27, .58, .15]
    for ch, channel in enumerate(colors.T):
        target = np.interp(light, np.linspace(0, 233, len(palette)), channel)
        rgba[:, :, ch] = rgba[:, :, ch] * (1 - amount) + target * amount
    return Image.fromarray(rgba)


def blooms(image, kind):
    art = Sprite(CELL, CELL)
    r, g, b, a = np.array(image).astype(float).transpose(2, 0, 1)
    if kind == "shrub":
        mask = (r > 140) & (r > g * 1.6)
    else:
        mask = (g > 108) & (g > r) & (np.arange(CELL)[:, None] < 128)
    points = np.argwhere(mask & (a > 200))
    for y, x in rng.permutation(points)[:51 if kind == "shrub" else 80]:
        for dx, dy in rng.integers(-5, 6, (4, 2)):
            u, v = int(x + dx), int(y + dy)
            if not (3 < u < CELL - 3 and 4 < v < CELL - 4):
                continue
            art.line(u-2, v+1, u+2, v+1, BUD[1])
            art.circle(u, v, 2, BUD[2], True)
            art.line(u-2, v, u+1, v, BUD[3])
            art.line(u, v-2, u, v+1, BUD[4])
            art.px(u, v, GOLD[4])
    image.alpha_composite(art.composite())


def wood(art, path, width):
    # Thin highlights trace the sunlit left edge. Wet snow catches on broad forks.
    for i, ((x,y),(u,v)) in enumerate(zip(path,path[1:])):
        w = max(1, round(width * (1 - i/len(path)) ** 1.5))
        flat = abs(u-x) > abs(v-y)
        for n in range(w):
            tone = BARK[0] if n in (0,w-1) else BARK[3 if n == 2 else 2 if n <= w/2 else 1]
            dx,dy = (0,n-w//2) if flat else (n-w//2,0)
            art.line(x+dx,y+dy,u+dx,v+dy,tone)
        if w>2:
            art.circle(x,y,w//2,BARK[1],True)
            art.line(x-1,y-w//3,x-w//3,y,BARK[2])
        if flat and w>2:
            for t in np.arange(0,.9,.08):
                a,b = int(x+(u-x)*t),int(y+(v-y)*t)-w//2
                art.circle(a,b,int(rng.integers(2,4)),FROST[0],True)
                art.circle(a,b-2,2,FROST[1],True)
                art.line(a-1,b-4,a+1,b-4,FROST[2])
        if i:
            for sign in [-1,1]:
                ex = int(np.clip(x+sign*rng.integers(7,24),16,204))
                ey = max(12,y-int(rng.integers(6,26)))
                art.line(x, y, ex, ey, BARK[0])
                art.line(x-1, y, ex-1, ey, BARK[1])
                art.line(ex, ey, ex + sign*8, ey-2, BARK[1])
                art.line(ex, ey, ex - sign*2, ey-7, BARK[1])
                art.line(ex, ey, ex+sign*4, ey-8, BARK[0])


def leafless(base, tree):
    art = Sprite(CELL, CELL)
    if tree:
        wood(art, [(111,136),(99,107),(91,85),(98,57),(79,46),(72,28),(57,24)], 14)
        wood(art, [(96,72),(104,45),(128,36),(132,15),(143,14)], 9)
        wood(art, [(104,45),(97,28),(77,20),(72,10)], 5)
        wood(art, [(96,96),(58,85),(48,65),(27,50),(26,31)], 10)
        wood(art, [(59,86),(42,91),(29,86),(15,98)], 8)
        wood(art, [(112,151),(138,110),(154,84),(188,81),(199,63)], 14)
        wood(art, [(135,124),(153,125),(180,113),(192,124),(208,117)], 9)
        wood(art, [(152,88),(153,67),(143,53),(155,36),(177,35)], 6)
        wood(art, [(94,63),(68,60),(55,45),(46,47)], 6)
        mask = Image.new("L", base.size)
        ImageDraw.Draw(mask).polygon([(0,223),(0,190),(62,173),(86,148),(99,133),(98,107),(118,117),
                                      (125,139),(150,123),(150,125),(137,148),(202,222)], 255)
        base.putalpha(Image.composite(base.getchannel("A"), Image.new("L",base.size), mask))
        return Image.alpha_composite(art.composite(), grade(base, BARK[:3]+FROST[:2], .47))
    for path in [
        [(99,213),(112,180),(134,158),(145,110),(151,75),(170,48)],
        [(100,215),(86,181),(71,140),(35,131),(12,99)],
        [(98,217),(96,172),(80,114),(83,83),(57,56),(53,38)],
        [(98,214),(126,163),(163,143),(194,104),(202,97)],
        [(98,219),(118,157),(106,110),(127,82),(128,51)],
    ]:
        wood(art,path,9)
    for x, y in [(40,132),(57,59),(148,75),(150,80),(161,145),(128,60),(132,63)]:
        art.circle(x,y,4,BUD[0],True)
        art.circle(x-1,y-1,3,FALL[2],True)
        art.line(x-2,y-3,x,y-3,BUD[4])
    return art.composite()


def winter_marsh(base,lotus):
    art = Sprite(CELL,CELL)
    if lotus:
        for x,y in [(57,69),(148,37),(194,128)]:
            for n in range(5):
                u = (106+x)//2+n-6
                art.line(106+n,209,u,y+50,GOLD[4-n])
                art.line(u,y+50,x+n-2,y,GOLD[4-n])
            art.polygon([(x-18,y-5),(x+17,y-7),(x+6,y+13),(x-6,y+14)],BARK[1])
            art.ellipse(x-18,y-13,x+17,y,GOLD[3])
            art.line(x-12,y-13,x+3,y-13,FROST[2])
            art.line(x-16,y-10,x-4,y+8,GOLD[2])
            art.line(x+8,y-2,x+1,y+12,GOLD[0])
            art.line(x-13,y-10,x+8,y-11,GOLD[4])
            for u in range(x-12,x+15,8):
                art.circle(u,y-7,2,BARK[0],True)
        for x,y in [(139,135),(58,145),(115,182)]:
            for u in range(-42,42):
                top = round(-12 + u*u*.014 + 3*np.sin(u*.22) + 5*np.sin(u*.08))
                bottom = round(19 + 5*np.sin(u*.25) - abs(u)*.19)
                shade = int(2+np.cos(u*.30)*.8+np.cos(u*.14)*.68)
                art.line(x+u,y+top,x+u,y+bottom,GOLD[max(1,shade)])
                art.line(x+u,y+bottom-2,x+u,y+bottom,GOLD[0])
                if u%10 == 0: art.line(x,y+4,x+u,y+top,GOLD[4])
                art.line(x+u,y+top-2,x+u,y+top,GOLD[4])
                if -16<u<15:
                    art.line(x+u,y+top-4,x+u,y+top,FROST[1])
                    art.px(x+u,y+top-4,FROST[2])
    else:
        for i in range(21):
            x = int(rng.integers(77,143))
            u = int(rng.integers(32,190))
            y = int(rng.integers(96,191))
            side = 1 if u > x else -1
            v = u + side*int(rng.integers(17,31))
            art.polygon([(x,213),(u,y+6),(v,y+27),(u+side*5,y),(u-side*3,y)],GOLD[i%3+1])
            art.line(x,213,u,y,GOLD[i%3+2])
            art.line(u,y,v,y+27,GOLD[3])
        for x,y,d in [(58,77,-1),(85,34,-1),(146,65,1),(166,109,1),(105,103,-1)]:
            art.line(x,y,100,210,GOLD[1])
            art.line(x-1,y,99,210,GOLD[4])
            for i in range(25):
                u,v = x+d*i,y-8+i*i//36
                dy = int(rng.integers(2,8))
                art.line(u,v-4,u+d*5,v+dy,GOLD[2+i%3])
                art.line(u,v-dy,u+d*5,v,FROST[i%2])
                art.line(u,v-dy,u+d,v-dy+1,FROST[2])
    for x in range(73,146,5):
        h = int(rng.integers(2,11))
        art.ellipse(x-6,211-h,x+7,216,FROST[0])
        art.ellipse(x-6,210-h,x+6,212,FROST[1])
        art.line(x-4,210-h,x+2,210-h,FROST[2])
    roots = grade(base, GOLD, .93)
    alpha = np.array(roots.getchannel("A"))
    v,u = np.indices(alpha.shape)
    alpha[v<(188 if lotus else 137)+13*np.sin(.13*u)+7*np.cos(.19*u)] = 0
    alpha[(u<44) | (u>166)] = 0
    roots.putalpha(Image.fromarray(alpha))
    frame = art.composite()
    frame.alpha_composite(roots)
    return frame


def seasonal(base,kind):
    r,g,b,a = np.array(base).astype(float).transpose(2,0,1)
    leaves = np.clip((g-r+8)*.15,0,1)
    if kind in ("camphor","shrub"):
        spring = grade(base, PINE, leaves*.65)
        blooms(spring, kind)
        autumn = grade(base, FALL, leaves)
        return spring, autumn, leafless(base.copy(), kind=="camphor")
    if kind in ("reeds","lotus"):
        spring = grade(base, PINE, .84 if kind=="reeds" else leaves*.72)
        autumn = grade(base, GOLD, .87)
        if kind=="lotus":
            petals = (r>g+15) & (b>g*.68) & (np.arange(CELL)[:,None]<97)
            autumn = Image.composite(grade(base,FALL,.93),autumn,Image.fromarray(petals))
        return spring, autumn, winter_marsh(base,kind=="lotus")
    # Only snow on the upper lip of each bough. Never bronze the needles.
    edge = base.getchannel("A").filter(ImageFilter.MinFilter(5))
    rim = (np.roll(np.asarray(edge),4,axis=0)<85) & (a>95) & (g>=r*.78)
    snow = (g>123) & (g>b*.67) & (g>=r*.81)
    spring = grade(base, PINE, leaves*.38)
    autumn = grade(base, ("#141e38","#173444","#4a6960","#83904c","#dfb44c","#ffe891"), leaves*.43)
    winter = grade(base, ("#243750","#367082","#7ea4ae","#cdf1ff","#fffdec"), leaves*.54)
    if kind=="snow_pine":
        spring = grade(base, PINE, .53)
        autumn = grade(base, ("#121f42","#1c5251","#65b07f","#fff5ba"), .34)
    winter = Image.composite(grade(base,FROST,1), winter, Image.fromarray(rim|snow))
    return spring, autumn, winter


if __name__=="__main__":
    sheet = Image.new("RGBA",(CELL*len(KINDS),CELL*3))
    for i,kind in enumerate(KINDS):
        source = Image.open(OUT/(kind+".png")).convert("RGBA").resize((CELL,CELL),Image.Resampling.LANCZOS)
        for j,frame in enumerate(seasonal(source,kind)):
            sheet.paste(frame,(i*CELL,j*CELL))
    sheet.save(OUT/"seasons.png",optimize=True)
