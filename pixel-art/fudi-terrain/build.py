"""Build Fudi's four terrain brushes, snow and the visual grids for the nine paintings."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "card-demo/assets"
PAINTINGS = ROOT / "backgrounds/fudi"
OUT = ROOT / "fudi/terrain"


# Each cell of the atlas is periodic at 256 px. Draw in palette indices.
rng = np.random.default_rng(307)
N = 256
S = 384


def cut(left, right):
    """Lowest squared difference path down the overlap, one step per row."""
    cost = (left.astype(np.int32) - right) ** 2
    steps = np.zeros_like(cost)
    for y in range(1, len(cost)):
        prev = np.pad(cost[y - 1], 1, constant_values=10**8)
        choices = np.stack((prev[:-2], prev[1:-1], prev[2:]))
        cost[y] += choices.min(axis=0)
        steps[y] = choices.argmin(axis=0) - 1
    seam = [cost[-1].argmin()]
    for step in steps[:0:-1]:
        seam.append(seam[-1] + step[seam[-1]])
    return np.where(np.arange(cost.shape[1]) < np.array(seam[::-1])[:, None], left, right)


def quilt(source):
    # 80 px patches, 16 px overlap. The last seam in each direction wraps.
    a = np.asarray(source)
    rows = []
    for _ in range(4):
        patches = [a[y:y+80, x:x+80] for x, y in rng.integers(S-80, size=(4, 2))]
        row = np.hstack([np.hstack((cut(patches[i-1][:, 64:], p[:, :16]), p[:, 16:64]))
                         for i, p in enumerate(patches)])
        rows.append(row)
    return np.vstack([np.vstack((cut(rows[i-1][64:].T, p[:16].T).T, p[16:64]))
                      for i, p in enumerate(rows)])


def ground():
    # Broad windblown patches cut across the smaller flecks and hollows.
    field = Image.new("L", (S, S), 128)
    d = ImageDraw.Draw(field)
    for x, y in rng.integers(S, size=(220, 2)):
        w = rng.integers(10, 38)
        c = int(rng.choice([118, 124, 134, 140]))
        for u, v in rng.integers(-8, 9, size=(7, 2)):
            d.ellipse((x+u, y+v, x+u+w, y+v+w//3), c)
    return field, d


def snow():
    field, d = ground()
    for x, y in rng.integers(S, size=(1050, 2)):
        w = rng.integers(2, 11)
        d.line((x, y, x+w, y-1), int(rng.choice([114, 124, 139, 149])))
    for x, y in rng.integers(S, size=(36, 2)):
        for u, v in rng.integers(-6, 7, size=(4, 2)):
            d.line((x+u, y+v, x+u+4, y+v), 98)
            d.line((x+u, y+v-1, x+u+2, y+v-1), 73)
            d.line((x+u, y+v-2, x+u+1, y+v-2), 161)
    return quilt(field)


def meadow():
    field, d = ground()
    for x, y in rng.integers(S, size=(2700, 2)):
        c = int(rng.choice([108, 117, 137, 148]))
        d.line((x, y, x+3, y-1), c)
        d.line((x+2, y+1, x+4, y), c)
    for x, y in rng.integers(S, size=(810, 2)):
        d.ellipse((x-2, y, x+4, y+1), 92)
        for i, dx in enumerate((-2, 1, 3)):
            h = rng.integers(2, 6)
            d.line((x+i, y, x+i+dx, y-h), 85)
            d.line((x+i-1, y-1, x+i+dx-1, y-h), 167 if i < 2 else 135)
    return quilt(field)


def water():
    field, d = ground()
    for x, y in rng.integers(S, size=(1250, 2)):
        w = rng.integers(4, 19)
        c = int(rng.choice([104, 113, 135, 142]))
        d.line((x, y, x+w, y-1), c)
        d.line((x+w, y-1, x+w+6, y), c)
    for x, y in rng.integers(S, size=(130, 2)):
        d.line((x, y, x+7, y, x+10, y+1, x+16, y+1), 155)
        d.line((x+6, y+2, x+12, y+2), 176)
        d.line((x+2, y+4, x+5, y+4), 151)
    return quilt(field)


def gravel():
    field, d = ground()
    for _ in range(4600):
        x, y = rng.integers(S, size=2)
        w = rng.integers(3, 13)
        h = max(2, w//2)
        c = int(rng.choice([107, 118, 132, 145, 155]))
        d.ellipse((x, y+1, x+w, y+h+1), 86)
        d.ellipse((x, y, x+w, y+h), c)
        d.line((x+1, y+1, x+w//2, y), c+23)
    return quilt(field)


def paving():
    field = Image.new("L", (N, N), 75)
    # Stagger and vary lengths. Wrap the last block of each course across x=0.
    for y in range(0, N, 16):
        x = 16 if y % 32 else 0
        widths = rng.permutation([24, 24, 32, 32, 32, 32, 40, 40])
        for w in widths:
            tile = Image.new("L", (w, 16), 73)
            pen = ImageDraw.Draw(tile)
            c = int(rng.choice([120, 125, 128, 132, 138, 143]))
            pen.rounded_rectangle((0, 0, w-2, 14), radius=2, fill=c)
            pen.line((0, 11, 0, 2, 2, 0, w-5, 0), c+20)
            pen.line((2, 14, w-4, 14, w-2, 12, w-2, 3), c-24)
            pen.line((4, 13, w-5, 13), c-11)
            for _ in range(7):
                u, v = rng.integers([2, 2], [w-6, 13])
                pen.line((u, v, u+3, v-1), c+int(rng.choice([-10, 7])))
            if rng.random() < .23:
                u = rng.integers(8, w-9)
                pen.line((u, 0, u+1, 3, u-2, 5, u-2, 7), c-30)
                pen.line((u+1, 0, u+2, 3), c+14)
            field.paste(tile, (x, y))
            field.paste(tile, (x-N, y))
            x += w
    return np.asarray(field)


def corners():
    # The first 16 rows hold signed distances for TL, TR, BL, BR bitmasks.
    # Below them is a periodic height field for broken snow edges and drifts.
    mask = np.zeros((N, N), np.uint8)
    y, x = (np.indices((16, 16)) + .5) / 16
    radii = np.array([np.hypot(u, v) for v in (y, 1-y) for u in (x, 1-x)])
    straight = {3: .5-y, 5: .5-x, 10: x-.5, 12: y-.5}
    for bits in range(1, 16):
        pick = [(bits >> i) & 1 for i in range(4)]
        if bits in straight:
            dist = straight[bits]
        elif sum(pick) == 4:
            dist = .5
        elif sum(pick) == 3:
            dist = radii[pick.index(0)] - .5
        else:
            dist = .5 - radii[np.array(pick, bool)].min(axis=0)
        mask[:16, bits*16:bits*16+16] = np.clip((dist+.5)*255, 0, 255)
    noise = np.zeros((240, 256), float)
    for scale, amount in ((16, 29), (8, 18), (4, 12), (2, 10), (1, 6)):
        coarse = rng.standard_normal((240//scale, 256//scale)).astype("f")
        periodic = Image.fromarray(np.pad(coarse, 2, mode="wrap"))
        enlarged = periodic.resize((256+4*scale, 240+4*scale), Image.Resampling.BICUBIC)
        noise += np.asarray(enlarged)[2*scale:-2*scale, 2*scale:-2*scale] * amount
    mask[16:] = np.clip(128+noise, 0, 255)
    return mask


# Only classify the open floor. Never use this visual grid for movement.
# RGB samples of each region's paving, from the original 1536x1024 paintings.
ROAD = {
    "grove": (229, 191, 135), "post": (204, 183, 158), "quarry": (218, 179, 139),
    "ruins": (166, 166, 149), "refuge": (184, 164, 138), "wetland": (187, 165, 134),
    "causeway": (181, 168, 152), "kilnwood": (164, 130, 98), "archive": (194, 173, 166),
}


def painting_grid(name, data):
    pixels = np.float32(Image.open(PAINTINGS / f"{name}.webp").convert("RGB"))
    cells = pixels.reshape(128, 8, 192, 8, 3)
    mean = cells.mean((1, 3))
    detail = cells.std((1, 3)).mean(axis=2)
    r, g, b = mean.transpose(2, 0, 1)
    grid = np.zeros((128, 192), np.uint8)
    grid[(g > b+26) & (g > r*.91) & (detail < 22) & (g > 55)] = 1
    grid[(b > r+18) & (g > r+19) & (detail < 15) & (b > 53) & (r < 82)] = 2
    lanes = Image.new("L", (192, 128))
    pen = ImageDraw.Draw(lanes)
    for lane in data["roads"]:
        points = [(round(x*192), round(y*128)) for x, y in lane]
        pen.line(points, 1, width=20, joint="curve")
    near = np.asarray(lanes) > 0
    road = np.abs(mean - ROAD[name]).max(axis=2)
    if name == "grove":
        road = np.minimum(road, np.abs(mean - (190, 163, 111)).max(axis=2))
    surface = near & (detail < 20) & (road < 32)
    grid[surface] = 3
    if name not in ("refuge", "wetland", "kilnwood"):
        grid[surface & (road < 21) & (detail < 16)] = 4
    if name == "post":
        grid[(g < r) & (g < b+39) & (r > 130) & (grid == 1)] = 0
    if name == "ruins":
        # Keep the inlaid circular emblems in the original stone plazas.
        y, x = np.indices(grid.shape) + .5
        for u, v in ((.08, .48), (.25, .48), (.5, .7), (.77, .25), (.92, .48)):
            grid[(x-u*192)**2 + (y-v*128)**2 < 4**2] = 0
    return grid


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    atlas = np.block([[snow(), meadow(), water()], [gravel(), paving(), corners()]])
    Image.fromarray(atlas).save(OUT / "brushes.png", optimize=True)
    maps = json.loads((PAINTINGS / "manifest.json").read_text(encoding="utf8"))["maps"]
    grids = np.zeros((384, 576), np.uint8)
    for i, name in enumerate(ROAD):
        y, x = i//3 * 128, i%3 * 192
        grid = painting_grid(name, maps[name])
        grids[y:y+128, x:x+192] = grid
        print(name, np.bincount(grid.ravel(), minlength=5))
    Image.fromarray(grids).save(OUT / "paintings.png", optimize=True)
