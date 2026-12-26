"""覆潮渊君。螺壳与潮翼两套动作，按遮挡顺序绘制原生 144×140 图层。"""
from math import cos, sin, pi, tau, radians
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[2] / "card-demo/assets"
K, S, B, D, U, I, L = "#0d0b22", "#171634", "#232454", "#293d7b", "#3565a0", "#649fd0", "#accfee"
R, V, A, G, F = "#56233d", "#99502f", "#dc8333", "#ffc345", "#fff2aa"
T, C, J, M, W = "#15445f", "#087f91", "#1acbb9", "#85ffe0", "#f5fff5"
P, Q = "#784897", "#d698c8"

# 身躯、持戟臂、戟角、施法臂与翼尖的位移。五招分别抬环、平刺、举珠、劈斩、交叉开翼。
CHARGE = [
    (-3,  3, -8, -5, -24,  9,  2,  8),
    (-6,  2,-10,  6,  46, -7, -2, 13),
    ( 0,  5,  1, -8, -16,  7, -9,  6),
    (-5, -2,-11,-15, -56, -4, 11, -6),
    (-1,  4,-15,  8, -74, 18,  0, 16),
]
RELEASE = [
    ( 1, -4,  3,  7,  13, -13,-15,-11),
    ( 6, -1,  6, -3,  64,  -5,  8, -5),
    ( 0, -5, -4,-11, -30,  -2,-24,-10),
    ( 5,  3,  4, 14, 109,  -9, -8,  7),
    ( 2, -4,  7,-11,  30, -14,  9,-13),
]


def bezier(a, b, c, d):
    points = []
    for n in range(33):
        t = n/32
        u = 1-t
        points.append(tuple(round(u**3*i + 3*u*u*t*j + 3*t*t*u*k + t**3*l)
                            for i, j, k, l in zip(a, b, c, d)))
    return points


def render(tide, frame) -> dict[str, Image.Image]:
    parts = {}

    def layer(name):
        parts[name] = Image.new("RGBA", (144, 140))
        return ImageDraw.Draw(parts[name])

    def line(color, width, *points):
        ink.line(points, color, width, joint="curve")

    def poly(color, *points):
        ink.polygon(points, color)

    def oval(x, y, rx, ry, color, edge=None, width=1):
        ink.ellipse((x-rx, y-ry, x+rx, y+ry), color, edge, width)

    def jewel(x, y, r, light=J):
        oval(x, y, r+1, r+1, K)
        oval(x, y, r, r, T)
        oval(x, y-1, r-1, r-1, light)
        ink.point((x-1, y-1), W)

    def stamp(x, y, rows):
        colors = dict(k=K, s=S, b=B, d=D, u=U, i=I, l=L, r=R, v=V,
                      a=A, g=G, f=F, c=C, j=J, m=M, w=W, p=P, q=Q)
        for dy, row in enumerate(rows.splitlines()):
            for dx, key in enumerate(row):
                if key != " ":
                    ink.point((x+dx, y+dy), colors[key])

    dx = dy = ax = ay = tilt = bx = by = fold = 0
    strength = 0.0
    if frame < 6:
        phase = frame*tau/6
    elif frame < 14:
        phase = (frame-6)*tau/8
        dx, dy = 2, 2
        tilt = 10
    elif frame < 16:
        phase = frame*pi
        dx, dy = (-6, 3) if frame == 14 else (-2, 1)
        bx, by, tilt, fold = -4, 7, -26, 10
    else:
        skill, i = divmod(frame-16, 12)
        phase = i*tau/12+skill*.35
        a = [.12, .38, .66, .92, 1, 0, 0, 0, 0, 0, 0, 0][i]
        b = [0, 0, 0, 0, 0, .90, 1, .96, .77, .53, .26, .08][i]
        dx, dy, ax, ay, tilt, bx, by, fold = [
            round(a*h+b*k) for h, k in zip(CHARGE[skill], RELEASE[skill])]
        strength = max(a, b)
    bob = round(2*sin(phase))
    x = (72 if tide else 79)+dx
    y = (59 if tide else 74)+dy+bob
    glow = M if strength > .6 else J

    def orbit(cx, cy, rx, ry, angle, front):
        def point(t):
            return (round(cx+rx*cos(t)*cos(angle)-ry*sin(t)*sin(angle)),
                    round(cy+rx*cos(t)*sin(angle)+ry*sin(t)*cos(angle)))
        start = 0 if front else pi
        arc = [point(start+pi*i/56) for i in range(57)]
        line(K, 5, *arc)
        line(V, 3, *arc)
        line(G, 1, *arc)
        for i in (4, 20, 36, 52):
            px, py = arc[i]
            oval(px, py, 2, 2, A, K)
            ink.point((px, py-1), F)
        px, py = point(start + (.35+phase*.36) % pi)
        jewel(px, py, 2, glow)

    def wing(sign):
        # 翼骨牵住水绡，鱼尾状下缘随水流卷动。
        reach = 59 - max(0, fold//2)
        crest = max(14, y-34+fold+round(3*cos(phase+sign)))

        def at(u, v):
            return x+sign*u, v

        root = at(13, y-4)
        peak = at(reach, crest)
        rim = bezier(root, at(29, y-4), at(reach-10, crest+3), peak)
        edge = bezier(peak, at(reach-13, crest+23), at(reach+3, y+7), at(62, y+18))
        poly(B, *rim, *edge, at(47, y+13), at(44, y+31), at(27, y+44), at(11, y+34))
        for i in range(4):
            a = reach-i*9
            top = rim[32-i*6]
            tip = at(a+2, y+18+i*9+round(4*sin(phase+i)))
            ribs = bezier(top, at(a-14, crest+22), at(a-2, y+20), tip)
            poly(D, *ribs, at(a-12, tip[1]-11), at(a-18, y+1))
            line(U, 3, *ribs[4:])
            line(C, 1, *ribs)
            wave = bezier(tip, at(a-12, tip[1]-2), at(a-8, tip[1]-18), at(a-20, tip[1]-11))
            line(S, 5, *wave)
            line(C, 3, *wave)
            line(glow, 1, *wave)
            line(M, 1, *wave[1:7])
            line(I, 1, *ribs[9:17])
            for j in (11, 21):
                u, v = ribs[j]
                ink.point((u-sign*4, v+3), L)
            u, v = ribs[19]
            line(U, 1, (u-sign*3, v-3), (u-sign*5, v), (u-sign*3, v+5))
            line(I, 1, (u-sign*3, v-2), (u-sign*3, v+2))
            ink.point((u-sign*3, v), M)
        line(K, 7, *rim)
        line(A, 4, *rim)
        line(F, 1, *rim)
        for i in (12, 19, 26):
            p, q = rim[i]
            poly(V, (p-4*sign, q+1), (p+sign*3, q-9), (p+sign*4, q+3), (p, q+9))
            line(G, 2, (p-3*sign, q+1), (p+sign*3, q-9))
            jewel(p, q, 2, glow)
        px, py = peak
        line(G, 2, peak, (px+sign*2, py-6))
        line(F, 1, peak, (px+sign*2, py-6))
        jewel(px, py, 3, M)

    def shell():
        # 螺旋分腔的珠母层，最深处嵌一只青铜仪盘。
        cx, cy = x-25, y-7
        oval(cx, cy, 34, 36, S, K, 2)
        oval(cx, cy, 32, 34, U, V, 3)
        for i in range(12):
            angle = i*tau/12
            def pt(r, t=0):
                return round(cx+r*cos(angle+t)), round(cy+r*sin(angle+t))
            poly(B, pt(24, -.29), pt(32), pt(25, .28), (cx, cy))
            poly(P, pt(23, -.26), pt(31), pt(22), pt(15, -.20))
            line(I, 2, pt(31), pt(20, -.12))
            line(Q, 1, pt(30), pt(22, -.12))
            if 3 <= i <= 9:
                poly(V, pt(28, -.2), pt(41, .14), pt(30, .21))
                line(G, 2, pt(29, -.19), pt(41, .14))
                line(F, 1, pt(36), pt(41, .14))
            jewel(*pt(31), 2)
        coil = []
        for n in range(100):
            t = n*.143
            r = 2+.241*n
            coil.append((round(cx+r*cos(t)), round(cy+r*sin(t))))
        line(K, 8, *coil)
        line(C, 6, *coil)
        line(J, 4, *coil)
        line(M, 2, *coil)
        for p in coil[40::7]:
            oval(*p, 2, 2, G, V)
        orbit(cx, cy, 42, 15, .61, False)
        orbit(cx, cy, 42, 15, .61, True)
        jewel(cx, cy, 5, glow)

    def tendril(index):
        sign = -1 if index%2 == 0 else 1
        depth = index//2
        cycle = phase+index*1.76
        reach = [49, 37, 23][depth] + round(5*cos(cycle))
        if index == 1:
            reach = min(131-x, reach)
        height = [88, 103, 114][depth] + round(5*sin(cycle))
        root = (x+sign*(8-depth), y+8)
        end = (x+sign*(reach-6), height)
        curve = bezier(root, (x+sign*reach, y+14), (x+sign*(reach+8), height-14), end)
        curl = bezier(end, (end[0]-sign*13, height+10),
                      (end[0]-sign*14, height-8), (end[0]-sign*5, height-5))
        path = curve+curl[1:]
        for start, end_i, width in [(0, 15, 12), (12, 26, 9), (24, 34, 7), (32, 47, 5), (45, 65, 3)]:
            part = path[start:end_i]
            line(K, width+2, *part)
            line(B, width, *part)
            line(U, max(1, width//2), *((px-1, py-1) for px, py in part))
            line(J, 1, *((px-sign*(width//3), py) for px, py in part))
        for i in (16, 21, 26, 32):
            px, py = path[i]
            oval(px, py, 2, 2, A, V)
            ink.point((px-1, py-1), F)
        line(M, 1, *curl[-9:])

    for n in range(2):
        ink = layer(f"tendril_{n}")
        tendril(n)
    if tide:
        for side in (-1, 1):
            ink = layer("wing_left" if side < 0 else "wing_right")
            wing(side)
    else:
        ink = layer("shell")
        shell()

    # 披风的三层鱼鳍和贝甲束腰。
    for n in range(4, 6):
        ink = layer(f"tendril_{n}")
        tendril(n)
    ink = layer("cloak")
    for j in (-2, 2, -1, 1, 0):
        tx = x+j*10+round(4*sin(phase+j))
        ty = (118 if tide else 108) - abs(j)*7 + bob
        u = x+j*5
        poly(S, (u-8, y+3), (u+8, y+3), (tx+6, ty-14), (tx, ty), (tx-8, ty-12))
        poly(D, (u-6, y+5), (u+3, y+8), (tx+3, ty-12), (tx, ty-3), (tx-6, ty-13))
        line(C, 3, (u-3, y+9), (tx-5, ty-11), (tx, ty-4))
        line(J, 1, (u-4, y+12), (tx-5, ty-11), (tx, ty-4))
        line(G, 1, (tx-7, ty-12), (tx, ty-2), (tx+5, ty-11))
        jewel(tx, ty-10, 2, glow)

    for n in (2, 3):
        ink = layer(f"tendril_{n}")
        tendril(n)

    # 外盘在头盔后旋转，盘缘每三格一颗螺钿。
    ink = layer("halo")
    cy = y-20
    radius = 25 if tide else 18
    oval(x, cy, radius, radius, S, V, 3)
    oval(x, cy, radius-1, radius-1, None, G)
    oval(x, cy, radius-5, radius-5, B, A)
    for n in range(24):
        a = n*tau/24 + phase/8
        px = x+round((radius-3)*cos(a))
        py = cy+round((radius-3)*sin(a))
        if n % 3 == 0:
            jewel(px, py, 2, glow)
        else:
            line(G, 1, (px, py), (px+round(2*cos(a)), py+round(2*sin(a))))
    orbit(x, cy, radius+8, 9, -.34, False)

    # 胸甲
    ink = layer("breastplate")
    stamp(x-17, y-12, """        ss     sssssss
    suuubbbs  ssuuddbbbs     uu
  uudduiilluuuddddddduiiiilluuusb
 kbbbudddduuuibbbsssddbbuudddbbs
  ksubbdduiilluuuiuuililliuudbsk
   kkuubbbduuuuilllllliudddbbsk
    suigggavbbbbbuuuuuuaaggfds
     sbuuaaggavvbbbbbavggaudds
     sbbbuuaafgaggggggaaudbbs
      sbdbbdddagffffgaudbbbs
      sduuddduuvgaagvudduuds
       sbbuuuddbvagvbbbuubs
       sddbbuddbgagbbuddbbs
        sbbuuudbbgbduuuubs
        sdddbbuuubiuubbdds
        sbbuuuubbbbbduuubs
        sduudbbuuuuubbudds
         sgaaubbbbbbuaags
         srrvgggaaagggvrs
          sbbvvagggavvbs
          suudbbvavbbdus
           sgauubbbuags
            svggggggvs""")
    jewel(x+2, y-2, 7, glow)
    oval(x+2, y-2, 8, 8, None, G, 2)
    line(F, 2, (x+2, y-11), (x+10, y-2), (x+2, y+8), (x-6, y-2), (x+2, y-11))
    line(W, 2, (x+2, y-6), (x+2, y+2))
    line(W, 1, (x-1, y-3), (x+5, y-3))

    # 长戟的锋刃与尾镦绕右腕同步摆动。
    def trident(cx, cy, size):
        angle = radians(-64+tilt+round(17*(1-strength)))
        def at(u, v):
            return (round(cx+size*(u*cos(angle)-v*sin(angle))),
                    round(cy+size*(u*sin(angle)+v*cos(angle))))
        line(K, 5, at(-25, 0), at(27, 0))
        line(A, 3, at(-25, 0), at(27, 0))
        line(F, 1, at(-23, -1), at(26, -1))
        for u in (-23, -15, 10, 18):
            line(V, 3, at(u, -2), at(u, 2))
            line(G, 1, at(u+1, -2), at(u+1, 2))
        for sign in (-1, 1):
            poly(V, at(14, 0), at(21, 8*sign), at(34, 10*sign), at(24, 4*sign), at(21, 0))
            line(G, 2, at(15, 0), at(22, 8*sign), at(34, 10*sign))
            line(F, 1, at(22, 7*sign), at(34, 10*sign))
            line(glow, 2, at(23, 5*sign), at(30, 8*sign))
        poly(C, at(20, 0), at(28, -4), at(41, 0), at(28, 4))
        poly(M, at(21, 0), at(28, -4), at(41, 0))
        line(W, 1, at(23, -1), at(41, 0))
        jewel(*at(21, 0), 3, glow)
        jewel(*at(-25, 0), 2, glow)

    for side in (1, -1):
        hand = "right" if side == 1 else "left"
        ink = layer(f"arm_{hand}")
        shoulder = (x+side*16, y-6)
        reach = 30 if tide else 16
        u = min(102 if tide else 110, x+side*reach+(ax if side == 1 else bx))
        v = y+(16 if tide else 9)+(ay if side == 1 else by)
        elbow = (x+side*(reach+3), y+5+(v-y)//3)
        line(K, 12, shoulder, elbow, (u, v))
        line(B, 9, shoulder, elbow, (u, v))
        line(U, 6, shoulder, elbow, (u, v))
        line(L, 2, shoulder, elbow, (u, v))
        oval(*elbow, 5, 5, D, V, 2)
        oval(*elbow, 4, 4, None, G)
        if side == 1 and (tide or strength > .1):
            ink = layer("trident")
            trident(u, v, .88 if tide else .60)
        ink = layer(f"glove_{hand}")
        oval(u, v, 7, 6, K)
        stamp(u-5, v-5, """  aagggga
 vguuuuuugv
 auuiiiddda
vsdiududubv
kbuudiudubk
kbbdbdudbsk
 ksssksksk
  kvgggak
   krrrk""")
        if side < 0 and strength > .15:
            ink = layer("pearl")
            jewel(u, v-8, 2+round(4*strength), glow)
        ink = layer(f"pauldron_{hand}")
        p, q = shoulder
        poly(K, (p-side*7, q), (p+side*13, q-14), (p+side*11, q+6), (p, q+10))
        for k in (2, 1, 0):
            level = q+k*4
            poly(D, (p-side*5, level), (p+side*(12-k), level-12),
                 (p+side*9, level), (p, level+4))
            line(G, 2, (p-side*4, level), (p, level+4), (p+side*9, level))
            line(I, 2, (p-side*2, level-2), (p+side*10, level-10))
        jewel(p+side*3, q, 3, glow)

    ink = layer("orbit_front")
    orbit(x, cy, radius+8, 9, -.34, True)
    # 右转的鳍面盔，玄蓝面甲下只有一道潮光。
    ink = layer("helmet")
    stamp(x-10, cy-11, """        g    f
   u   agv  fg    i
   iu  agv afg   iu
   liudgfgagfv uiu
   iuuugfgggaaiiuu
  iddduagfgauuiuub
 iuubbduagaduuudddu
udbgavbbvavbbbgagagu
  uavgggavvvaggvssugf
 uubrvvagggggvskkkkagf
uubbskkkkrrrrkkjmmj  f
  dbbskjmmmmmkikkks
  iubskkkjjjskggsbb
 uiudbssskksbagvbbg
iuuubbdssbsbdagvugd
  uubpgadudduavugd
 liubuvggsdbuvagd
   dubuvagvbvgas
  iuddbbvaggvass
    uubbsrvvas
     bbbssrss""")
    if strength > .5:
        line(W, 1, (x-3, cy), (x+2, cy))
        line(M, 1, (x+4, cy), (x+10, cy))
    if tide:
        # 与头盔留出负空间的浮冠。
        ink = layer("crown")
        h = cy-17+round(2*cos(phase))
        for i in (-2, -1, 0, 1, 2):
            p = x+i*6
            high = h-(10 if not i else 5+abs(i))
            poly(V, (p-4, h), (p+i*2, high), (p+4, h), (p, h+3))
            line(G, 2, (p-4, h), (p+i*2, high), (p+2, h))
            ink.point((p+i*2, high), F)
        line(A, 4, (x-15, h-1), (x, h+2), (x+15, h-1))
        line(F, 1, (x-15, h-2), (x, h+1), (x+15, h-2))
        jewel(x, h-1, 3, glow)
    return parts


if __name__ == "__main__":
    from layers import save_layers, outline

    for tide, key in [(False, "H07"), (True, "H07-tide")]:
        frames = [render(tide, i) for i in range(76)]
        save_layers(key, frames, outline_color=K)
        if not tide:
            image = outline(frames[0], K).resize((288, 280), Image.Resampling.NEAREST)
            image.crop(image.getbbox()).save(ASSETS / "characters/bosses/H07.png")
