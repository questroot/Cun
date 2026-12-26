"""Draw three snow outcrops with a common ground plane, scale and light."""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageColor

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ASSETS = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain"
ROCK = ["#172731", "#223846", "#324b5b", "#435f70", "#597786", "#768e98", "#97a8a8", "#b9c0b1"]
ICE = ["#416485", "#5e819c", "#79a0ba", "#99c0d2", "#bbd9e0", "#d9ebea", "#f4f5e8"]
PINE = ["#192637", "#104358", "#1e6279", "#388ba0", "#6cb1bd", "#503b36", "#8c6444", "#d4a564"]
TREES = [
    [(73, 191, 36), (189, 205, 48), (208, 211, 21), (94, 265, 31)],
    [(65, 233, 41), (145, 142, 48), (163, 157, 24), (172, 245, 24)],
    [(56, 252, 41), (76, 244, 22), (165, 260, 32)],
]

# Rock centres as percentages of each footprint, radii and relief in pixels.
RIDGES = [
    (229, 204, [(21, 25, 48, 42, 43), (44, 25, 50, 54, 75), (74, 25, 45, 39, 53),
                (85, 41, 39, 36, 47), (25, 49, 52, 41, 71), (51, 51, 50, 46, 110),
                (69, 55, 35, 42, 83), (17, 74, 36, 42, 35), (36, 72, 38, 35, 57),
                (62, 78, 50, 38, 42), (84, 76, 39, 35, 33)]),
    (187, 245, [(18, 14, 35, 34, 33), (56, 16, 56, 44, 56), (79, 27, 44, 46, 66),
                (25, 34, 45, 43, 51), (52, 44, 58, 52, 126), (80, 50, 37, 52, 63),
                (17, 61, 31, 40, 75), (41, 69, 41, 38, 90), (67, 71, 48, 47, 73),
                (26, 88, 43, 29, 29), (75, 88, 47, 32, 43)]),
    (208, 136, [(17, 28, 40, 34, 36), (39, 33, 42, 40, 49), (65, 24, 39, 32, 58),
                (83, 34, 37, 42, 50), (22, 52, 48, 38, 90), (50, 57, 42, 45, 45),
                (71, 53, 49, 39, 75), (88, 72, 26, 33, 40), (33, 81, 45, 29, 28),
                (65, 80, 42, 27, 20)]),
]


def crag(width, depth, peaks, seed):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:300, 0:240]

    def noise(sx, sy):
        plane = rng.standard_normal((300 // sy, 240 // sx)).astype("f")
        return np.asarray(Image.fromarray(plane).resize((240, 300), Image.Resampling.BICUBIC))

    grains = noise(3, 4)
    strata = noise(7, 2)
    u = x + noise(10, 14) * 2.4 + 0.6 * grains
    v = y + noise(14, 9) * 2.1 + 0.5 * strata
    left = 120 - width / 2
    top = 294 - depth
    rim = np.minimum(width / 2 - abs(u - 120), depth / 2 - abs(v - top - depth / 2))
    rim = np.minimum(rim, np.minimum(width / 2 + 1 - abs(x - 120), 295 - y))
    height = np.zeros_like(u)
    for px, py, rx, ry, h in peaks:
        dx = (u - left - px * width / 100) / rx
        dy = (v - top - py * depth / 100) / ry
        a = dx + dy * rng.uniform(-0.4, 0.4)
        b = dy + dx * rng.uniform(-0.4, 0.4)
        r = np.maximum(np.maximum(abs(a), abs(b)), (abs(a) + abs(b)) * 0.68)
        crown = 1 - r * 0.34 - abs(dx + dy) * 0.09
        height = np.maximum(height, h * np.minimum(crown, (1 - r) * 1.9))
    height += (height > 0) * (0.8 * grains + 0.4 * strata + 3 * noise(7, 8))
    height = np.clip(np.minimum(height, rim * 2.3), 0, 290)
    dy, dx = np.gradient(height)
    slope = np.hypot(dx, dy * 0.55)
    light = (1 + dx + dy * 0.57) / np.hypot(1, slope)
    shadow = np.zeros_like(height)
    # Cast light from the upper left, without wrapping onto the far edge.
    for d in range(2, 67, 2):
        cast = height[:-d // 2, :-d] - height[d // 2:, d:] - d * 0.78
        shadow[d // 2:, d:] = np.maximum(shadow[d // 2:, d:], cast)
    light = light + np.minimum(height / 76, 0.74) - (shadow > 2) * 0.55 - (shadow > 13) * 0.28
    rock = np.clip(np.rint(3.3 + light * 1.72 + grains * 0.32), 0, len(ROCK) - 1).astype(int)
    ice = np.clip(np.rint(3 + light * 1.55), 0, len(ICE) - 1).astype(int)
    snow = slope < 1.02 + height * 0.005 + noise(12, 11) * 0.41
    # Project the ridge back to front. Index zero is transparent.
    out = Image.new("L", (240, 300))
    pen = ImageDraw.Draw(out)
    for j, i in zip(*np.where(height > 2)):
        p = int(j - height[j, i])
        pen.line((i, p, i, j), int(rock[j, i]) + 1)
        if snow[j, i]:
            pen.line((i, p - 2, i, p), int(ice[j, i]) + len(ROCK) + 1)
    facets = noise(3, 10) * 0.58 + noise(8, 3) * 0.31 + 0.16 * strata
    stone = np.asarray(out).astype(int)
    walls = (stone > 0) & (stone <= len(ROCK))
    stone[walls] = np.clip(stone + np.rint(facets), 1, len(ROCK))[walls]
    palette = np.array([(0, 0, 0, 0)] + [ImageColor.getcolor(c, "RGBA") for c in ROCK + ICE], dtype="uint8")
    image = Image.fromarray(palette[stone])
    pen = ImageDraw.Draw(image)
    for _ in range(width // 10):
        i = int(rng.integers(left + 5, left + width - 5))
        j = int(rng.integers(280, 295))
        r = int(rng.integers(2, 7))
        pen.polygon([(i-r, j), (i-r+1, j-r), (i+1, j-r-2), (i+r, j-2), (i+r-1, j), (i, j+1)], ROCK[2])
        pen.polygon([(i-r, j), (i-r+1, j-r), (i, j-r-2), (i+1, j-r//2), (i-1, j)], ROCK[4])
        pen.polygon([(i-r+1, j-r), (i, j-r-2), (i+r-1, j-r), (i+1, j-r+2)], ICE[int(rng.integers(2, 6))])
    return image


def vegetation(art, trees):
    pine = Image.open(ASSETS.parent / "fine/scenery/snow_pine.png")
    colors = Image.new("P", (1, 1))
    colors.putpalette([v for c in PINE + ROCK + ICE for v in ImageColor.getrgb(c)])
    for x, y, width in trees:
        h = round(width * pine.height / pine.width)
        tree = pine.resize((width, h))
        mask = tree.getchannel("A").point(lambda a: 255 if a > 105 else 0)
        leaves = tree.convert("RGB").quantize(palette=colors, dither=Image.Dither.NONE)
        art.paste(leaves.convert("RGBA"), (x - width // 2, y - h), mask)


if __name__ == "__main__":
    sheet = Sprite(720, 300)
    for i, ridge in enumerate(RIDGES):
        art = crag(*ridge, 31 + i)
        vegetation(art, TREES[i])
        x0, y0, x1, y1 = art.getbbox()
        assert x0 > 0 and y0 > 0 and x1 < 240 and y1 < 300
        sheet._img().paste(art, (i * 240, 0))
    ASSETS.mkdir(parents=True, exist_ok=True)
    sheet.save_png(ASSETS / "crags.png")
