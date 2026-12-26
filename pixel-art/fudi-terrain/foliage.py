"""Bake bend and pollen masks for the nine painted landscapes, in ground-grid order."""
import numpy as np
from PIL import Image, ImageFilter
from build import OUT, PAINTINGS, ROAD

# Pale blossoms, bronze leaves and straw tops need hand placement.
# Each ellipse uses centre and radii on the 512-wide layout sheet.
CROWNS = {
    "grove": [(25, 82, 18, 19), (9, 134, 17, 14), (98, 137, 12, 15),
              (82, 201, 16, 15), (208, 11, 20, 14), (325, 57, 12, 10),
              (425, 9, 22, 15), (506, 66, 12, 11), (345, 220, 12, 11),
              (392, 264, 17, 18), (494, 226, 20, 17), (274, 321, 25, 13),
              (17, 262, 19, 15), (134, 307, 14, 17), (460, 310, 16, 12)],
    "post": [(30, 53, 24, 21), (334, 73, 12, 12), (461, 85, 13, 13),
             (446, 208, 18, 10), (381, 256, 14, 11)],
    "ruins": [(230, 52, 8, 9), (404, 154, 10, 10), (422, 163, 20, 15),
              (206, 276, 18, 16), (493, 241, 6, 7)],
    "causeway": [(65, 10, 8, 9), (222, 56, 7, 6), (363, 55, 8, 9),
                 (31, 187, 9, 9), (411, 248, 9, 12), (484, 25, 9, 8)],
    "wetland": [(10, 83, 15, 14), (424, 266, 10, 7), (506, 313, 10, 9)],
    "archive": [(335, 23, 15, 11), (390, 136, 10, 9), (442, 150, 9, 9),
                (189, 135, 7, 9), (250, 310, 9, 10), (486, 206, 7, 8)],
}
# Marsh reeds stand over blue painted shallows. Pin the waterline at each clump.
REEDS = [
    (139, 31, 30), (221, 10, 22), (276, 13, 19), (411, 27, 17), (454, 20, 17),
    (96, 63, 22), (114, 68, 16), (178, 77, 12), (220, 69, 14), (443, 65, 14),
    (70, 135, 20), (110, 111, 15), (148, 99, 15), (212, 123, 12), (254, 117, 12),
    (330, 101, 16), (408, 89, 13), (459, 119, 17), (386, 142, 19), (414, 160, 16),
    (42, 223, 20), (68, 223, 15), (89, 209, 19), (122, 218, 14), (97, 274, 34),
    (188, 245, 20), (215, 258, 18), (242, 293, 18), (275, 229, 15), (328, 207, 21),
    (366, 247, 14), (115, 325, 20), (209, 320, 14), (357, 325, 16), (505, 330, 18),
]


def blur(field, radius):
    return np.float32(Image.fromarray(np.uint8(field * 255)).filter(ImageFilter.GaussianBlur(radius))) / 255


def foliage(name):
    art = Image.open(PAINTINGS / f"{name}.webp").convert("RGB").resize((384, 256), Image.Resampling.BOX)
    r, g, b = np.float32(art).transpose(2, 0, 1)
    # Dense leafy areas in this palette. Pine needles are much bluer than grass.
    leaves = (g > r + 3) & (g > b + 5) & (g < 137)
    if name in ("refuge", "kilnwood", "causeway"):
        leaves |= (g > r + 6) & (g > b - 1) & (g < 90)
    bank = np.asarray(Image.open(OUT / f"{name}-shore.png"))[:, :, 0]
    leaves &= bank.reshape(256, 2, 384, 2).mean((1, 3)) < 42
    mass = np.clip((blur(leaves, 1.4) - .16) * 2, 0, 1)
    # Give more travel to the upper fringe than to leaves beside the soil.
    bend = mass * (.22 + .41 * np.pad(mass[5:], ((0, 5), (0, 0))))
    y, x = (np.indices(bend.shape) + .5) * (4 / 3)
    for cx, cy, rx, ry in CROWNS.get(name, []):
        h = (y - cy) / ry
        d = ((x - cx) / rx)**2 + h**2
        bend = np.maximum(bend, np.clip((1 - d) * 2, 0, 1) * (.57 - .35 * h))
    if name == "wetland":
        for cx, cy, rx in REEDS:
            h = (y - cy) / 10
            d = ((x - cx) / rx)**2 + h**2
            bend = np.maximum(bend, np.clip((1 - d) * 2, 0, 1) * (.64 - .46 * h))
    paths = Image.open(OUT.parent / "routes" / f"{name}-paths.png").resize((384, 256))
    margin = np.clip((26 - np.float32(paths).max(axis=2)) / 18, 0, 1)
    bend = blur(bend.clip(0, 1), .8) * margin
    pollen = np.clip((blur(bend, 6) - .05) * 4, 0, 1) * margin
    # Deciduous cover. Exclude blue-green conifers, water and decking.
    green = (g > r*.94) & (g > b+13) & (g > 42)
    if name in ("refuge", "kilnwood", "quarry"):
        green &= (g > b+32) & (g > 82)
    cover = blur(green, 0.65) * margin
    cover[bank.reshape(256, 2, 384, 2).max((1, 3)) > 42] = 0
    return np.uint8(np.dstack((bend, pollen, cover)) * 255)


if __name__ == "__main__":
    sheet = np.zeros((3 * 256, 3 * 384, 3), np.uint8)
    for index, name in enumerate(ROAD):
        y, x = index // 3 * 256, index % 3 * 384
        sheet[y:y+256, x:x+384] = foliage(name)
    Image.fromarray(sheet).save(OUT / "foliage.png", optimize=True)
