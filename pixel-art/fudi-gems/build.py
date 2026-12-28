"""Bake the jeweler's rotating stones and cutting bench on an integer pixel grid."""
from math import sin, cos, pi, tau
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi"
INK = "#111123"
COLORS = [
    ["#400f33","#8d123d","#cc1a42","#ff3d50","#ff896c","#ffdda7"],
    ["#10324e","#0b655d","#0d9780","#25d98d","#8bffc2","#ecffbc"],
    ["#54213a","#b3482b","#e6812a","#ffbc37","#ffe481","#feffcd"],
    ["#191b58","#293ab4","#2d65ed","#219dff","#76edff","#c7ffff"],
    ["#450d56","#791e85","#aa2ad3","#f03fee","#ff93d8","#ffe3ff"],
]


def glint(d, x, y, r):
    d.line((x-r, y, x+r, y), "#fff7d7")
    d.line((x, y-r-1, x, y+r+1), "white")
    d.rectangle((x-1, y-1, x+1, y+1), "white")


def jewel(kind, turn):
    # A faceted crown above a tapered pavilion. Rotate the rigid vertices before projection.
    palette = COLORS[kind]
    n = [4, 6, 5, 10, 10][kind]
    angle = tau * turn - pi/2
    def ring(radius, h):
        result = []
        for k in range(n):
            a = angle + tau*k/n
            r = radius * (.59 if kind == 4 and k % 2 else 1)
            result.append((round(40+cos(a)*r), round(40+sin(a)*r*.73+h), sin(a)))
        return result
    stone = Image.new("RGBA", (80, 80))
    draw = ImageDraw.Draw(stone)
    rim = ring(34, 1)
    table = ring(18, -10)
    for i in sorted(range(n), key=lambda i: rim[i][2]+rim[i-1][2]):
        a, b = rim[i-1][:2], rim[i][:2]
        c, e = table[i][:2], table[i-1][:2]
        light = cos(angle + (i-.5)*tau/n + 2.18)
        draw.polygon([a, b, (40,73)], palette[2 if light > 0 else 0], INK)
        draw.line([a,(40,72)],palette[3])
        m = ((a[0]+b[0])//2, (a[1]+b[1])//2)
        draw.polygon([a,m,(40,72)],palette[3 if light > .3 else 1])
        draw.polygon([a,b,c,e],palette[round(2+2*light)], INK)
        draw.polygon([a,e,c],palette[round(3+2*light)])
        draw.line([a,b],palette[5 if light > 0 else 3])
        draw.line([a,e],palette[4])
    for i in range(n):
        a, b = table[i-1][:2], table[i][:2]
        draw.polygon([a,b,(43,35)],palette[(i+int(turn*n))%3+1])
        draw.line([a,b],palette[5])
    draw.line([table[0][:2],(43,35),table[n//2][:2]],palette[4])
    glint(draw,*min(table,key=lambda v:v[0]+v[1])[:2],4)
    edge = Image.new("RGBA",stone.size,INK)
    edge.putalpha(stone.getchannel("A").filter(ImageFilter.MaxFilter(5)))
    edge.alpha_composite(stone)
    return edge


def rough():
    im = Image.new("RGBA",(80,80))
    d = ImageDraw.Draw(im)
    d.polygon([(4,46),(12,21),(28,12),(42,7),(66,21),(75,49),(64,63),(31,73),(9,63)],INK)
    for c,pts in [
        ("#46344a",[(7,45),(15,22),(41,10),(64,23),(72,49),(60,61),(30,70),(11,60)]),
        ("#ac897a",[(15,22),(41,10),(55,18),(31,31),(7,45)]),
        ("#ecd29a",[(17,22),(41,10),(29,21),(13,30)]),
        ("#76596a",[(32,31),(55,18),(63,23),(56,36),(46,42)]),
        ("#887180",[(7,45),(32,32),(31,46),(22,54)]),
        ("#302a40",[(13,57),(30,58),(45,42),(55,38),(70,49),(58,61),(30,70)]),
        ("#574765",[(30,65),(45,47),(56,42),(52,54)]),
        ("#d39754",[(53,19),(49,32),(30,38),(35,46),(21,55),(32,44),(27,36),(45,30)]),
        ("#ec8139",[(41,27),(49,31),(37,48),(31,37)]),
        ("#ffe9a5",[(40,29),(43,35),(35,42),(33,36)])]:
        d.polygon(pts,c)
    d.line([(19,23),(24,29),(20,35),(25,41)],INK,2)
    d.line([(60,24),(55,34),(62,46),(53,57)],"#d89b61",2)
    glint(d,39,36,4)
    return im


def stones():
    icons = Image.new("RGBA",(288,48))
    icons.paste(rough().resize((48,48),Image.Resampling.NEAREST))
    spin = Image.new("RGBA",(24*80,5*80))
    for k in range(5):
        for i in range(24):
            art = jewel(k,i/24)
            spin.paste(art,(80*i,80*k))
            if i == 0:
                icons.paste(art.resize((48,48),Image.Resampling.NEAREST),((k+1)*48,0))
    icons.save(OUT/"gems.png")
    spin.save(OUT/"gem-turn.png")


def wheel(frame):
    """Grinding wheel, housing and spindle turn around the same contact axis."""
    im = Image.new("RGBA", (72, 72))
    d = ImageDraw.Draw(im)
    for i in range(20):
        a = i*tau/20 + frame*.42
        tooth = [(36+round(cos(a+dt)*r),36+round(sin(a+dt)*r)) for dt,r in [(0,29),(.07,35),(.28,31),(.35,27)]]
        d.polygon(tooth,"#e1faff" if i%3 else "#889bae",INK)
    for r,c in [(31,"#566d88"),(29,"#d7eff4"),(27,"#8391a4"),(21,"#485470"),(16,"#d3b475"),(13,INK)]:
        d.ellipse((36-r,36-r,36+r,36+r),c)
    for i in range(6):
        a=frame*23+i*60
        d.arc((11,11,61,61),a,a+24,"#d4e8ed",2)
    d.pieslice((2,2,70,70),168,363,"#193236",INK)
    d.arc((3,3,69,69),173,356,"#d9a335",2)
    d.arc((8,8,64,64),178,356,"#80b0a3",3)
    d.polygon([(20,35),(29,19),(43,19),(52,35)],"#284b51",INK)
    for r,c in [(11,"#160f1b"),(9,"#9d5626"),(7,"#ecbc68"),(4,"#673537"),(2,"#ffe696")]:
        d.ellipse((36-r,36-r,36+r,36+r),c)
    return im


def bench(i):
    im = Image.new("RGBA",(212,164),"#0b1420")
    d = ImageDraw.Draw(im)
    for radius, ink in [(112,"#0e1c27"),(92,"#112633"),(72,"#15303b"),(50,"#193844")]:
        d.ellipse((106-radius,85-radius,106+radius,85+radius), ink)
    for r in [60,65]:
        d.ellipse((106-r,74-r,106+r,74+r),outline="#926237" if r==65 else "#37505a")
    for j in range(24):
        a=tau*j/24
        d.line((106+cos(a)*62,74+sin(a)*62,106+cos(a)*67,74+sin(a)*67),"#dba851")
    for x in (5,205):
        d.line((x,12,x,150),"#7e5739")
        for y in (7,156): d.polygon([(x-4,y),(x,y-5),(x+4,y),(x,y+5)],"#ffd681")
    d.ellipse((20,121,191,154),"#091020")
    for y,r,h,col in [(137,69,13,"#aa7242"),(132,65,12,"#5e443c"),(126,63,13,"#254755"),
                       (123,74,14,"#af6532"),(119,74,13,"#efbf68"),(117,71,12,"#20202b"),
                       (116,60,10,"#416575"),(114,50,9,"#172b38")]:
        d.ellipse((106-r,y-h,106+r,y+h),col,INK)
    for x in [49,66,146,163]:
        d.line((x,135,x,142),"#ffc869",2)
    d.polygon([(92,137),(106,132),(120,137),(106,148)],"#fab754",INK)
    d.polygon([(96,137),(106,133),(116,137),(106,145)],"#2c5361",INK)
    glint(d,106,138,2)
    if i == 31:
        return im
    # Chip the silhouette in three passes. Keep scars on the stone between passes.
    shape = rough()
    x,y=66,42
    if i>=7:
        pen=ImageDraw.Draw(shape)
        pen.polygon([(0,0),(66,0),(0,63)],(0,0,0,0))
        pen.polygon([(6,58),(52,15),(34,45),(26,54)],"#926249","#ffc56b")
    if i>=14:
        pen.polygon([(28,0),(79,0),(79,60)],(0,0,0,0))
        pen.polygon([(43,17),(72,53),(54,43)],"#fd7941","#ffa654")
    if i>=21:
        pen.polygon([(0,42),(40,79),(0,79)],(0,0,0,0))
        pen.polygon([(0,79),(79,40),(79,79)],(0,0,0,0))
        pen.polygon([(15,55),(33,34),(51,49),(36,62)],"#ffbd53","#fff8bd")
    im.alpha_composite(shape,(x,y))
    for n in range(3):
        elapsed=i-7*(n+1)
        if elapsed<0: continue
        for j in range(12):
            k=min(elapsed+1,5+j%5)
            px=106+(-1 if (j+n)%2 else 1)*(15+(j*13%46)*k/(5+j%5))
            py=84-4*k+76*(k/(5+j%5))**2
            r=2+j%4
            d.polygon([(px-r,py),(px-1,py-r),(px+r,py+1),(px,py+r)],"#876252",INK)
            d.line((px-1,py-r,px+r,py+1),"#efae62")
    if 0<i<26:
        t=i%7
        inward=min(1,i/5,(26-i)/5)
        side=1 if 9<=i<17 else -1
        cx=round(106+side*(47-23*inward+(3-t)*4))
        cy=round(-35+69*inward+sin(t*pi/6)*11)
        if i>=17: cy+=16
        for width,c in [(19,INK),(15,"#835129"),(9,"#d2ac69"),(6,"#28495a")]:
            d.line((cx+side*18,-3,cx,cy),c,width)
        im.alpha_composite(wheel(i),(cx-36,cy-36))
        if inward>=.92:
            for j in range(23):
                a=j*2.4
                dist=8+(j*7+i*9)%36
                sx,sy=cx-side*12,cy+29
                d.line((sx+cos(a)*dist,sy+sin(a)*dist,sx+cos(a)*(dist-6),sy+sin(a)*(dist-6)),
                       ["#ffd54c","#fffaca","#ff6a26"][j%3])
            glint(d,cx-side*12,cy+29,7)
    for x in [39,146]:
        d.polygon([(x,100),(x+15,92),(x+27,97),(x+27,115),(x+11,120),(x,114)],"#26394b",INK)
        d.polygon([(x,100),(x+15,92),(x+27,97),(x+12,105)],"#84a7ab",INK)
        d.line((x+13,106,x+13,118),"#fcbd67",2)
        d.line((x+3,103,x+3,113),"#4c6883",3)
    if i>=25:
        r=3*(i-24)
        d.ellipse((106-r,85-r,106+r,85+r),"#ffe381")
        glint(d,106,85,2*r)
    return im


def workbench():
    sheet=Image.new("RGBA",(212*8,164*4))
    for i in range(32):
        sheet.paste(bench(i),(212*(i%8),164*(i//8)))
    sheet.save(OUT/"gem-cut.png")


if __name__ == "__main__":
    stones()
    workbench()
