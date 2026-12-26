"""蚀月狩主。月相仪、狼首与四肢分层绘制，半血后仪环解体。"""
from functools import cache
from math import sin, cos, pi, tau
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[2] / "card-demo/assets"
K, S, B, D, U, I, L, W = "#100f21", "#211833", "#362758", "#4a4180", "#686aaa", "#97aae0", "#c9dff1", "#fffbe9"
R, V, A, G, F = "#512333", "#94502e", "#d48c37", "#ffc64f", "#fff0a4"
P, Q, Z = "#6932a4", "#a34eff", "#e3a2ff"
RED, H, CORAL = "#af1745", "#f23351", "#ff8064"

# 腰偏移、肩高变化、颈部前探、仰头角、颚间距、前后掌位移。
GATHER = [
    (-3,  2, -5, -3,   0, 2, -11,-21,  0, 0),
    (-5,  7, 11, -3,  -3, 1,   3,  0, -2, 0),
    (-2,  3,  6, -5,  11, 2,  -6, -4,  1, 0),
    ( 0,  4,  5, -3, -10, 1,   5,  0,  2, 0),
    (-4,  4, -4, -6,   8, 2,  -9,-12, -1, 0),
]
STRIKE = [
    ( 4, -1, -3,  3, -14, 6,  27,-30,  1, 0),
    ( 6, -5, -1,  4,  -5, 7,  28,-20,-17,-12),
    ( 2, -2, -8, -1,  24, 7,   7, -9, -2, 0),
    ( 0,  0,-15, -6,  55, 8,  -6, -4,  2, 0),
    ( 2, -3,-12,  2,   6, 5,  12,-39,  2, 0),
]


@cache
def phase_disc(eclipse, phase):
    # 五档明暗分界沿纬线推进。暗面朝右下，满月保留红色月海与金色轮廓。
    bright = ("#bc2046", "#ec314f", "#ff6855", "#ff9b67", "#ffcd89", "#ffefd0") if eclipse else (
        "#a65735", "#d98635", "#ffb944", "#ffdb76", "#fff1aa", "#ffffe7")
    tile = Image.new("RGBA", (101, 101))
    ink = ImageDraw.Draw(tile)
    edge = (255, 48, 87) if eclipse else (255, 179, 62)
    for y in range(-50, 51):
        for x in range(-50, 51):
            r = (x*x+y*y)**.5
            if r > 20.45:
                halo = max(0, 1 - (r-20)/(12+4*phase))
                alpha = round((58 + 25*phase) * halo**2)
                if alpha: ink.point((50+x, 50+y), (*edge, alpha))
                continue
            # 斜置月相轴，外轮廓恒定，亮面面积逐级增长。
            across = .8*x + .6*y
            along = .8*y - .6*x
            width = max(0, 20.5**2 - along**2)**.5
            terminator = (-.72, -.41, 0, .55, 1.0)[phase] * width
            if across > terminator:
                color = K if eclipse else S
                if r < 18 and (x, y) in ((7, -2), (9, 10), (0, 13)): color = U
            else:
                depth = min(20.5-r, terminator-across+1.5)
                shade = 0 if depth < 1 else 1 if depth < 2 else 2 if depth < 4 else 3
                if depth >= 3 and across < -4+phase*3: shade += 1
                if depth >= 4 and (x+6)**2+(y+7)**2 < 73: shade += 1
                if any((x-u)**2+(y-v)**2 < s*s for u,v,s in
                       [(-11,-4,3), (-8,-1,2), (7,6,4), (4,11,2), (-5,10,2), (12,-5,2)]):
                    shade -= 1
                color = bright[max(0,shade)]
            ink.point((50+x, 50+y), color)
    for i in range(phase*2):
        angle = i*tau/8 - pi*.5
        x, y = round(50+24*cos(angle)), round(50+24*sin(angle))
        size = 1 + int(phase == 4 and i%2 == 0)
        ink.line((x-size,y,x+size,y), bright[3])
        ink.line((x,y-size-1,x,y+size+1), bright[4])
        ink.point((x,y), W)
    ink.line((36,41,40,41), bright[4])
    ink.line((38,39,38,43), bright[5])
    ink.point((38,41), W)
    return tile


def render(eclipse, frame) -> dict[str, Image.Image]:
    parts = {}

    def layer(name):
        parts[name] = Image.new("RGBA", (144, 140))
        return ImageDraw.Draw(parts[name])

    dark, flame, light = (RED, H, CORAL) if eclipse else ("#126080", "#24cbc8", "#99fff0")
    colors = dict(k=K, s=S, b=B, d=D, u=U, i=I, l=L, w=W, r=R, v=V, a=A,
                  g=G, f=F, o=dark, c=flame, m=light, p=P, q=Q, z=Z, h=H)

    def line(color, width, *points):
        ink.line(points, color, width, joint="curve")

    def poly(color, *points):
        ink.polygon(points, color)

    def oval(x, y, rx, ry, color, edge=None, width=1):
        ink.ellipse((x-rx, y-ry, x+rx, y+ry), color, edge, width)

    def stamp(x, y, rows):
        for v, row in enumerate(rows.splitlines()):
            for u, key in enumerate(row):
                if key != " ":
                    ink.point((x+u, y+v), colors[key])

    def stud(x, y, size):
        oval(x, y, size+1, size+1, K)
        oval(x, y, size, size, dark, A)
        oval(x, y-1, size-1, size-1, flame)
        ink.point((x-1, y-1), W)

    def star(x, y, c):
        line(c, 1, (x, y-2), (x, y+2))
        line(c, 1, (x-1, y), (x+1, y))
        ink.point((x, y), W)

    dx = dy = dip = reach = angle = gap = fx = fy = bx = by = 0
    skill = -1
    power = hit = 0.0
    if frame < 6:
        t = tau*frame/6
    elif frame < 14:
        t = tau*(frame-6)/8
        dx, dip, reach, gap = 1, 3, 2, 1
    elif frame < 16:
        t = frame*pi
        dx, dy, dip, reach, angle, gap = (-6, -1, -4, -4, 15, 4) if frame == 14 else (-3, 2, 2, -1, 3, 2)
        fx, fy = -2, -3
    else:
        skill, i = divmod(frame-16, 12)
        t = i*tau/12+skill*.72
        windup = [.15, .37, .68, .88, 1, 0, 0, 0, 0, 0, 0, 0][i]
        hit = [0, 0, 0, 0, 0, .8, 1, .93, .78, .52, .26, .08][i]
        power = max(windup, hit)
        dx, dy, dip, reach, angle, gap, fx, fy, bx, by = [
            round(windup*a+hit*b) for a, b in zip(GATHER[skill], STRIKE[skill])]
        if skill == 0 and 5 <= i <= 8:
            fy += (-14, -6, 4, 12)[i-5]
        if skill == 1 and 5 <= i <= 8:
            by += (5, 0, -5, -1)[i-5]
            fy += (-2, 0, 4, 10)[i-5]
    wave = round(2*sin(t))
    x, y = 66+dx, 78+dy+wave
    neck = y+dip
    fierce = W if power > .6 else light

    def moon():
        nonlocal ink
        # 天球内刻月相，破环后十二块弧刃依次偏离原轨。
        cx = x-7
        cy = 51+round((dy+wave+dip)*.15)
        r = 32
        oval(cx, cy, 29, 29, B, R, 2)
        oval(cx, cy, 27, 27, S, V)
        for n in range(22):
            a = n*2.4
            radius = 8+n%6*3
            u, v = cx+round(radius*cos(a)), cy+round(radius*sin(a))
            ink.point((u, v), Q if eclipse else I)
        for side in (-1, 1):
            line(V, 1, (cx-15, cy-13*side), (cx+15, cy+13*side))
        # 月面与活动外圈分绘，三点围猎和封途的星位始终压在月面之上。
        ink = layer("moon_face")
        disc = phase_disc(eclipse, 2 if eclipse else 0).crop((30, 30, 71, 71))
        disc.putalpha(disc.getchannel("A").point(lambda a: 255 if a == 255 else 0))
        parts["moon_face"].paste(disc, (cx-20, cy-20))
        ink = layer("orbit")
        for n in range(12):
            a = tau*n/12 + (.5 if eclipse else .1)*t/12
            radius = r
            if eclipse:
                radius += 5+round(2*sin(3*a+t)+power*(4 if skill != 2 else 7))
                radius = min(cy-9, radius)
            def point(dr, da):
                return (cx+round((radius+dr)*cos(a+da)), cy+round((radius+dr)*sin(a+da)))
            if eclipse:
                poly(K, point(-6,-.17), point(3,-.2), point(6,.24), point(-4,.12))
                poly(P, point(-5,-.16), point(1,-.17), point(5,.22), point(-2,.1))
                poly(Z, point(-2,-.14), point(1,-.17), point(5,.22))
                line(F, 1, point(-2, -.16), point(5, .22))
                line(Q, 2, point(-5, -.13), point(-3, .08))
                stud(*point(0,-.08), 2)
            else:
                arc = [point(0, -.28+j*.07) for j in range(9)]
                line(K, 8, *arc)
                line(V, 6, *arc)
                line(G, 3, *arc)
                line(F, 1, *[point(-1, -.28+j*.07) for j in range(9)])
                line(R, 2, point(-4, -.22), point(3, -.22))
                stud(*point(0, 0), 3)
                if n%3 == 0:
                    poly(A, point(2, -.08), point(9, 0), point(2, .08))
                    line(F, 1, point(2, -.08), point(9, 0))
        # 月盘随招式解印，三点围猎与十字封猎各有独立的星位。
        if skill == 2:
            for n in (-1, 0, 1):
                u = cx-10+n*round(6+power*5)
                v = cy-12-round(power*10*(1-abs(n)))
                stud(u, v, 2+round(2*power))
                star(u, v, fierce)
        if skill == 4:
            reach = round(24*power)
            for a, b in ((1, 0), (0, 1)):
                start = cx-a*reach, cy-b*reach
                end = cx+a*reach, cy+b*reach
                line(S, 5, start, end)
                line(flame, 3, start, end)
                line(W, 1, start, end)
            stud(cx, cy, 5)
            star(cx, cy, W)

    def tuft(a, b, width, silver=True):
        vx, vy = b[0]-a[0], b[1]-a[1]
        length = (vx*vx+vy*vy)**.5
        def point(f, d):
            return (round(a[0]+f*vx+d*vy/length), round(a[1]+f*vy-d*vx/length))
        shade, mid, high, edge = (U, I, L, W) if silver else (B, P, Q, Z)
        poly(S, point(0,-width), point(.52,-width), b, point(.52,width), point(0,width))
        poly(shade, point(0,-width+1), point(.43,-width+1), b, point(.55,width-1), point(0,width-1))
        poly(mid, point(0,0), point(.44,-width+1), b, point(.54,width-2), point(0,width-2))
        poly(high, point(0,-1), point(.44,-width+1), b, point(.45,1))
        line(edge, 1, point(.1,-width+2), point(.46,-width+1), b)

    def tail():
        h = 41+round(5*cos(t)) + (round(10*hit) if skill == 1 else 0)
        root = (x-18, y)
        bend = (x-44, y+3+round(4*sin(t)))
        tip = (x-52, h)
        line(K, 16, root, bend, (tip[0]+2, tip[1]+22))
        line(B, 13, root, bend, (tip[0]+2, tip[1]+22))
        line(D, 7, (x-22, y-2), (x-41, y-1), (tip[0]+4, tip[1]+21))
        line(Q if eclipse else I, 2, (x-25, y-4), (x-42, y-4), (tip[0]+3, tip[1]+22))
        for n in range(4):
            tx = x-41-n*2
            ty = h+35-n*4
            tuft((tx, ty), (tx-8, ty-15), 5, not eclipse)
        line(V, 4, (x-41, y-5), (x-40, y+7))
        line(G, 2, (x-42, y-5), (x-41, y+7))
        stud(x-41, y+1, 2)
        line(V, 5, (x-55, h+15), (x-43, h+20))
        line(G, 2, (x-55, h+14), (x-43, h+19))
        stud(x-49, h+17, 3)
        tuft((x-50, h+14), (x-48, h-6-wave), 7)
        line(G, 2, (x-50, h+9), (x-48, h-5-wave))

    def leg(front, near):
        root = (x+(17 if front else -20)+(0 if near else 8), (neck if front else y)+2)
        if front:
            px, py = (97+fx, 121+fy) if near else (114+fx//3, 117)
            if not near and skill == 1:
                px, py = 113+round(10*hit), 117-round(13*hit)
            if not near and skill == 4:
                px, py = 113-round(8*hit), 117-round(10*hit)
        else:
            px, py = (36+bx, 121+by) if near else (59+bx//2, 117+by//2)
        if 6 <= frame < 14:
            i = (frame-6 + 4*near + 3*front) % 8
            px += [8, 4, 0, -4, -8, -5, 1, 6][i]
            py += [0, 0, 0, 0, 0, -4, -8, -5][i]
        u, v = root
        if front:
            knee = ((u+px)//2-6, (v+py)//2)
            ankle = (px-3, py-6)
        else:
            knee = (u+7, v+9)
            ankle = (px-2, py-6)
        joints = [root, knee]
        if not front:
            joints.append((px-3, (knee[1]+py)//2))
        joints.append(ankle)
        line(K, 13, *joints)
        line(B if near else S, 10, *joints)
        line(D if near else B, 5, *((a-2,b) for a,b in joints))
        line(U if near else D, 2, *((a-3,b) for a,b in joints))
        if not near:
            line(V, 4, (px-7, py-11), (px-1,py-7), (px+2,py-9))
            line(A, 1, (px-7, py-12), (px-1,py-8), (px+2,py-10))
            stamp(px-5, py-4, """  ddbbs
 ubdbbss
 ddbbbssskk
ubbbssbsssss
sskbskuskus""")
            return
        oval(*knee, 6, 6, R, K)
        oval(*knee, 5, 5, D, A, 2)
        stud(*knee, 2)
        if not front:
            tuft((x-17, y+5), (x-30, y+1), 4)
            tuft((x-17, y+9), (x-28, y+6), 3)
        for offset in (-1, 4):
            u = px-3
            v = py-10+offset
            line(R, 5, (u-5,v-2), (u,v+1), (u+5,v-2))
            line(A, 3, (u-5,v-2), (u,v+1), (u+5,v-2))
            line(F, 1, (u-5,v-3), (u,v), (u+5,v-3))
        stamp(px-7, py-5, """  aiuudduuav
 vguiiuuubga
 aguuuddduavv
auuiiiuudddbbv
guuudduduubuuav
gudagfbdagfbdagf
vbbkvagkbvagkbvag
 sskk vgkk vgkk vg""")
        if front and hit > .3:
            for n in range(3):
                line(fierce, 1, (px+3+n*2, py-2+n), (px+10+n, py-7+n*3))

    def body():
        # 贴近胯骨的星纹，随脊柱俯仰。
        oval(x-19, y+1, 15, 15, B, K)
        oval(x+15, neck+1, 16, 18, S, K)
        poly(B, (x-25, y-12), (x+17, neck-14), (x+27, neck+8),
             (x+8, neck+17), (x-10, y+12), (x-23, y+13))
        poly(D, (x-29, y-8), (x-18, y-14), (x+9, neck-14), (x+1, neck-4), (x-16, y+4))
        line(U, 3, (x-27, y-9), (x-17, y-13), (x+11, neck-13))
        for i in range(4):
            tuft((x-6+i*5, y+8+dip*i//4), (x-14+i*5, y+17+dip*i//4), 4)
        marks = [(x-18, y-2), (x-10, y+3), (x-4, y-5), (x+1, neck-3)]
        line(P if eclipse else U, 1, *marks)
        for u,v in marks:
            star(u, v, Z if eclipse else L)
        line(G, 2, (x-16,y-13), (x-12,y-8), (x-4,y-12), (x+2,neck-9))
        for i in range(3):
            u, v = x-27+i*6, y-10
            tuft((u+6,v), (u-4, v-7+wave), 4, not eclipse)
        if eclipse:
            for i in range(5):
                u, v = x-26+i*5, y-12
                tuft((u, v), (u-9, v-10-round(4*sin(t+i))), 4, False)

    def mane():
        for n in range(9):
            u = x+18+(n-4)**2//2
            v = neck-21+n*5
            extra = 9 if eclipse else 0
            px = u-19-extra+round(3*sin(t+n*.7))
            py = max(8, min(109, v+(n-4)*(4 if eclipse else 3)+wave))
            if eclipse:
                tuft((u-11, v), (px-6, py-4), 6, False)
            tuft((u, v), (px, py), 7)
        for n in range(5):
            u = x+27+(n-3)**2//2
            v = neck-15+n*5
            tuft((u, v), (u-20, v-8+n*4), 7)
        for n in range(3):
            u, v = x+24+n*4, neck+1-n*4
            tuft((u, v), (u-6, v+23-n*2), 6)
        # 镂金花肩甲与护心镜。
        u, v = x+17, neck+2
        for n in (2, 1, 0):
            a = u-2*n
            b = v+4*n
            poly(S, (a-10,b-4), (a-8,b+3), (a,b+8), (a+10,b+2), (a+11,b-6))
            line(A, 3, (a-10,b-3), (a-8,b+2), (a,b+6), (a+9,b+1))
            line(F, 1, (a-10,b-4), (a-8,b+1), (a,b+5), (a+9,b))
        oval(u, v-2, 9, 9, V, K)
        oval(u, v-2, 7, 7, D, G, 2)
        stud(u, v-2, 5)
        star(u, v-2, W)

    def head():
        a, b = x+22+reach, neck-25
        # 两耳前后错位，长吻后缘与颚轴衔接。
        poly(K, (a+9,b+6), (a+21,b-15), (a+23,b+5))
        poly(U, (a+12,b+5), (a+21,b-12), (a+20,b+6))
        line(L, 2, (a+15,b), (a+20,b-11))
        poly(K, (a+7,b+10), (a+33,b+12), (a+33,b+18+gap), (a+9,b+24))
        if gap:
            poly(RED, (a+15,b+16), (a+29,b+16+gap), (a+23,b+18+gap))
            line(CORAL, 1, (a+15,b+16), (a+28,b+15+gap))
        stamp(a+10, b+16+gap, """         w        w
  illl   lw      lw
 iillllliillllllllllll
  uiillllllllllllllliii
    iiiiiliiiiiiiuuuu
       uuuuuuu""")
        stamp(a-1, b-3, """    i        lll  f
   lii   lllwwllifga
   lllllllwwlliifggaa
  iilllwwlliuiigggvagu
 lliwwlliiuuiiagavvvvg
iiilllllliuiagavvddbagv
 iilllliiiiaggvduuubvagv
  illliuuugfagavvvvrrvgg
 iwwlluiuaaaggggafvrrragg
 iilliiuvagvuuvvaaaggggagv
  llliuiiaguuuuvvvrrvaaggav
 illiwliuddaauuubbkkkrrvvavg
lliwwliiuddugduukkkkkkkbvaagv
  illiidduuudduubkccccmkkvaavg
 ilwwlluudduuddddbkooooklliagiiiiiikkk
liillliuuddduududdbbssillllluuiuuukkks
 wwllliuuuuuuuiiillllllllllllllllikks
illliuiduuuiilllwwwwwwllllllllllliii
  liuuiuuuillllliiiuiiiiuiuiiuiiiuu
 iiullllliilllbbskkkkwkkwkkkwkkwkk
ilillwwllliuiuu      lw w   w  w
  iilllliiiii        lw
 iilliuiiuiu          w
 iiuiiuiu
   uuu""")
        poly(K, (a+3,b+8), (a-9,b-18), (a+14,b+1))
        poly(I, (a+3,b+7), (a-7,b-15), (a+12,b+1))
        poly(B, (a+4,b+5), (a-4,b-10), (a+9,b+1))
        poly(Q if eclipse else U, (a+5,b+3), (a-1,b-7), (a+7,b+2))
        line(W, 1, (a+3,b+6), (a-7,b-15), (a+10,b-1))
        line(A, 3, (a-2,b), (a+8,b-4))
        line(G, 1, (a-2,b-1), (a+8,b-5))
        stud(a+11,b+6,3)
        if frame not in (4, 14):
            line(fierce, 2, (a+17,b+9), (a+21,b+10))
            ink.point((a+20,b+10), W)
        else:
            line(K, 3, (a+16,b+10), (a+21,b+10))
        if angle:
            parts["head"] = parts["head"].rotate(angle, resample=Image.Resampling.NEAREST, center=(a+5, b+11))

    ink = layer("moon")
    moon()
    ink = layer("tail")
    tail()
    ink = layer("far_hind_leg")
    leg(False, False)
    ink = layer("far_front_leg")
    leg(True, False)
    ink = layer("body")
    body()
    ink = layer("near_hind_leg")
    leg(False, True)
    ink = layer("near_front_leg")
    leg(True, True)
    ink = layer("mane")
    mane()
    ink = layer("head")
    head()
    return parts


if __name__ == "__main__":
    from layers import save_layers, outline

    phases = Image.new("RGBA", (505, 202))
    for row in range(2):
        for phase in range(5):
            phases.paste(phase_disc(row, phase), (phase*101, row*101))
    phases.save(ASSETS / "fudi/boss-motion/moon-phases.png")
    for eclipse, key in [(False, "H08"), (True, "H08-eclipse")]:
        frames = [render(eclipse, i) for i in range(76)]
        save_layers(key, frames, outline_color=K)
        if not eclipse:
            image = outline(frames[0], K).resize((288, 280), Image.Resampling.NEAREST)
            image.crop(image.getbbox()).save(ASSETS / "characters/bosses/H08.png")
