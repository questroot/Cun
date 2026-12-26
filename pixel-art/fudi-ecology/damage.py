"""7×9 combat numerals. The last column is the player's minus sign."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/ecology"
GLYPHS = (
    (62, 127, 99, 99, 99, 99, 99, 127, 62),
    (12, 28, 60, 12, 12, 12, 12, 63, 63),
    (62, 127, 99, 3, 14, 56, 96, 127, 127),
    (126, 127, 3, 3, 30, 3, 3, 127, 126),
    (6, 14, 22, 38, 102, 127, 127, 6, 6),
    (127, 127, 96, 126, 127, 3, 99, 127, 62),
    (30, 62, 96, 126, 127, 99, 99, 127, 62),
    (127, 127, 3, 6, 12, 24, 24, 24, 24),
    (62, 127, 99, 99, 62, 99, 99, 127, 62),
    (62, 127, 99, 99, 127, 63, 3, 62, 60),
    (0, 0, 0, 62, 62, 0, 0, 0, 0),
)
RAMPS = (
    ("#ffffff", "#fff7d3", "#eac597"),
    ("#fffac0", "#ffda4f", "#ff902b"),
    ("#ffefb0", "#ff9954", "#f65b35"),
    ("#ffccb4", "#ff746a", "#ff3d4f"),
)

if __name__ == "__main__":
    atlas = Image.new("RGBA", (11 * 11, 13 * 4))
    for col, glyph in enumerate(GLYPHS):
        mask = Image.new("L", (11, 13))
        for y, bits in enumerate(glyph):
            for x in range(7):
                if bits & (64 >> x):
                    mask.putpixel((x + 1 + int(y < 3), y + 1), 255)
        border = mask.filter(ImageFilter.MaxFilter(3))
        for row, (top, mid, low) in enumerate(RAMPS):
            cell = Image.new("RGBA", mask.size)
            for dy in (1, 0):
                cell.paste("#180f21", (0, dy), border)
            fill = Image.new("RGB", mask.size, mid)
            pen = ImageDraw.Draw(fill)
            pen.rectangle((0, 0, 10, 3), fill=top)
            pen.rectangle((0, 8, 10, 10), fill=low)
            cell.paste(fill, (0, 0), mask)
            atlas.paste(cell, (11 * col, 13 * row))
    atlas.save(OUT / "damage.png")
