"""归航眺望台的引灯、转镜和航灯。80×80，光轴 (40, 32)。"""
from math import cos, pi, sin, tau
from PIL import Image
from props import (
    Sprite, OUT, ROOT, INK, SLATE, IRON, GREY, SILVER, IVORY, BARK, UMBER, OAK,
    HONEY, GOLD, PINE, JADE, AQUA, MINT, RED, SCARLET, bolt, gem, pedestal,
)


def stand(s):
    pedestal(s, 18, 62, 44)
    pedestal(s, 24, 56, 32)
    s.rect(34, 38, 46, 60, SLATE)
    s.rect(35, 39, 42, 59, IRON)
    s.line(36, 46, 36, 59, GREY)
    for y in (48, 56):
        s.rect(32, y, 48, y+3, BARK)
        s.rect(33, y, 45, y+2, OAK)
        s.line(34, y, 42, y, GOLD)
    for x in (27, 53):
        bolt(s, x, 65)


def sunlight(s):
    stand(s)
    for dx, dy in [(0, -1), (1, -1), (1, 0), (-1, 0), (-1, -1)]:
        x, y = 40 + 13*dx, 32 + 13*dy
        tip = 12 if dx*dy == 0 else 5
        s.polygon([(x-dy*4, y+dx*4), (x+tip*dx, y+tip*dy), (x+dy*4, y-dx*4)], UMBER)
        s.line(x, y, x+(tip-1)*dx, y+(tip-1)*dy, GOLD)
    for r, c in [(16, BARK), (15, OAK), (13, HONEY), (12, UMBER), (10, BARK),
                 (9, RED), (8, SCARLET), (6, HONEY), (5, GOLD), (3, IVORY)]:
        s.circle(40, 32, r, c, fill=True)
    s.contour([(26, 29), (30, 22), (35, 19), (41, 18)], GOLD, close=False)
    s.line(40, 10, 40, 16, HONEY)
    s.line(17, 32, 24, 32, HONEY)
    s.line(56, 32, 63, 32, OAK)
    s.line(34, 29, 37, 26, IVORY)
    for x in (25, 55):
        bolt(s, x, 32)
    gem(s, 40, 51, 4, BARK)
    gem(s, 40, 51, 3, SCARLET)
    gem(s, 40, 50, 1, GOLD)


def face(x, h, yaw):
    r = abs(x) + abs(h)
    if r >= 19:
        return GOLD if h < -x else OAK
    if r >= 16:
        return BARK if r == 16 else (HONEY if h < 0 else UMBER)
    if cos(yaw) < 0:
        # Raised bronze sun on a ribbed back plate.
        if r >= 14:
            return PINE
        if r in (10, 11) or min(abs(x), abs(h)) == 0:
            return HONEY if x+h < 0 else OAK
        if r > 5:
            return UMBER if r < 10 else BARK
    elif r > 5:
        if min(abs(x - 7) + abs(h + 2), abs(x + 7) + abs(h - 2)) <= 1:
            return MINT
        # Reflection travels across the glass, not the bronze rim.
        band = x + h + round(9 * sin(yaw))
        if band in (-3, -2):
            return MINT
        if -2 < band < 5 or band == 8:
            return AQUA
        return PINE if h > 9 or r >= 15 else JADE
    if r >= 4:
        return INK
    if r >= 3:
        return JADE
    return MINT if r > 1 else IVORY


def relay(s, frame):
    stand(s)
    yaw = -pi/4 - frame * tau/48
    c, t = cos(yaw), sin(yaw)

    def fork(side):
        def p(x, y):
            return round(40 + c*x*side), round(32 + y - t*x*side*.38)
        s.polygon([p(23, -9), p(25, -1), p(23, 10), p(2, 23),
                   p(0, 18), p(18, 7), p(20, -1)], BARK)
        s.contour([p(23, -7), p(24, 1), p(22, 10), p(0, 22)], OAK, close=False)
        s.contour([p(22, -4), p(22, 8), p(1, 20)], GOLD, close=False)
        x, y = p(22, 0)
        gem(s, x, y, 5, BARK)
        gem(s, x, y, 4, OAK)
        gem(s, x, y, 2, PINE)
        gem(s, x, y, 1, AQUA)
        s.px(x-1, y-1, IVORY)

    near = -1 if t > 0 else 1
    fork(-near)
    # Stack 41 one-pixel slices from the bottom up. Invert the yaw at
    # each column to find the exposed ends of the copper and glass.
    def limits(offset, step, radius):
        if abs(step) < 0.001:
            return -25, 25
        low = (-radius - offset) / step
        high = (radius - offset) / step
        return (low, high) if step > 0 else (high, low)

    for h in range(20, -21, -1):
        w = 20.5 - abs(h)
        half = int(w*abs(c) + 4.5*abs(t))
        for x in range(-half, half+1):
            left, right = limits(c*x, -t, w)
            back, front = limits(t*x, c, 4.5)
            low, high = max(left, back), min(right, front)
            for j in range(round(low*.38), round(high*.38)+1):
                depth = min(high, max(low, j/.38))
                if j == round(high*.38) and high == front:
                    color = face(round(c*x-t*high), h, yaw)
                else:
                    z = abs(t*x+c*depth)
                    if h < 0:
                        color = GOLD if z > 3 else (HONEY if z > 1.1 else OAK)
                        if -17 <= h <= -14 or -6 <= h <= -4:
                            color = IVORY if z > 3 else OAK if h in (-17, -6) else GOLD
                    else:
                        color = OAK if z > 3 else (UMBER if z > 1.1 else BARK)
                s.px(40+x, 32+h+j, color)
    fork(near)
    s.ellipse(32, 52, 48, 56, BARK)
    s.ellipse(33, 52, 47, 54, OAK)
    s.line(35, 52, 43, 52, GOLD)
    gem(s, 40, 53, 2, JADE)
    s.px(40, 52, MINT)


def lantern(s, lit):
    stand(s)
    s.polygon([(28, 47), (52, 47), (56, 62), (51, 66), (27, 65)], SLATE)
    s.polygon([(28, 47), (42, 47), (45, 65), (25, 63)], IRON)
    s.line(29, 50, 27, 60, GREY)
    s.line(51, 51, 53, 60, OAK)
    s.contour([(25, 61), (29, 63), (51, 63), (55, 61)], OAK, close=False)
    s.line(29, 63, 42, 63, GOLD)
    for dx in (-10, 0, 10):
        gem(s, 40+dx, 56, 3, BARK)
        gem(s, 40+dx, 56, 2, AQUA if lit else GREY)
    s.rect(23, 21, 57, 46, PINE)
    for x in (23, 30, 48, 55):
        s.rect(x, 23, x+2, 46, BARK)
        s.line(x, 25, x, 44, HONEY)
    for x in (27, 52):
        s.rect(x, 26, x+1, 40, AQUA if lit else IRON)
    gem(s, 40, 32, 9, JADE if lit else INK)
    gem(s, 40, 32, 7, AQUA if lit else IRON)
    gem(s, 40, 32, 4, MINT if lit else GREY)
    gem(s, 40, 32, 2, IVORY if lit else SILVER)
    for y in (21, 44):
        s.rect(19, y, 61, y+4, BARK)
        s.rect(20, y, 58, y+2, OAK)
        s.line(21, y, 47, y, GOLD)
    s.polygon([(16, 17), (24, 17), (40, 6), (56, 17), (64, 17),
               (58, 22), (22, 22)], PINE)
    s.polygon([(17, 17), (24, 17), (40, 7), (34, 20), (21, 20)], JADE)
    for x in (28, 34, 46, 52):
        s.line(x, 20, 40, 8, AQUA if x < 40 else JADE)
    s.contour([(23, 18), (40, 7), (45, 10)], AQUA, close=False)
    s.contour([(16, 17), (20, 21), (60, 21), (64, 17)], HONEY, close=False)
    s.line(21, 21, 41, 21, GOLD)
    for x in (19, 61):
        s.line(x, 21, x, 29, OAK)
        gem(s, x, 30, 2, HONEY)
        s.px(x, 29, IVORY)
    gem(s, 40, 7, 4, OAK)
    gem(s, 39, 6, 2, GOLD)


if __name__ == "__main__":
    review = ROOT / ".local/terrace-puzzle"
    review.mkdir(parents=True, exist_ok=True)
    strip = Image.new("RGBA", (320, 80))
    shadow = Sprite(80, 80)
    shadow.ellipse(15, 69, 68, 77, (18, 22, 35, 102))
    shadow.ellipse(21, 71, 61, 76, (18, 22, 35, 165))
    for i, key in enumerate(("sunlight", "relay", "beacon", "beacon-lit")):
        sheet = Image.new("RGBA", (960, 320) if key == "relay" else (80, 80))
        for frame in range(48 if key == "relay" else 1):
            s = Sprite(80, 80)
            if i == 0:
                sunlight(s)
            elif i == 1:
                relay(s, frame)
            else:
                lantern(s, i == 3)
            s.outline(INK)
            assert len(s.used_colors()) <= 16
            sprite = Image.alpha_composite(shadow.composite(), s.composite())
            sheet.paste(sprite, (frame % 12 * 80, frame // 12 * 80))
        sheet.save(OUT / f"{key}.png")
        strip.paste(sheet.crop((0, 0, 80, 80)), (i*80, 0))
    strip.resize((1280, 320), Image.Resampling.NEAREST).save(review / "beacons.png")
