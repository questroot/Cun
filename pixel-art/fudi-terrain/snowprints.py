"""Two offset boots, eight headings. Draw the cool indentation and raised snow rim."""
from math import cos, pi, sin
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain/snowprints.png"
TILE = 16
# Toe points east. The heel and front pad leave two separate impressions.
SOLE = ("....xx..", "xx.xxxxx", "xx.xxxxx", "xx.xxxxx", "...xxxx.")
sheet = Image.new("RGBA", (8 * TILE, 2 * TILE))
for foot in range(2):
    for heading in range(8):
        angle = heading * pi / 4 + (foot - .5) * .19
        c, s = cos(angle), sin(angle)
        pad = set()
        for y in range(TILE):
            for x in range(TILE):
                u, v = x - 7.5, (y - 7.5) / .82
                i = round(c * u + s * v + 3.5)
                j = round(c * v - s * u + 2)
                if 0 <= i < 8 and 0 <= j < 5 and SOLE[j if foot else 4-j][i] == "x":
                    pad.add((x, y))
        for x, y in pad:
            p = (heading*TILE+x, foot*TILE+y)
            top = (x, y-1) not in pad
            sheet.putpixel(p, (40, 58, 84, 229) if top else (64, 93, 122, 183))
            if (x, y+1) not in pad:
                sheet.putpixel((p[0], p[1]+1), (222, 247, 255, 229))
            if top and (x, y-2) not in pad:
                sheet.putpixel((p[0], p[1]-1), (177, 211, 232, 196))
sheet.save(OUT)
