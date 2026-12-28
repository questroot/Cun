"""福地素体。原生 112 × 112，脚点 (56, 88)，衣装像素保存明度和部位编号。"""
from cmath import phase, rect
from math import cos, pi, radians, sin

from PIL import Image, ImageDraw, ImageFilter

from build import CELL, DODGE, POSES, Sprite, xy
from weapons import held
from sequence import parts, sequence


# 常服直接使用原色。无损 PNG 的低位记录换装信息，脸、发、手和武器不占用衣料色。
def cloth(slot, colors, trim=False):
    result = []
    for shade, color in enumerate(colors.split()):
        r, g, b = bytes.fromhex(color)
        result.append(((r & 248) + slot, (g & 240) + 3 + 8*trim, (b & 248) + shade, 255))
    return result


SHIRT = cloth(0, "483946 71605a a08a75 c2ae96 e2d0ad f1e6cb fff7de")
PANTS = cloth(1, "201d30 292539 303049 384056 485163 586477 758699")
BOOTS = cloth(2, "25182a 392235 532f2a 704331 8a5236 a36541 c68b54")
COLLAR = cloth(3, "423036 624137 8c563a af7851 c79560 e7c574 fce199")
CUFF = cloth(4, "271a28 492b2a 633328 824734 9b5335 b16e3c d99256")
TRIM = cloth(0, "463241 684833 785536 956738 a67c46 cfad7a eedcb1", True)
KNEE = cloth(1, "191727 242637 343649 38475a 49556c 546578 6b7584", True)
TOE = cloth(2, "291725 44272a 58352b 6f382c 885333 a36a44 c8894e", True)
CHAIN = cloth(3, "392031 512836 703f32 764b36 a36a47 b18d5b cdac69", True)
CLASP = cloth(4, "2d1c29 4e2b32 62392b 804834 9d5f32 b58349 d39757", True)
SILVER = ("#272539", "#46495e", "#697187", "#969fb3", "#c1ccdc", "#e3eaf2", "#fffefa")
INK = SILVER[0]
FOOT = 56+88j

HAND = ("#804037", "#df9264", "#f7b979", "#ffda9e")


def sword():
    # 与五把装备共用 (32, 64) 握点。
    s = Sprite(64, 116, palette=SILVER)
    s.rect(29, 47, 35, 82, 0)
    s.rect(31, 49, 33, 80, 3)
    s.rect(28, 78, 36, 83, 0)
    s.rect(30, 79, 34, 81, 5)
    s.polygon([(32, 10), (38, 21), (38, 51), (26, 51), (26, 21)], 0)
    s.polygon([(32, 14), (36, 22), (36, 50), (28, 50), (28, 22)], 3)
    s.polygon([(32, 14), (32, 50), (28, 49), (28, 22)], 6)
    s.rect(20, 49, 44, 56, 0)
    s.rect(22, 51, 42, 53, 5)
    return s.composite()


SWORD = sword()

# 万影化龙：收掌、开臂、引气、托举、出指、收势。双手相对肩线的前伸、侧展和高度。
DRAGON = [
    (12, 14,   9,  3,   4,   9,  3,   4),
    ( 7, 21, -12, 17,   4,  16, 17,   9),
    (-6,  4,   0, 21,  -7,   0, 21,  -9),
    (-4, -5,   0, 12, -19,   0, 12, -20),
    (26, 12,  23,  5,  -5, -14, 13,   5),
    ( 4,  3,  13,  9,   6,  -3, 11,  12),
]


def pose(kind, direction, frame, weapon=None):
    if kind in ("idle", "walk", "run") or kind == "motion" and frame == 0:
        return sequence("idle" if kind == "motion" else kind, direction, frame, weapon)
    travel = kind == "motion"
    stop = kind == "motion" and 1 <= frame <= 4
    pivot = kind == "motion" and frame >= 5
    # Frames 1/2 brake on the right foot, 3/4 on the left. Turn the head
    # towards the new heading one view before the shoulders and hips.
    if stop:
        brace = 1 if frame <= 2 else -1
        plant = frame in (1, 3)
    dodge = kind == "dodge"
    if travel:
        turn, lean, drop, reach, height, pitch, lift = 0, 0, 0, 0, 0, 0, 0
        if stop:
            lean, drop = (10, 5) if plant else (3, 2)
        if pivot:
            lean, drop = 7, 4
    elif kind == "dragon":
        lean, drop, reach, spread, height, off_reach, off_spread, off_height = DRAGON[frame]
        turn = 0
    else:
        turn, lean, drop, reach, height, pitch, lift = (DODGE if dodge else POSES[kind])[frame]
    angle = direction*pi/4
    aim = rect(1, angle)
    yaw = angle+radians(turn*(1 if cos(angle) >= -.01 else -1))
    if pivot:
        yaw += (1 if frame == 5 else -1)*pi/4
    facing = rect(1, yaw)
    view = round(yaw*4/pi) % 8 if kind == "spin" or pivot else direction
    sx = -1 if view in (3, 4, 5) else 1
    back = view in (5, 6, 7)
    profile = view in (0, 4)
    straight = view in (2, 6)
    near = 1 if facing.real >= -.01 else -1
    canvas = Image.new("RGBA", (112, 112))
    ink = ImageDraw.Draw(canvas)

    def line(c, width, *points):
        ink.line([xy(p) for p in points], c, width, joint="curve")

    def poly(c, *points):
        ink.polygon([xy(p) for p in points], c)

    def disk(center, radius, c):
        x, y = xy(center)
        ink.ellipse((x-radius, y-radius, x+radius, y+radius), c)

    def stamp(p, pixels, palette, sign=1):
        x, y = xy(p)
        for j, row in enumerate(pixels.splitlines()):
            for i, shade in enumerate(row):
                if shade != " ":
                    ink.point((x+i*sign, y+j), palette[int(shade, 16)])

    def segment(start, end, width, palette, far):
        light = 4 if far else 5
        line(palette[0], width+2, start, end)
        line(palette[light-2], width, start, end)
        line(palette[light], width-2, start-1, end-1)
        line(palette[light+1], 1, start-1-1j, (start+end)*.5-1)

    def project(p):
        return complex(p.real, .48*p.imag)

    forward = project(facing)
    side = project(facing*1j)
    if profile:
        side -= .33
    hip = FOOT + forward*lean*.10 + (drop*.43-29)*1j
    neck = hip + forward*lean*.265 - (16-abs(lean)*.13)*1j
    shoulder = neck+3j

    def leg(sign):
        far = sign != near
        if stop:
            stride = sign*5 if profile else 0
            raised = 0
            if sign != brace:
                stride += (4 if plant else 2)*(1 if stride > 0 else -1)
                raised = 3 if plant else 1
        elif pivot:
            stride = sign*6
            raised = 2 if sign == (1 if frame == 5 else -1) else 0
        elif dodge:
            stride = sign*[8, 15, 14, 8][frame]
            raised = [1, 7, 4, 1][frame] if far else 0
        else:
            stride = sign*(11 if kind in ("slam", "dragon") else 8)
            raised = 0
        if travel:
            offset = facing.real*stride + (0 if profile else side.real*sign*5)
        else:
            offset = side.real*sign*8 if straight else sx*near*stride
        depth = (2 if far and not straight else 0) + max(0, round(-stride*facing.imag*.35))
        if kind == "dragon":
            depth = 0
        ankle = FOOT + offset - (5+depth+raised)*1j
        start = hip+side*sign*3
        knee = (start+ankle)*.5 + forward*(1.5+max(0, drop)*.27+raised*.55)
        segment(start, knee, 6, PANTS, far)
        disk(knee, 3, PANTS[1])
        disk(knee-1j, 2, PANTS[3 if far else 5])
        segment(knee+1j, ankle, 4, PANTS, far)
        if not back:
            cap = knee + (0 if straight else sx)
            stamp(cap-2-2j, " 454 \n53 32\n3   2\n 323 " if far else
                  " 565 \n64 32\n4   2\n 432 ", KNEE)
            line(PANTS[5], 1, cap, cap+1j)
        else:
            line(KNEE[3], 1, knee-2-1j, knee+2)
        line(BOOTS[1], 6, ankle-5j, ankle+2j)
        line(BOOTS[3 if far else 4], 4, ankle-5j, ankle+2j)
        line(BOOTS[4 if far else 6], 1, ankle-1-4j, ankle-1)
        line(TOE[3], 1, ankle-2-4j, ankle-3j, ankle+2-4j)
        line(TOE[5], 1, ankle-2-5j, ankle-4j)
        if straight:
            stamp(ankle-3, " 34441\n 45552\n3555541\n1222220" if not back else
                  " 23331\n 34441\n 23331\n 11110", BOOTS)
            stamp(ankle-3+1j, "  565\n 54432" if not back else "  232\n 34432", TOE)
        else:
            stamp(ankle-2*sx, " 3444\n 4565541\n244555543\n011111110", BOOTS, sx)
            stamp(ankle+2*sx+1j, " 563\n54432", TOE, sx)

    # Re-articulate the new turnaround on the existing directional skill skeleton.
    face, coat = parts(view)

    def torso():
        disk(hip, 5, PANTS[1])
        width = 11 if profile else 15
        height = round(hip.imag-neck.imag) + 5
        tunic = coat.resize((width, height), Image.Resampling.NEAREST)
        for y in range(height):
            x = neck.real + (hip.real - neck.real) * min(1, y/(height-5))
            canvas.alpha_composite(tunic.crop((0, y, width, y+1)), (round(x)-width//2, round(neck.imag)+y-1))

    def head():
        p = neck + project(aim if kind != "spin" else facing)*(1+lean*.065)
        art = parts(direction)[0] if pivot else face
        canvas.alpha_composite(art, (round(p.real)-art.width//2, round(p.imag)-16))
        # 颈圈与吊坠共用项链槽。
        line(CHAIN[3], 2, neck-3, neck+1j, neck+3)
        line(COLLAR[5], 1, neck-3, neck, neck+3)
        if not back:
            center = neck+sx*(3 if profile else 0 if straight else 1)+2j
            disk(center, 2, CHAIN[3])
            disk(center, 1, COLLAR[5])
            ink.point(xy(center-1j), COLLAR[6])

    def blade(hand, delta):
        art = SWORD if weapon is None else weapon
        # 原兵器每像素为角色像素的一半，旋转前直接缩到目标采样格。
        length = min(1, abs(delta)/17)
        x, y = xy(hand)
        room = min(x, 112-x, y-20 if dodge else y, 100-y if dodge else 112-y)-2
        scale = min(.245+.205*length, room/64)
        item = held(art, delta, scale)
        canvas.alpha_composite(item, (x-item.width//2, y-item.height//2))

    main = -near if kind == "bow" else near
    if travel:
        grip = hip + side*main*11 + forward*2 + 2j
        support = hip - side*main*11 + forward*2 + 2j
        if weapon is not None:
            grip = shoulder+side*main*10+forward*11+8j
            if kind == "motion" and direction in (1, 3) and not pivot:
                grip += 3*sx + 2j  # Keep the heavy head outside the cheek in three-quarter views.
        if stop:
            grip += forward*(3 if plant else 1) - 2j
            support -= forward*(6 if plant else 2)
            if straight and weapon is not None:
                grip += side*main*3
        if pivot:
            grip += project(aim)*4-2j
            support -= forward*6
    elif kind == "dragon":
        # 收拢双掌时从头部两侧向上托起，前后视图也保留清楚的手势。
        across = side*main
        if frame in (2, 3):
            across = -1 if across.real < 0 else 1
        elif frame == 4 and straight:
            spread = 11
        grip = shoulder + forward*reach + across*spread + height*1j
        support = shoulder + forward*off_reach - across*off_spread + off_height*1j
    else:
        focus = project(aim) if kind in ("bow", "thunder", "cast") else forward
        grip = FOOT + focus*reach*.5 - height*.5j
        if straight and kind != "bow":
            grip += side*main*(11 if kind == "thunder" else 6)
        support = hip-forward*(6+lean*.2)-side*main*11-(1+lift*.18)*1j
        if dodge:
            support = shoulder-forward*(11+lean*.14)-side*main*9+9j
            if straight:
                grip = FOOT+side*main*13-(height*.5-4*facing.imag)*1j
            elif view in (1, 3):
                grip -= 5j
        if kind == "slam":
            support = grip-forward*6-5j
        if kind == "thunder":
            support = shoulder-forward*14-side*main*10+4j
        if kind == "bow":
            support = grip-aim*[7, 19, 26, 22, 14, 7][frame]

    def arm(sign):
        first = sign == main
        far = sign != near
        hand = grip if first else support
        joint = shoulder+side*sign*7
        elbow = (joint+hand)*.5 + (1+max(0, 18-abs(joint-hand))*.36)*1j
        elbow += side*sign*(1 if travel else 3)
        if travel:
            elbow -= forward*2
        disk(joint, 3, SHIRT[1])
        disk(joint-1j, 3, SHIRT[3 if far else 5])
        segment(joint, elbow, 5, SHIRT, far)
        segment(elbow, hand, 4, ("#3b232a","#834439","#ab583d","#c6784c","#e29465","#f7b979","#ffdb9e"), far)
        # 肩布与领口同色，铜扣固定在肩峰，随手臂转动。
        sign_x = -1 if joint.real < shoulder.real else 1
        stamp(joint-3*sign_x-3j,
              "  3443\n 4   33\n 3 53 2\n  32 32\n   22" if far else
              "  4553\n 5   43\n 4 64 2\n  43 32\n   33", TRIM, sign_x)
        if first and kind == "bow":
            nock = support if frame < 2 else hand-aim*6
            for d in (-1,1):
                edge = [hand+aim*complex(u, d*v) for u,v in
                        [(0,0),(2,5),(2,9),(-1,13),(-6,18),(-6,20)]]
                line(SILVER[4], 1, nock, edge[-1])
                line(INK, 4, *edge)
                line(SILVER[3], 2, *edge)
                line(SILVER[6], 1, *((q+aim) for q in edge))
            if frame < 2:
                tip = nock + aim*29
                line(SILVER[5], 1, nock, tip)
                poly(SILVER[6], tip+aim*3, tip+aim*(-2+2j), tip+aim*(-2-2j))
        elif first and kind not in ("cast", "thunder", "dragon") and (not travel or weapon is not None):
            q = radians(pitch)
            delta = forward*cos(q)*17 + 17j*sin(q)
            if abs(facing.real) < .25:
                delta += side*main*8
            if dodge and straight:
                delta = side*main*13 + (8*facing.imag+sin(q)*9)*1j
            if travel:
                delta = (sx if not straight else side.real*main)*10-15j
                if stop:
                    delta += (4 if plant else 1)*sx + (3j if plant else 1j)
                if pivot:
                    delta += project(aim)*5
            blade(hand, delta)
        wrist = hand+rect(3.5, phase(elbow-hand))
        disk(wrist, 2, CLASP[2])
        disk(wrist-1j, 2, CUFF[4])
        line(CUFF[6], 1, wrist-1-2j, wrist-1j)
        disk(hand, 2, HAND[0])
        disk(hand-1j, 2, HAND[1 if far else 2])
        line(HAND[3], 1, hand-1-2j, hand+1-2j)
        if kind == "dragon" and frame in (2, 3, 4) and (first or frame < 4):
            tip = hand + (aim*5 if frame == 4 else -4j)
            line(HAND[0], 3, hand, tip)
            line(HAND[3], 1, hand-1j, tip-1j)
            disk(tip, 2, "#862431")
            disk(tip, 1, "#ff7137")
            ink.point(xy(tip), SILVER[6])
        if first and kind in ("cast", "thunder"):
            disk(hand, 3, "#397f97")
            disk(hand, 2, "#68e7eb")
            disk(hand-1j, 1, SILVER[6])

    leg(-near)
    leg(near)
    arm(-near)
    torso()
    head()
    arm(near)
    alpha = canvas.getchannel("A").filter(ImageFilter.MaxFilter(3))
    silhouette = Image.new("RGBA", canvas.size, INK)
    silhouette.putalpha(alpha)
    silhouette.alpha_composite(canvas)
    return silhouette.resize(CELL, Image.Resampling.NEAREST)
