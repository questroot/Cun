"""Six regional beasts, 28 common poses followed by 6 recovery frames."""
from pathlib import Path

from PIL import Image

import grove_beasts
import ridge_beasts
import tide_beasts

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/ecology"

if __name__ == "__main__":
    sheet = Image.new("RGBA", (64 * 34, 52 * 6))
    for pair, art in enumerate((grove_beasts, tide_beasts, ridge_beasts)):
        for row in range(2):
            for frame in range(34):
                cell = art.draw(row, frame)
                assert cell.size == (64, 52)
                x, y, right, bottom = cell.getbbox()
                assert x > 0 and y > 0 and right < 64 and bottom < 52
                sheet.paste(cell, (64 * frame, 52 * (pair * 2 + row)))
    sheet.save(OUT / "beasts.png", optimize=True)
