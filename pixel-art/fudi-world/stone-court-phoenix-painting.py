from pathlib import Path
import sys

from PIL import Image, ImageDraw


# Trace the parts on the 1024px painting, leaving overlap at the joints.
TAIL = [
    (522, 588), (565, 572), (593, 580), (631, 599), (781, 586),
    (839, 915), (753, 989), (278, 987), (268, 699), (478, 699),
    (555, 693), (557, 655), (524, 648),
]
LEFT_WING = [
    (55, 54), (350, 50), (385, 343), (385, 407), (420, 442),
    (440, 465), (427, 510), (426, 558), (436, 588), (75, 597),
]
RIGHT_WING = [
    (546, 451), (592, 428), (627, 384), (625, 197), (844, 56),
    (989, 56), (974, 597), (638, 593), (572, 584), (544, 539),
    (527, 497), (524, 469),
]
BODY = [
    (438, 406), (549, 408), (542, 441), (541, 471), (551, 497),
    (563, 541), (593, 590), (589, 629), (561, 652), (568, 702),
    (454, 704), (442, 655), (402, 611), (397, 552), (407, 507),
    (422, 475), (446, 455), (452, 425),
]
HEAD = [
    (393, 145), (624, 146), (620, 395), (570, 429), (522, 446),
    (506, 453), (450, 443), (419, 454), (399, 423),
]


def key_background(source):
    pixels = []
    channels = iter(source.tobytes())
    for red, green, blue in zip(channels, channels, channels, strict=True):
        spill = green - max(red, blue)
        opacity = min(255, max(0, round(255 * (84 - spill) / 66)))
        pixels.append((red, green - max(0, spill - 18), blue, opacity))
    cutout = Image.new("RGBA", source.size)
    cutout.putdata(pixels)
    return cutout


def build(source_path, atlas_path):
    with Image.open(source_path) as image:
        source = image.convert("RGB")
    if source.size != (1024, 1024):
        raise ValueError("Expected the 1024 x 1024 phoenix reference")
    painting = key_background(source)
    atlas = Image.new("RGBA", (1536, 1024))
    for index, points in enumerate((TAIL, LEFT_WING, RIGHT_WING, BODY, HEAD)):
        mask = Image.new("L", source.size)
        ImageDraw.Draw(mask).polygon(points, fill=255)
        layer = Image.new("RGBA", source.size)
        layer.paste(painting, mask=mask)
        atlas.paste(layer.resize((512, 512), Image.Resampling.LANCZOS), ((index % 3) * 512, (index // 3) * 512))
    atlas.save(atlas_path, optimize=True)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python stone-court-phoenix-painting.py <reference.png> <atlas.png>")
    build(Path(sys.argv[1]), Path(sys.argv[2]))
