"""Bake the street foundations from the bottom contours of the eight building sprites."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi"
# Each cell is 176x80, cropped at row 64 of a 160x112 facade plus 8px side gutters.
DOORS = {"grove": (79, 108, 13), "post": (76, 109, 13), "quarry": (78, 107, 18),
         "ruins": (81, 110, 19), "refuge": (80, 108, 15), "wetland": (80, 103, 11),
         "kilnwood": (80, 109, 15), "archive": (80, 108, 19)}


def foundation(name):
    rng = Random(name)
    image = Image.new("RGBA", (176, 144))
    source = Image.open(ROOT / f"fine/buildings/{name}.png").convert("RGBA")
    alpha = source.getchannel("A").resize((160, 112), Image.Resampling.LANCZOS)
    # Keep the overhanging roof clear of the ground. The stilt house only touches at its posts.
    for radius, drop, opacity in ((5, 4, 48), (2, 2, 94), (0, 2, 190)):
        mask = alpha.filter(ImageFilter.MaxFilter(2 * radius + 1))
        layer = Image.new("RGBA", image.size, (21, 17, 29, 0))
        layer.paste((21, 17, 29, opacity), (8, drop, 168, 112 + drop), mask)
        if radius:
            layer = layer.filter(ImageFilter.GaussianBlur(radius / 2))
        image.alpha_composite(layer)
    pen = ImageDraw.Draw(image)
    cx, sill, half = DOORS[name]
    cx += 8

    def stone(x, y, w, h, value, opacity):
        # Chipped upper face, narrow sunlit lip and dark contact edge.
        def color(d):
            return (value + d, value + d - 4, value + d - 12, opacity)
        pen.polygon([(x-1, y+1), (x+w, y+1), (x+w, y+h), (x+w-2, y+h+1),
                     (x+1, y+h+1), (x-1, y+h)], color(-67))
        pen.polygon([(x, y+1), (x+1, y), (x+w-2, y), (x+w-1, y+1),
                     (x+w-1, y+h-2), (x+w-3, y+h-1), (x, y+h-1)], color(0))
        pen.line((x+1, y, x+w-3, y), color(25))
        pen.line((x+w-4, y+h-1, x+w-2, y+h-2), color(-18))

    # A solid sill opens into progressively worn, uneven stones in the street.
    stone(cx-half, sill, half*2, 4, 124, 245)
    for row, opacity in enumerate([234, 203, 155, 100]):
        x = cx - half + rng.randint(-4, 2)
        y = sill + 5 + row * 6
        while x < cx + half - 4:
            w = min(rng.randint(8, 16), cx + half + rng.randint(0, 5) - x)
            if row < 3 or rng.random() > 0.15:
                stone(x, y + rng.randint(0, row), w, 5, rng.randint(112, 146), opacity)
                if w > 10:
                    pen.line((x+2, y+3, x+5, y+3), (194, 183, 154, opacity // 2))
            x += w + 1

    for side in [-1, 1]:
        for n in range(3):
            x = cx + side * (half + rng.randint(6, 13))
            y = sill + 9 + n * 6
            stone(x-2, y, rng.randint(4, 6), 3, rng.randint(95, 129), 152 - 32 * n)
        for n in range(5):
            x = cx + side * (half + 5 + n * 11) + rng.randint(-2, 2)
            bottom = max(y for y in range(112) if alpha.getpixel((x-8, y)) >= 125)
            y = max(84, bottom) + rng.randint(1, 4)
            stone(x-3, y, rng.randint(5, 9), 3, rng.randint(89, 131), 205)
            if n % 2 == 0:
                for dx in [-3, 0, 3]:
                    h = rng.randint(4, 7)
                    pen.line((x, y+3, x+dx, y-h), "#28392e", width=2)
                    pen.line((x, y, x+dx, y-h), "#526f42")
                    pen.point((x+dx, y-h), "#a2b55d")
            pen.line((x+4, y+4, x+7, y+4), (52, 47, 48, 162))
            pen.line((x+4, y+3, x+6, y+3), (161, 152, 126, 178))
    return image.crop((0, 64, 176, 144))


if __name__ == "__main__":
    atlas = Image.new("RGBA", (176 * len(DOORS), 80))
    for index, name in enumerate(DOORS):
        atlas.paste(foundation(name), (index * 176, 0))
    atlas.save(ROOT / "terrain/footings.png", optimize=True)
