"""福地素体。原生 112 × 112，脚点 (56, 88)，衣装像素保存明度和部位编号。"""
from cmath import phase, rect
from math import cos, pi, radians, sin

from PIL import Image, ImageDraw, ImageFilter

from build import CELL, DODGE, POSES, Sprite, xy
from weapons import held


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

# 0–6 深栗短发，7–B 肤色，C–F 唇、眼和颊色。西侧三个朝向镜像复用。
PORTRAIT = ("#241d29", "#38242a", "#4a2e2c", "#603a31", "#784937", "#995f41", "#b97c50",
            "#804037", "#b96445", "#df9264", "#f7b979", "#ffda9e",
            "#a94d39", "#2b1d25", "#975139", "#ee9466")
HAIR = {
    0: """     43   3
   443343332
  45434554332
 4524554343332
344434323232211
 3332323219212
2322232129aa91
 22212129abbba
 1219829aaddda
  229a8abbedaa
  11989abbdbaa9
   1179aaffaaa
    0179aaacca
      789aaaa
       78889""",
    1: """     43   3
   344343332
  45434554333
 4524554343432
344434333223211
 3332323221212
232223219129219
 2221219a9aa9a
 12192933ab339
  29a89edabed9
  19899ddabdd9
   179affaaff9
    789aaccaa9
      89aaaa9
       78889""",
    2: """    43   43
  34334334332
  454345543332
 45245543434332
344434333223221
 3332323221212
232223219129212
 2121299a9a912
 129933aba33921
  98aedabbeda9
  89addab9dda9
   9affaaaffa
    9aaccaa9
     9aaaa9
      8888""",
    7: """     43   3
   343343332
  45434554333
 4524554343432
344434333223211
 3332323232122
232223212232212
 2221212322212
 122321212219a
  2122122118a9
  112122119899
   1121111789
    01212178
      10178
       177""",
    6: """    43   43
  34334334332
  454345543332
 45245543434332
344434333223221
 3332323232122
232223212232212
 2221212322212
 1223212122321
  98221221289
  89122121198
   112111121
    0121210
     10101
      777""",
}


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
    travel = kind in ("idle", "walk")
    walking = kind == "walk"
    dodge = kind == "dodge"
    if travel:
        turn, lean, drop, reach, height, pitch, lift = 0, 5 if walking else 0, 0, 0, 0, 0, 0
    elif kind == "dragon":
        lean, drop, reach, spread, height, off_reach, off_spread, off_height = DRAGON[frame]
        turn = 0
    else:
        turn, lean, drop, reach, height, pitch, lift = (DODGE if dodge else POSES[kind])[frame]
    angle = direction*pi/4
    aim = rect(1, angle)
    yaw = angle+radians(turn*(1 if cos(angle) >= -.01 else -1))
    facing = rect(1, yaw)
    view = round(yaw*4/pi) % 8 if kind == "spin" else direction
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
    step = [8, 5, 0, -5, -8, -5, 0, 5][frame] if walking else 0
    bounce = [0, -1, -2, -1, 0, -1, -2, -1][frame] if walking else 0
    hip = FOOT + forward*lean*.10 + (bounce+drop*.43-29)*1j
    neck = hip + forward*lean*.265 - (16-abs(lean)*.13)*1j
    shoulder = neck+3j

    def leg(sign):
        far = sign != near
        if walking:
            stride = step*sign
            raised = [0, 0, 0, 0, 0, 3, 5, 3][(frame+(4 if far else 0))%8]
        elif dodge:
            stride = sign*[8, 15, 14, 8][frame]
            raised = [1, 7, 4, 1][frame] if far else 0
        elif travel:
            stride = sign*5 if profile else 0
            raised = 0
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

    def torso():
        widen = 5 if profile else 7
        h = 4 if profile else 5
        disk(hip, h, PANTS[1])
        line(PANTS[3], 6, hip-h+1, hip+h-1)
        poly(SHIRT[1], neck-3-2j, shoulder-widen-1, hip-h-1+1j, hip+h+1+1j,
             shoulder+widen+1, neck+3-2j)
        poly(SHIRT[4], neck-3-2j, shoulder-widen, hip-h, hip+h-1,
             shoulder+widen-1, neck+2-2j)
        line(SHIRT[5], 3, shoulder-widen+3, hip-h+2-3j)
        line(SHIRT[2], 1, shoulder+widen-1+3j, hip+h-1-2j)
        # 领襟贴住锁骨，腰扣独立于躯干倾斜，下摆始终跟着骨盆。
        left = neck-widen+2+1j
        right = neck+widen-2+1j
        buckle = hip + (0 if straight else sx*(4 if profile else 2))
        sternum = (neck+hip)*.5 + (0 if straight else sx*(3 if profile else 1))
        if back:
            line(SHIRT[3], 1, shoulder, hip-3j)
            line(TRIM[3], 1, left+2j, shoulder+3j, right+2j)
            line(TRIM[5], 1, left+1j, shoulder+2j)
        else:
            # 双片胸甲的折面与交领，给素体保留大块浅色。
            line(SHIRT[3], 1, shoulder-widen+2+3j, sternum+2j, shoulder+widen-2+3j)
            line(SHIRT[5], 1, shoulder-widen+2+2j, sternum+1j)
            line(TRIM[3], 1, left, sternum-1j, buckle+2-3j)
            line(TRIM[5], 1, left-1j, sternum-2j)
            line(TRIM[2], 1, right+1j, sternum, buckle-3-3j)
            line(TRIM[5], 1, right, sternum-1j, buckle-3-4j)
            line(TRIM[6], 1, right-1, right-2+1j)
        line(SHIRT[2], 3, hip-h-1j, hip+h-1j)
        line(TRIM[4], 1, hip-h-2j, hip+h-2j)
        stamp(buckle-2-3j, " 454\n53 32\n 343", TRIM)
        ink.point(xy(buckle-2j), SHIRT[2])

    def head():
        p = neck-15j + project(aim if kind != "spin" else facing)*(1+lean*.065)
        stamp(p-7*sx, HAIR[(4-view)%8 if sx < 0 else view], PORTRAIT, sx)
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
        grip = hip + side*main*11 + forward*(2-step*.65) + (2-abs(step)*.3)*1j
        support = hip - side*main*11 + forward*(2+step*.65) + (2-abs(step)*.3)*1j
        if weapon is not None:
            grip = shoulder+side*main*10+forward*(11-step*.24)+8j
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
        segment(elbow, hand, 4, SHIRT, far)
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
            blade(hand, delta)
        wrist = hand+rect(3.5, phase(elbow-hand))
        disk(wrist, 2, CLASP[2])
        disk(wrist-1j, 2, CUFF[4])
        line(CUFF[6], 1, wrist-1-2j, wrist-1j)
        disk(hand, 2, PORTRAIT[7])
        disk(hand-1j, 2, PORTRAIT[9 if far else 10])
        line(PORTRAIT[11], 1, hand-1-2j, hand+1-2j)
        if kind == "dragon" and frame in (2, 3, 4) and (first or frame < 4):
            tip = hand + (aim*5 if frame == 4 else -4j)
            line(PORTRAIT[7], 3, hand, tip)
            line(PORTRAIT[11], 1, hand-1j, tip-1j)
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
    image = silhouette.resize(CELL, Image.Resampling.NEAREST)
    image.info["neck"] = (*[2*v for v in xy(neck)], view)
    return image
