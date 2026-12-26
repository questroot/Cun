"""Render and paint the back flames used by Fudi. Requires Pillow and Game Workshop."""
import json
import math
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT.parent / "game-workshop/tools/game-workshop/cli.cjs"
WORK = ROOT / ".local/backfire"
OPTIONS = {
    "frameCount": 15, "frameMs": 200, "seed": 38, "light": 0,
    "params": {"height": 40, "embers": 0, "sparkcount": 0},
}
RAMP = ["#83203b", "#c7332a", "#f0521a", "#ff8924", "#ffc244", "#ffe57c", "#fff6bc"]
CELL = 64
FRAMES = 15
STEPS = 5


def render():
    with TemporaryDirectory(dir=WORK) as out:
        subprocess.run(["node", str(CLI), "render", "fire/brazier", "--out", out,
                        "--options", json.dumps(OPTIONS)], check=True)
        data = json.loads((Path(out) / "sheet.json").read_text())
        source = Image.open(Path(out) / "sheet.png").convert("RGBA")
        anchor = data["meta"]["gameWorkshop"]["anchor"]
        for frame in data["frames"]:
            x = frame["frame"]["x"] + anchor["x"]
            y = frame["frame"]["y"] + anchor["y"]
            # Above the iron bowl. Drop smoke, preserve the flame's opaque bands.
            pixels = source.crop((x - 14, y - 73, x + 14, y - 30))
            heat = Image.new("L", pixels.size)
            heat.putdata([1 + min(5, g // 44) if r > 120 and a == 255 else 0
                          for r, g, b, a in pixels.get_flattened_data()])
            yield heat


def plume(source, frame, width, height, power):
    # Two laterally drifting curls and a hotter strand that rises through them.
    field = Image.new("L", (CELL, CELL))
    for side in (-1, 1, 0):
        w = round(width * (0.50 if side else 0.84))
        h = round(height * (0.70 if side else 1.0))
        strand = source[(frame + side * 4) % FRAMES].resize((w, h), Image.Resampling.BOX)
        for y in range(h):
            t = (h - y) / h
            curl = math.sin(math.tau * (frame / FRAMES - t + side * 0.24))
            left = 32 - w // 2 + round(width * (side * (0.17 + 0.13 * t) + 0.085 * t * curl))
            for x in range(w):
                heat = strand.getpixel((x, y))
                if not heat:
                    continue
                px = left + x
                rise = round(2 * ((px - 32) / (width * 0.4)) ** 2)
                py = 59 - h + y - rise
                field.putpixel((px, py), max(heat, field.getpixel((px, py))))
    # Join the lower tongues at a tapered, incandescent root.
    brush = ImageDraw.Draw(field)
    for level, half in [(3, 0.33), (5, 0.20), (6, 0.09)]:
        r = round(width * half)
        h = round(height * half)
        brush.polygon([(32 - r, 57), (31 - r // 2, 55 - h // 2), (32, 56 - h),
                       (32 + r // 2, 55 - h // 3), (32 + r, 58), (32, 61)], fill=level)
    edges = field.filter(ImageFilter.MaxFilter(3))
    behind = Image.new("RGBA", field.size)
    front = Image.new("RGBA", field.size)
    paint = ImageDraw.Draw(behind)
    for y in range(CELL):
        for x in range(CELL):
            heat = field.getpixel((x, y))
            if heat:
                paint.point((x, y), RAMP[heat + int(power > 0.7 and heat < 5)])
            elif edges.getpixel((x, y)) >= 2 and y > 60 - height * 0.8:
                paint.point((x, y), RAMP[1])
    # Detached sparks arc off the plume and cross the rim of the character.
    for i in range(4 + round(power * 6)):
        age = (frame / FRAMES + i * 0.38) % 1
        side = 1 if i % 2 else -1
        x = round(32 + width * (side * (0.22 + 0.27 * age) + math.sin(i + age * 4) * 0.06))
        y = 57 - round(height * (0.11 + 0.91 * age))
        p = ImageDraw.Draw(front if i % 3 == 0 else behind)
        p.line((x, y, x, y - int(age < 0.5)), RAMP[5 if age < 0.65 else 3])
    return behind, front


if __name__ == "__main__":
    WORK.mkdir(parents=True, exist_ok=True)
    source = list(render())
    sheet = Image.new("RGBA", (FRAMES * CELL, 3 * STEPS * 2 * CELL))
    preview = Image.new("RGBA", (5 * CELL, 3 * CELL), "#243341")
    for size, (width, height) in enumerate([(20, 23), (29, 35), (43, 53)]):
        for step in range(STEPS):
            power = step / (STEPS - 1)
            w, h = round(width * (0.69 + 0.31 * power)), round(height * (0.67 + 0.33 * power))
            for frame in range(FRAMES):
                for layer, im in enumerate(plume(source, frame, w, h, power)):
                    row = (size * STEPS + step) * 2 + layer
                    sheet.paste(im, (frame * CELL, row * CELL))
                    if frame == 5:
                        preview.alpha_composite(im, (step * CELL, size * CELL))
    sheet.save(ROOT / "card-demo/assets/fudi/backfire.png")
    preview.resize((960, 576), Image.Resampling.NEAREST).save(WORK / "flames.png")
