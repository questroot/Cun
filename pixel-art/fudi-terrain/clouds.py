"""Rebuild two seamless cloud banks at two screen pixels per texel."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUTPUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain/rain-clouds.png"
W, H = 640, 38
INK = ["#09132b", "#141f3f", "#223355", "#384b70", "#586688", "#7890ac"]
FAR = [(0, 10, 44), (72, 3, 32), (146, -3, 40), (227, 8, 54),
       (307, 6, 43), (394, -5, 53), (469, 6, 32), (551, 12, 48)]
NEAR = [(18, -6, 47), (108, 8, 43), (201, 3, 33), (270, -4, 44),
        (350, 1, 39), (414, 5, 40), (511, -5, 49), (588, 7, 52)]


def bank(groups, seed, tint):
    rng = Random(seed)
    strip = Image.new("RGBA", (W * 3, H))
    pen = ImageDraw.Draw(strip)

    def puff(x, y, w, h):
        # Paint from the lit lower lip to the dark crown, wrapping both ends.
        for layer, dx, dy in ((3, 0, 0), (2, 0, -1), (1, -2, -2), (0, -3, -5), (-1, -5, -8)):
            for wrap in (0, W, W*2):
                pen.ellipse((x-w+dx+wrap, y-h+dy, x+w+dx+wrap, y+h+dy), INK[tint+layer])

    for x, y, w in groups:
        puff(x, y-2, w, int(w*.45))
        for side in (-1, 1):
            span = rng.randint(13, 28)
            puff(x + side*(w-7), y + rng.randint(-6, 8), span, span//2)
        for _ in range(4):
            span = rng.randint(7, 18)
            puff(x + rng.randint(-w, w), y + rng.randint(-8, 11), span, int(span*.65))
        for shift, pad in [(-11, 3), (9, 1)]:
            span = rng.randint(8, 15)
            puff(x+shift, y+w//2-span//2-pad, span, int(span*.64))
    for x, y, w in groups:
        ray = x + rng.randint(-w, w)
        drop = y+w//2 + rng.randint(0, 2)
        for wrap in (0, W, W*2):
            pen.line((ray-4+wrap, drop, ray+13+wrap, drop), INK[tint+2])
            pen.line((ray+2+wrap, drop+1, ray+7+wrap, drop+1), INK[tint+1])
    return strip.crop((W, 0, W*2, H))


if __name__ == "__main__":
    image = Image.new("RGBA", (W, H*2))
    image.paste(bank(FAR, 360, 2))
    image.paste(bank(NEAR, 918, 1), (0, H))
    image.save(OUTPUT, optimize=True)
