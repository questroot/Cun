"""Articulated brass diver and bell keeper. All joints are in portrait pixels."""
from math import cos, sin, radians, tau
from PIL import Image, ImageDraw, ImageOps
from rig import Rig

# Each seam follows the original bronze plates. The clapper is in front of the cavity.
DIVER = {
    "head": [(24,0),(90,0),(90,38),(85,38),(81,49),(48,49),(38,40),(23,39)],
    "near": [(0,24),(23,26),(25,39),(39,42),(46,52),(46,71),(39,81),(29,78),(27,85),(12,90),(0,87)],
    "cuff": [(0,76),(11,76),(22,80),(29,87),(30,104),(39,108),(40,123),(27,134),(0,131)],
    "far": [(90,38),(110,38),(110,79),(100,87),(91,85),(90,68)],
    "claw": [(90,80),(105,80),(121,97),(121,133),(96,133),(95,116),(90,108)],
    "leg": [(29,105),(48,115),(53,126),(53,142),(57,168),(12,168),(12,137),(28,131)],
    "boot": [(70,110),(86,110),(95,124),(96,141),(109,150),(109,168),(58,168),(58,133),(70,131)],
}

BELL = {
    "pendulum": [(64,79),(69,78),(73,93),(78,96),(82,104),(90,114),(88,119),(79,123),(69,122),(67,116),(70,103),(69,94)],
    "near": [(14,46),(41,52),(43,65),(39,78),(30,82),(23,92),(8,91),(9,64)],
    "cuff": [(0,80),(24,89),(32,107),(39,109),(41,120),(29,129),(14,121),(0,108)],
    "hammer": [(1,132),(19,117),(28,111),(42,118),(46,123),(54,127),(59,124),(72,132),(75,145),(68,156),(55,167),(48,164),(39,156),(37,136),(31,130),(20,131),(11,141),(1,137)],
    "claw": [(99,110),(113,100),(136,113),(136,146),(110,146)],
    "leg": [(31,129),(40,130),(51,156),(40,169),(44,190),(9,190),(10,165)],
    "boot": [(53,122),(74,119),(88,123),(103,132),(112,139),(120,185),(72,185),(72,156),(78,143),(62,137)],
}

def rotate(point, pivot, a, delta=(0, 0)):
    x, y = point[0] - pivot[0], point[1] - pivot[1]
    c, s = cos(radians(a)), sin(radians(a))
    return pivot[0] + delta[0] + x*c + y*s, pivot[1] + delta[1] - x*s + y*c


def restore(r, name, box, color):
    # Recessed sockets behind rotating plates.
    piece = r.parts[name]
    patch = Image.new("RGBA", piece.size)
    d = ImageDraw.Draw(patch)
    d.ellipse(box, color, "#15180d", width=2)
    d.arc(box, 190, 315, "#78572b", width=2)
    patch.alpha_composite(piece)
    r.parts[name] = patch


def diver():
    r = Rig("H03")
    r.pivots["body"] = (61, 108)
    for name, pivot in [
        ("near", (30, 58)), ("head", (63, 45)), ("cuff", (17, 85)),
        ("far", (96, 60)), ("claw", (96, 84)),
        ("boot", (78, 114)), ("leg", (40, 113)),
    ]:
        r.cut(name, DIVER[name], pivot)
    restore(r, "body", (24, 43, 91, 116), "#303521")
    restore(r, "body", (36, 39, 84, 61), "#393b22")
    restore(r, "leg", (30, 106, 47, 133), "#282d18")
    restore(r, "boot", (69, 106, 87, 133), "#282d18")
    restore(r, "cuff", (10, 78, 25, 94), "#34341a")
    ImageDraw.Draw(r.parts["body"]).rectangle((0,132,120,167), fill=0)
    r.build(animate)


def bell():
    r = Rig("H06")
    r.pivots["body"] = (68, 115)
    for name, pivot in [
        ("near", (32, 64)), ("cuff", (17, 88)), ("hammer", (27, 117)),
        ("claw", (106, 108)), ("pendulum", (67, 80)),
        ("leg", (45, 129)), ("boot", (84, 129)),
    ]:
        r.cut(name, BELL[name], pivot)
    ImageDraw.Draw(r.parts["body"]).rectangle((0,123,135,189), fill=0)
    ImageDraw.Draw(r.parts["body"]).rectangle((114,106,135,123), fill=0)
    # Copy the inside patina across the gap left by the suspended clapper.
    cavity = r.parts["body"].crop((40,78,65,119))
    patch = Image.new("RGBA", r.parts["body"].size)
    patch.paste(ImageOps.mirror(cavity), (65,78))
    patch.alpha_composite(r.parts["body"])
    r.parts["body"] = patch
    restore(r, "body", (34, 54, 102, 119), "#0d261b")
    restore(r, "body", (37, 103, 94, 133), "#102519")
    restore(r, "leg", (33, 121, 55, 151), "#354221")
    restore(r, "leg", (25, 133, 48, 159), "#384625")
    knee = r.parts["boot"].crop((84,132,109,157))
    r.parts["leg"].alpha_composite(ImageOps.mirror(knee), (29,126))
    restore(r, "cuff", (11, 82, 23, 95), "#414d2a")
    restore(r, "hammer", (19, 111, 35, 125), "#453616")
    r.build(animate)


# Torso lean, horizontal advance, hip height, shoulder, elbow, far hand,
# helmet/clapper, hammer. Key poses are separate for anticipation and contact.
DIVE = [
    ((-7, -5, 7, 22, 61, 35, -10, 0), (9, 9, -8, 79, 146, 112, 17, 0)),  # loft a pressure charge
    ((-2, 4, 4, 75, 81, 79, -7, 0), (9, -11, 8, 104, 76, 90, 6, 0)),  # lock both gauntlets
    ((7, -5, 4, -48, -42, 19, -16, 0), (-7, 6, -9, -78, -127, 161, 19, 0)),  # scatter mines
    ((-3, 0, -11, -67, -112, 127, 15, 0), (-3, 0, 14, -25, 8, 0, -20, 0)),  # piston slam
    ((10, -9, 5, -38, -60, 28, 12, 0), (-17, 17, 7, 81, 64, 49, -16, 0)),  # shield rush
]
RING = [
    ((13, -4, 0, -30, -35, 34, -39, 22), (-11, 6, 5, 29, 76, -35, 48, 89)),  # strike the bell
    ((-5, -6, -7, 144, 143, 49, -24, 138), (-20, 16, 22, 60, 25, -36, 33, -24)),  # overhead smash
    ((-6, -5, 4, 9, -19, -42, -20, 37), (-6, 9, 6, -25, -17, 41, 32, 65)),  # far-arm chain
    ((-2, 0, 10, 49, 53, -16, 12, 54), (3, 0, -19, -47, -118, 90, 51, 158)),  # hanging resonance
    ((16, -6, 1, -18, -69, -36, -47, 147), (-15, 7, 6, 94, 71, 40, 52, 22)),  # pendulum sweep
]


def animate(r, skill, i):
    diver = "head" in r.parts
    stride = lift = step = 0
    if skill == "walk":
        t = i * tau / 8
        stride, lift = 10*cos(t), 12*sin(t)
        pose = (-4+2*sin(2*t), 2*cos(t), -5*abs(sin(t)), -18*cos(t), -17*cos(t), 21*cos(t), 11*sin(t), 14*sin(t))
    elif skill == "idle":
        t = i * tau / 6
        pose = (1.8*sin(t), 0, -3*sin(t), 4*sin(t), -6*sin(t), 5*sin(t), 7*sin(t), 6*sin(t))
    elif skill == "hit":
        pose = [(14, -8, 2, 33, 36, 25, -24, -17), (5, -3, 4, 17, 9, 13, 23, 12)][i]
    else:
        charge, hit = (DIVE if diver else RING)[skill]
        a = [0.17, 0.42, 0.72, 0.95, 1, 0, 0, 0, 0, 0, 0, 0][i]
        b = [0, 0, 0, 0, 0, 1, 0.97, 0.90, 0.81, 0.63, 0.29, 0][i]
        pose = [x*a + y*b for x,y in zip(charge, hit)]
        step = 5*a + 11*b
    lean, dx, dy, upper, elbow, far, head, hammer = pose
    base = r.pivots["body"]

    def follow(name, parent, angle, move):
        pt = r.pivots[name]
        x, y = rotate(pt, r.pivots[parent], angle, move)
        return x - pt[0], y - pt[1]

    def draw(name, a, move):
        r.draw(name, angle=a, x=round(move[0]), y=round(move[1]))

    center = (dx, dy)
    # Feet stay planted when the torso pitches, with a small outward brace.
    d = r.pen("thighs")
    for side in (-1, 1):
        hip = rotate((base[0]+side*12,base[1]-5), base, lean, center)
        knee = ((60 if diver else 66)+side*(20+stride+step),
                (121 if diver else 138)+min(0,-lift*side))
        ax, ay = round(hip[0])+r.origin[0], round(hip[1])+r.origin[1]
        bx, by = round(knee[0])+r.origin[0], round(knee[1])+r.origin[1]
        for shift, width, color in [(0,18,"#101309"),(0,14,"#36361b"),(-2,8,"#49542a"),
                                    (-4,2,"#ac9249"),(3,3,"#202514")]:
            d.line((ax+shift,ay,bx+shift,by), color, width)
    draw("boot", 0, (stride + step, min(0, -lift)))
    draw("leg", 0, (-stride - step, min(0, lift)))
    if diver:
        rear = follow("far", "body", lean, center)
        wrist = follow("claw", "far", far * .35, rear)
        draw("far", far * .35, rear)
    else:
        wrist = follow("claw", "body", lean, center)
    draw("claw", far, wrist)
    draw("body", lean, center)
    name = "head" if diver else "pendulum"
    draw(name, head, follow(name, "body", lean, center))
    arm = follow("near", "body", lean, center)
    joint = follow("cuff", "near", upper, arm)
    draw("near", upper, arm)
    if not diver:
        grip = follow("hammer", "cuff", elbow, joint)
        draw("hammer", hammer, grip)
    draw("cuff", elbow, joint)
    if isinstance(skill, int) and 2 <= i < 10:
        d = r.pen("pressure" if diver else "chain")
        def coord(point, pivot, angle, move):
            x, y = rotate(point, r.pivots[pivot], angle, move)
            return round(x)+r.origin[0], round(y)+r.origin[1]
        if diver:
            x,y = coord((75,84), "body", lean, center)
            radius = 4 + min(i, 10-i)
            for s, color in [(radius, "#0b6970"), (radius-2, "#58d2bb"), (radius-4, "#e5fff1")]:
                d.ellipse((x-s,y-s,x+s,y+s), color)
            if skill == 2:
                for j in range(3):
                    x,y = coord((110,118), "claw", far, wrist)
                    t = max(i-4, 0)
                    x += (j-1)*(11+4*t)
                    y -= 12 + (7 if j == 1 else 4)*t
                    d.ellipse((x-6,y-6,x+6,y+6), "#162d26", "#9a8b52", 2)
                    d.line((x-3,y,x+3,y), "#94ffde", 2)
                    d.line((x,y-3,x,y+3), "#94ffde", 2)
        elif skill == 2:
            x,y = coord((126,130), "claw", far, wrist)
            for k in range([1, 2, 3, 6, 6, 5, 4, 2][i-2]):
                dy = 2 if k % 2 else 4
                d.ellipse((x-4,y-dy,x+5,y+dy), outline="#e4b75f", width=2)
                x += 7


if __name__ == "__main__":
    diver()
    bell()
