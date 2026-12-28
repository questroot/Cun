"""Pack imagegen directional animation into the existing 112 px character rig."""
from functools import cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

from weapons import held

SOURCE = Path(__file__).resolve().parents[2] / "output/imagegen/fudi-open"
ROW = [2, 1, 0, 1, 2, 3, 4, 3]
SHEETS = {"idle": "18_hero-idle", "walk": "16_hero-walk", "run": "17_hero-run"}


@cache
def sheet(kind):
    return Image.open(SOURCE / (SHEETS[kind] + ".png")).convert("RGB")


@cache
def cut(kind, row, index):
    # Cut at the actual green gutters. Some airborne frames cross a nominal row.
    y0, y1 = ([0, 207, 406, 603, 805, 1024] if kind == "run" else
              [0, 205, 410, 614, 819, 1024])[row:row+2]
    x = index * 192
    rgb = np.asarray(sheet(kind).crop((x, y0, x+192, y1)), dtype=np.int16)
    r, g, b = rgb.transpose(2, 0, 1)
    alpha = np.where(g > np.maximum(r, b) + 20, 0, 255).astype("uint8")
    rgb[:, :, 1] = np.minimum(g, np.maximum(r, b))
    sprite = Image.fromarray(rgb.astype("uint8")).convert("RGBA")
    sprite.putalpha(Image.fromarray(alpha))
    sprite = sprite.crop(sprite.getbbox())
    h = round(sprite.height * .33) if kind == "run" else 61
    w = round(sprite.width * h / sprite.height)
    sprite = sprite.resize((w, h), Image.Resampling.LANCZOS)
    sprite.putalpha(sprite.getchannel("A").point(lambda a: 255 if a > 125 else 0))
    return sprite

# Screen-space centres of the holding fist, before mirroring. Back views hold
# the blade outside the cape. The swing stays on the forward arm in profile.
IDLE = [(2, 36), (3, 36), (7, 36), (15, 36), (20, 36)]
WALK = [
    [(2,38),(3,34),(3,33),(3,33),(3,38),(4,34),(3,35),(3,38)],
    [(3,36),(6,33),(3,34),(3,36),(3,36),(3,36),(3,36),(4,36)],
    [(19,35),(16,34),(25,33),(19,32),(10,37),(25,34),(17,36),(14,35)],
    [(21,36),(26,34),(28,34),(22,31),(23,36),(21,35),(23,36),(22,36)],
    [(22,37),(20,32),(19,33),(20,32),(22,36),(21,33),(21,36),(21,36)]]
RUN = [
    [(3,31),(6,29),(3,24),(2,24),(2,31),(8,29),(5,30),(6,29)],
    [(4,31),(10,29),(2,24),(2,24),(2,28),(9,28),(8,30),(7,29)],
    [(7,29),(19,28),(10,24),(12,22),(9,25),(18,29),(15,30),(13,28)],
    [(31,21),(31,23),(37,18),(40,18),(35,22),(30,22),(29,22),(30,21)],
    [(24,24),(25,23),(28,19),(28,23),(25,24),(26,24),(25,24),(25,24)]]
# Torso pivot measured on each sprint pose, so a forward kick won't move the head.
RUN_HIPS = [
    [14,14,16,16,14,14,14,14], [14,13,14,16,14,13,13,14],
    [13,16,20,23,18,16,15,15], [14,15,19,21,18,15,15,14],
    [12,13,14,14,13,14,14,14]]


@cache
def body(kind, row, index):
    art = cut(kind, row, index)
    data = np.array(art, dtype=np.int16)
    r, g, b, a = data.transpose(2, 0, 1)
    y, x = np.indices(a.shape)
    # Encode the five existing dye channels only on the garment. Reserve all
    # skin, hair and ink so a ring can never tint the face or hands.
    slot = np.full(a.shape, 7)
    running = kind == "run"
    waist = 25 if running else 29
    collar_top = 13 if running else 15
    textile = (y >= collar_top) & (y < waist+9) & (b > 64) & (g > 90) & (r-g < 51)
    slot[textile] = 0
    slot[(y >= waist) & (r < b) & (g > 28)] = 1
    slot[(y >= waist+6) & (r > g+5) & (r < 175) & (g > b)] = 2
    slot[(y < collar_top+5) & textile & (r-b > 30)] = 3
    hand = IDLE[row] if kind == "idle" else (RUN if running else WALK)[row][index]
    hx, hy = hand
    slot[(abs(x-hx) <= 3) & (y >= hy-6) & (y <= hy-2) & (g < 115) & (r > b)] = 4
    shade = np.clip((g - np.array([57,15,21,48,16,0,0,0])[slot]) // np.array([32,14,18,32,18,1,1,1])[slot], 1, 6)
    r[:] = (r & 248) + slot
    g[:] = (g & 248) + np.where(slot == 7, 0, 3)
    g[slot < 5] &= 247
    b[:] = (b & 248) + shade
    data[a == 0] = 0
    return Image.fromarray(data.astype("uint8")), hand


def parts(view):
    row = ROW[view]
    art = body("idle", row, 0)[0]
    if view in (3, 4, 5):
        art = ImageOps.mirror(art)
    return art.crop((0, 0, art.width, 16)), art.crop((art.width//2-6, 16, art.width//2+6, 37))


def sequence(kind, direction, index, weapon):
    row = ROW[direction]
    flip = direction in (3, 4, 5)
    if kind in ("walk", "run") and flip:
        index = -index % 8
    sprite, (hx, hy) = body(kind, row, index)
    canvas = Image.new("RGBA", (112, 112))
    running = kind == "run"
    if running:
        x = 56 - RUN_HIPS[row][index]
        # Flight phase uses the arc of the pelvis, not the lowest toe.
        y = 88 - max(sprite.height, [57, 58, 61, 62, 58, 57, 58, 57][index])
    else:
        x = 56 - sprite.width // 2
        y = 87 - sprite.height
    if kind == "walk":
        y -= [0, 1, 2, 1, 0, 1, 2, 1][index]
    canvas.alpha_composite(sprite, (x, y))
    if weapon is not None:
        delta = [-12-16j, -16-12j, 17-12j, 17-12j, 12-16j][row]
        if running:
            delta = [-15-11j, -18-8j, -18-8j, 18-8j, 15-11j][row]
        blade = held(weapon, delta, .44)
        canvas.alpha_composite(blade, (x+hx-blade.width//2, y+hy-blade.height//2))
        fist = sprite.crop((hx-2, hy-2, hx+3, hy+3))
        canvas.alpha_composite(fist, (x+hx-2, y+hy-2))
    if kind == "idle" and index == 5:
        # Raise the collar with the breath. The planted feet stay in place.
        canvas.paste(canvas.crop((0, 1, 112, y+32)), (0, 0))
    if flip:
        canvas = ImageOps.mirror(canvas)
    image = canvas.resize((224, 224), Image.Resampling.NEAREST)
    if kind == "walk":
        # Read boot centres after trimming, in the same units as the turn solver.
        feet = []
        bottom = np.array(canvas.getchannel("A"))[y + 42:]
        for sign in (1, -1):
            region = bottom[:, :56] if sign < 0 else bottom[:, 56:]
            ys, xs = np.nonzero(region)
            foot = ys.max()
            toe = int(np.median(xs[ys >= foot-1])) - (56 if sign < 0 else 0)
            feet.append((toe, int(foot + y + 42 - 88), int(foot >= np.nonzero(bottom)[0].max() - 1)))
        image.info["feet"] = feet
    return image
