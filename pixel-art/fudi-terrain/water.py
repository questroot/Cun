"""Bake Fudi's shore distance, depth and exposure maps after building terrain and routes."""
from build import PAINTINGS, OUT, ROAD
import numpy as np
from PIL import Image, ImageFilter


def water_cells(name):
    image = Image.open(PAINTINGS / (name + ".webp")).convert("RGB")
    r, g, b = np.int16(image.resize((192, 128), Image.Resampling.BOX)).transpose(2, 0, 1)
    # Channels, forest pools and spring basins have quite different palettes.
    if name == "wetland":
        wet = (g > r+22) & (b > r+10) & (g < b+24)
    elif name == "ruins":
        wet = (b > r+52) & (g > r+38) & (b > g-5)
    elif name == "causeway":
        wet = (g > r+20) & (b > r+23)
    else:
        wet = (b > r+25) & (g > r+22)
    if name == "refuge":
        # Blue camp pennants between the western and eastern creeks.
        wet[:, 35:116] = False
        wet[:62, 145:] = False
    return np.asarray(Image.fromarray(wet.astype("uint8")).filter(ImageFilter.MedianFilter(3)))


def shoreline(name, tiles):
    # Bake the same half-cell shift and TL/TR/BL/BR cutouts as the ground shader.
    c = np.pad(water_cells(name), 1, mode="edge")
    bits = c[:-1, :-1] + 2*c[:-1, 1:] + 4*c[1:, :-1] + 8*c[1:, 1:]
    wet = tiles[bits].transpose(0, 2, 1, 3).reshape(516, 772)[2:-2, 2:-2] > 127
    paths = Image.open(OUT.parent / "routes" / (name + "-paths.png"))
    branch, _, road = np.asarray(paths.resize((768, 512))).transpose(2, 0, 1)
    wet &= (branch < 26) & (road < 32)
    return wet


def distance(mask, radius):
    # Separable squared Euclidean distance, capped beyond the last depth band.
    d = np.where(mask, 0, radius**2)
    for axis in (0, 1):
        line = d.swapaxes(0, axis)
        start = line.copy()
        for offset in range(1, radius):
            line[offset:] = np.minimum(line[offset:], start[:-offset] + offset**2)
            line[:-offset] = np.minimum(line[:-offset], start[offset:] + offset**2)
    return np.sqrt(d) - .5


def coast(name, tiles):
    wet = shoreline(name, tiles)
    d = np.where(wet, distance(~wet, 27), -distance(wet, 6))
    # In the painted pools darker submerged rock and deeper channels absorb light.
    src = Image.open(PAINTINGS / (name + ".webp")).resize((768, 512))
    brightness = np.float32(src.convert("L").filter(ImageFilter.GaussianBlur(4)))
    depth = np.clip(d / 20, 0, 1) * np.clip(1.25 - brightness / 175, .35, 1)
    # Exposure of each shoreline to the oncoming wave.
    shore = Image.fromarray(np.uint8((d + 6) * 7)).filter(ImageFilter.GaussianBlur(2))
    dy, dx = np.gradient(np.float32(shore) / 7)
    exposure = np.clip(.4 - dx*.31 - dy*.63, 0, 1) * np.clip(1-d/9, 0, 1)
    data = np.dstack(((d + 5.5) * 8, depth * 255, exposure * 255))
    data[d <= -5] = 0
    Image.fromarray(np.uint8(np.clip(data, 0, 255))).save(OUT / (name + "-shore.png"), optimize=True)


def current():
    # Periodic displacement, short capillary waves and a warped caustic lattice.
    rng = np.random.default_rng(413)

    def noise(scale):
        grid = rng.standard_normal((256//scale, 256//scale)).astype("f")
        image = Image.fromarray(np.pad(grid, 2, mode="wrap"))
        size = 256 + 4*scale
        return np.asarray(image.resize((size, size), Image.Resampling.BICUBIC))[2*scale:-2*scale, 2*scale:-2*scale]

    flow = noise(32) * .65 + noise(16) * .35 + noise(8) * .18
    ripple = noise(8) * .55 + noise(4) * .4 + noise(2) * .16
    y, x = np.indices((256, 256), dtype="f")
    x += flow * 5
    y += noise(16) * 3
    nearest = second = np.full(x.shape, np.inf)
    for u, v in rng.random((88, 2)) * 256:
        d = np.hypot((x-u+128) % 256-128, (y-v+128) % 256-128)
        second = np.minimum(second, np.maximum(nearest, d))
        nearest = np.minimum(nearest, d)
    lattice = np.exp(-(second-nearest)**2 / 16)
    data = np.dstack((.5 + flow*.27, .5 + ripple*.3, lattice))
    Image.fromarray(np.uint8(np.clip(data*255, 0, 255))).save(OUT / "current.png", optimize=True)


if __name__ == "__main__":
    brush = np.asarray(Image.open(OUT / "brushes.png"))
    cutouts = brush[258:272:4, 514::4].reshape(4, 16, 4).transpose(1, 0, 2)
    for region in ROAD:
        coast(region, cutouts)
    current()
