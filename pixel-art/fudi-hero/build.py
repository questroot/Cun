"""Bake Fudi's attack poses from the eight existing walking views and drawn equipment."""
from cmath import phase, rect
from math import cos, degrees, pi, radians, sin
from pathlib import Path
import sys

from PIL import Image, ImageChops, ImageDraw, ImageOps

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
HERO = ROOT / "card-demo/assets/characters/hero"
PREVIEW = ROOT / ".local/fudi-hero"
DIRS = ("E", "SE", "S", "SW", "W", "NW", "N", "NE")
CELL = (224, 224)
FOOT = 112 + 176j
PALETTE = ["#21131d", "#471922", "#7a2430", "#b73732", "#ef6751", "#633620",
           "#9f5929", "#d88e36", "#ffbf51", "#ffe799", "#827161", "#bfa88e",
           "#eed8b6", "#fffbee", "#1d7897", "#74eeff"]
VIEWS = {d: Image.open(HERO / f"walk/walk_{d}.png").crop((0, 0, 448, 512)) for d in DIRS}


def cut(view, path):
    mask = Image.new("L", (448, 512))
    ImageDraw.Draw(mask).polygon(path, 255)
    img = VIEWS[view].copy()
    img.putalpha(ImageChops.multiply(mask, img.getchannel("A")))
    return img.crop(img.getbbox())


# Each helmet includes its own nimbus. Its polearm is separated at the shoulder.
HEAD = [
    cut("E", [135,0, 287,0, 287,166, 256,166, 233,152, 131,156]),
    cut("SE", [121,0, 296,0, 296,142, 277,146, 268,164, 235,157, 211,139, 122,140]),
    cut("S", [161,0, 328,0, 328,146, 260,145, 232,164, 193,139, 162,138]),
    cut("SW", [155,0, 334,0, 334,144, 254,144, 215,169, 171,149, 157,133]),
    cut("W", [150,0, 317,0, 317,158, 231,155, 193,148, 150,171]),
    cut("NW", [67,0, 239,0, 232,149, 180,168, 89,151]),
    cut("N", [121,0, 283,0, 283,151, 220,173, 154,151, 121,149]),
    cut("NE", [108,0, 292,0, 286,148, 239,148, 205,164, 130,147]),
]
CHEST = cut("S", [181,149, 233,164, 280,149, 266,216, 258,258, 230,284, 196,248])
SIDE = cut("SE", [217,142, 253,164, 278,148, 284,204, 278,247, 256,280, 214,250, 220,202])
SKIRT = cut("S", [173,247, 205,223, 257,223, 293,275, 269,260, 254,252, 251,300, 231,396, 216,304, 215,263, 194,249, 159,299])
CAPE = cut("E", [15,183, 209,157, 202,250, 187,311, 146,401, 111,471, 13,433])
SASH = cut("E", [247,275, 273,271, 263,341, 196,456, 168,423, 145,407, 197,369, 239,341])
BACK = cut("N", [61,310, 137,251, 168,178, 234,160, 271,187, 279,239, 298,286, 395,342, 396,429, 307,404, 284,447, 240,404, 196,390, 170,453, 39,435])
SHOULDER = cut("S", [124,147, 183,145, 206,171, 193,202, 180,226, 173,196, 136,198, 151,188, 117,183])
FOREARM = cut("E", [206,225, 239,233, 244,254, 235,274, 235,303, 208,308, 200,249])
FIST = cut("E", [306,212, 318,202, 341,205, 349,217, 336,239, 315,236])
PALM = cut("S", [302,276, 316,270, 330,279, 327,303, 305,316, 297,294])
KNEE = cut("S", [177,288, 207,278, 231,347, 201,388, 174,348])
SHIN = cut("S", [180,370, 217,355, 225,407, 224,451, 190,454, 188,409])
BOOT = cut("E", [306,448, 401,460, 400,512, 300,506])
TOE = cut("S", [192,445, 226,440, 233,502, 181,505])
AXE = cut("NE", [300,32, 424,32, 420,203, 319,201, 319,159, 300,145])


def xy(p):
    return round(p.real), round(p.imag)


def paste(img, piece, at, w, h, angle=0):
    sprite = piece.resize((round(w), round(h)), Image.Resampling.LANCZOS)
    if angle:
        sprite = sprite.rotate(-angle, Image.Resampling.BICUBIC, expand=True)
    img.alpha_composite(sprite, xy(at - complex(sprite.width // 2, sprite.height // 2)))


def segment(img, piece, a, b, width):
    paste(img, piece, (a+b)*0.5, width, abs(a-b)+5, degrees(phase(b-a))-90)


def bow(layer, grip, nock, direction, drawn):
    s = Sprite(*CELL, palette=PALETTE)
    f = direction
    for side in (-1, 1):
        path = [grip + f * complex(x, side*y) for x, y in
                [(0,0), (4,8), (4,15), (0,22), (-10,30), (-12,36), (-11,39)]]
        s.line(*xy(nock), *xy(path[-1]), 13)
        for a, b in zip(path, path[1:]):
            for w, color in [(3,0), (2,6), (1,8)]:
                for i in range(-w, w+1):
                    s.line(*xy(a+f*i), *xy(b+f*i), color)
            s.line(*xy(a+f), *xy(b+f), 9)
        gem = path[2]
        s.circle(*xy(gem), 3, 0)
        s.circle(*xy(gem), 2, 14)
        s.line(*xy(gem-1j), *xy(gem+1j), 15)
    if drawn:
        tip = nock + f*60
        s.line(*xy(nock), *xy(tip), 13)
        s.polygon([xy(tip+f*i) for i in [3, -5+3j, -3, -5-3j]], 15)
    layer.alpha_composite(s.composite())


def axe(layer, hand, delta):
    s = Sprite(*CELL, palette=PALETTE)
    unit = delta / abs(delta)
    end = hand - unit * 28
    head = hand + delta
    for offset, color in enumerate([0, 5, 8, 6, 0], -2):
        shift = unit * 1j * offset
        s.line(*xy(end+shift), *xy(head+shift), color)
    for bead in [end, hand-unit*9, hand+unit*7]:
        s.circle(*xy(bead), 3, 5)
        s.circle(*xy(bead), 2, 8)
    s.polygon([xy(end+unit*i) for i in [-9,4j,4,-4j]], 8)
    s.polygon([xy(end+unit*i) for i in [-6,2j,2,-2j]], 15)
    layer.alpha_composite(s.composite())
    paste(layer, AXE, head, 30, 38, degrees(phase(unit))+82)


# Body turn, chest pitch, knee drop, reach, hand height, axe pitch, cape lift.
POSES = {
    "slash": [(-26,15,8,44,70,-8,12), (0,25,13,49,64,0,23), (34,30,12,43,59,12,26),
              (54,22,9,30,55,28,17), (23,9,5,26,58,-34,10), (0,2,1,24,68,-74,2)],
    "rise": [(8,23,17,42,48,38,6), (2,16,9,48,65,0,16), (-12,7,1,42,81,-30,22),
             (-27,-9,-3,30,93,-56,19), (-10,-6,0,27,88,-62,12), (0,0,0,24,70,-75,3)],
    "cross": [(-20,20,6,38,85,-27,14), (20,32,14,48,51,33,26), (33,23,10,39,54,19,24),
              (-22,28,8,48,74,-22,24), (-30,12,6,28,75,-45,16), (0,0,0,23,69,-70,4)],
    "cast": [(0,23,8,43,65,0,9), (0,27,10,47,67,0,18), (-10,22,8,45,72,0,20),
             (-13,8,5,38,73,0,13), (0,1,3,27,64,0,8), (0,0,1,21,54,0,2)],
    "slam": [(4,35,23,37,36,40,25), (0,42,26,38,32,38,32), (0,38,23,38,33,40,26),
             (0,26,18,35,38,32,17), (0,11,9,31,51,-13,13), (0,1,2,24,68,-74,3)],
    "spin": [(0,22,12,43,67,-9,19), (60,15,12,45,68,0,30), (132,24,15,45,64,5,35),
             (212,21,13,45,67,3,34), (298,15,11,44,71,-10,26), (358,7,4,31,68,-55,8)],
    "bow": [(-10,2,6,27,66,0,4), (-25,-7,6,43,76,0,11), (-23,-11,9,46,76,0,16),
            (-17,-3,6,44,76,0,13), (-7,4,3,35,68,0,7), (0,0,1,22,52,0,2)],
    "thunder": [(9,16,10,19,64,0,8), (8,4,4,36,88,0,15), (-7,-9,0,29,111,0,24),
                (-12,-12,-2,24,122,0,29), (-6,-3,2,32,101,0,19), (0,0,1,22,61,0,5)],
}


# Crouch, drive, brace and recover. Kept out of the original attack sheet.
DODGE = [(3,26,14,34,48,-34,17), (2,49,19,47,38,8,63),
         (-5,42,16,43,40,-5,53), (-8,14,8,32,57,-52,26)]


def pose(kind, direction, frame, weapon=axe):
    turn, lean, drop, reach, height, pitch, lift = (DODGE if kind == "dodge" else POSES[kind])[frame]
    canvas = Image.new("RGBA", CELL)
    a = direction*pi/4
    side = 1 if cos(a) > -0.01 else -1
    yaw = a + radians(turn*side)
    front = rect(1, yaw)
    right = front*1j
    view = round(yaw*4/pi) % 8 if kind == "spin" else direction
    sx = -1 if view in (3, 4, 5) else 1
    back = view in (5, 6, 7)

    def project(p):
        return complex(p.real, p.imag*0.61)

    hip = FOOT + project(front)*lean*0.19 - 1j*(59-drop)
    neck = hip + project(front)*lean*0.52 - 1j*(29-abs(lean)*0.12)
    shoulder = neck + 7j
    tilt = lean*front.real
    if view not in (2, 6):
        cape = CAPE if sx == 1 else ImageOps.mirror(CAPE)
        angle = sx*(lift*0.87-7)
        mount = shoulder - rect(1, radians(angle)) * complex(23*sx, -31)
        paste(canvas, cape, mount, 54, 78, angle)
    elif not back:
        tuck = lift*0.24 if kind == "dodge" else 0
        paste(canvas, BACK, shoulder+(32-tuck)*1j, 86+lift*0.9, 65)

    for sign in sorted((-1,1), key=lambda s: s*right.imag):
        ankle = FOOT + (sign*(21 if kind == "slam" else 17)) - 10j
        if view in (2, 6):
            ankle -= 5j if sign < 0 else 0j
        if kind == "dodge":
            stride = [16, 32, 29, 19][frame]
            step = right.real*14 if view in (2,6) else front.real*stride
            ankle = FOOT + step*sign - 1j*(10 if sign > 0 else [11, 24, 16, 11][frame])
        start = hip + project(right)*sign*7
        knee = (start+ankle)*0.5 + project(front)*(5+max(0,drop)*0.62)
        segment(canvas, CHEST, start, knee, 14)
        segment(canvas, SHIN, knee, ankle, 12)
        paste(canvas, KNEE, knee, 15, 21)
        if view not in (2, 6):
            paste(canvas, BOOT if sx == 1 else ImageOps.mirror(BOOT), ankle+sx*5+3j, 21, 14)
        else:
            paste(canvas, TOE, ankle+3j, 13, 14)
    paste(canvas, SKIRT, hip+12j, 31, 39, tilt*0.5)
    if view not in (2, 6):
        sash = SASH if sx == 1 else ImageOps.mirror(SASH)
        angle = sx*(lift*0.95-3)
        mount = hip - rect(1, radians(angle)) * complex(12*sx, -18)
        paste(canvas, sash, mount, 32, 43, angle)

    main = 1 if kind != "bow" else -1
    grip = FOOT + project(front if kind not in ("bow","thunder","cast") else rect(1,a))*reach - 1j*height
    if view in (2, 6) and kind != "bow":
        grip += project(right)*main*(22 if kind == "thunder" else 12)
    support = hip - project(front)*(12+lean*0.4) - project(right)*22 - 1j*(2+lift*0.35)
    if kind == "dodge":
        support = shoulder - project(front)*(22+lean*0.28) - project(right)*19 + 19j
        if view in (2, 6):
            grip = FOOT + project(right)*26 - 1j*(height - 8 * front.imag)
        elif view in (1,3):
            grip -= 10j
    if kind == "slam":
        support = grip - project(front)*12 - 9j
    if kind == "thunder":
        support = shoulder - project(front)*28 - project(right)*19 + 8j
    if kind == "bow":
        arrow = rect(1, a)
        support = grip - arrow * [13,39,53,44,29,13][frame]

    def arm(sign):
        first = sign == main
        hand = grip if first else support
        joint = shoulder + project(right)*sign*12
        elbow = (joint+hand)/2 + 1j*(3+max(0, 41-abs(joint-hand))*0.39)
        elbow += project(right)*sign*6
        segment(canvas, SHIN, joint, elbow, 11)
        segment(canvas, FOREARM, elbow, hand, 11)
        plate = SHOULDER if sign*right.real < 0 else ImageOps.mirror(SHOULDER)
        paste(canvas, plate, joint, 25, 20, tilt*0.5)
        if first and kind == "bow":
            bow(canvas, grip, support if frame <= 1 else grip - arrow*12, arrow, frame <= 1)
        if first and kind not in ("cast","bow","thunder"):
            q = radians(pitch)
            blade = project(front)*cos(q)*34 + 1j*sin(q)*34
            if abs(front.real) < 0.25:
                blade += project(right)*15
            if kind == "dodge" and view in (2, 6):
                blade = project(right)*25 + 1j*(16*front.imag+sin(q)*18)
            weapon(canvas, hand, blade)
        magic = first and kind in ("cast","thunder")
        paste(canvas, PALM if magic else FIST, hand, 10, 11, degrees(phase(hand-elbow))-90)
        if magic:
            spark = Sprite(*CELL, palette=PALETTE)
            spark.circle(*xy(hand), 4, 14)
            spark.circle(*xy(hand), 3, 15)
            spark.circle(*xy(hand), 2, 13)
            canvas.alpha_composite(spark.composite())

    near = 1 if right.imag >= 0 else -1
    if view in (2, 6):
        near = main
    arm(-near)
    piece = CHEST if abs(front.real) < 0.25 else SIDE if sx > 0 else ImageOps.mirror(SIDE)
    paste(canvas, piece, (neck+hip)*0.5+3j, 28, 36, tilt)
    if back:
        paste(canvas, BACK, shoulder + 29j - sx*lift*0.2, 72+lift*0.65, 71, tilt*0.35)
    paste(canvas, HEAD[view], neck - 14j + project(front)*3, 42, 39, tilt*0.45)
    arm(near)
    return canvas


def bake():
    PREVIEW.mkdir(parents=True, exist_ok=True)
    colors = Image.new("P", (1,1))
    colors.putpalette(bytes.fromhex("".join(c[1:] for c in PALETTE)))
    atlas = Image.new("RGBA", (CELL[0]*16, CELL[1]*24))
    review = Image.new("RGBA", (CELL[0]*6, CELL[1]*8), "#334253")
    silhouettes = Image.new("RGBA", review.size, "#e8e4da")
    frames = []
    for row, kind in enumerate(POSES):
        for direction in range(8):
            for frame in range(6):
                img = pose(kind, direction, frame)
                alpha = img.getchannel("A").point(lambda a: 255 if a >= 115 else 0)
                img = img.convert("RGB").quantize(palette=colors, dither=Image.Dither.NONE).convert("RGBA")
                img.putalpha(alpha)
                x0, y0, x1, y1 = img.getbbox()
                assert min(x0, y0, CELL[0]-x1, CELL[1]-y1) >= 2, (kind, DIRS[direction], frame, img.getbbox())
                index = (row*8+direction)*6+frame
                atlas.paste(img, (index%16*CELL[0], index//16*CELL[1]), alpha)
                if direction == 0:
                    at = (frame*CELL[0],row*CELL[1])
                    review.alpha_composite(img, at)
                    silhouettes.paste("#232430", at+tuple(a+b for a,b in zip(at,CELL)), alpha)
                    fr = Image.new("RGBA", CELL, "#334253")
                    fr.alpha_composite(img)
                    frames.append(fr.resize((CELL[0]*4, CELL[1]*4), Image.Resampling.NEAREST))
    review.save(PREVIEW / "poses.png")
    silhouettes.save(PREVIEW / "silhouettes.png")
    frames[0].save(PREVIEW / "attacks.gif", save_all=True, append_images=frames[1:], duration=90, loop=0)
    atlas.save(HERO / "fudi-attacks.png")


if __name__ == "__main__":
    bake()
