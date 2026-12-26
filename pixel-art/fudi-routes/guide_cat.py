"""Amber, the lantern keeper's cat. All poses use the same foot and 12-colour ramp."""
from pathlib import Path
import sys
from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "card-demo/assets/fudi/routes"
PALETTE = ["#291929", "#6c3431", "#ae4630", "#e87432", "#ffa843", "#ffd785",
           "#e4ae88", "#fff5d5", "#c14139", "#154751", "#36c4bd", "#ffe451"]


def cat(row, i):
    s = Sprite(32, 26, palette=PALETTE)
    idle, back = row == 0, row == 2
    bob = [0, 0, -1, -1, 0, 0][i] if idle else [0, -1, -2, -1, 0, 1][i]
    swing = [0, 1, 2, 1, 0, -1][i]
    x, y = (16 if idle or back else 21), (10 if idle else 12) + bob
    # Block out the tail, hindquarters and paws before cutting the facial markings.
    if back:
        y -= 2
    else:
        for n, (u, v) in enumerate([(11, 20), (8, 20), (6, 19), (5, 16), (5, 13), (4, 11)]):
            u += (max(0, swing) if n >= 3 else 0)
            v += bob if not idle else 0
            s.ellipse(u-2, v-2, u+1, v+1, (2, 3, 4, 2, 4, 7)[n])
    s.ellipse(9, 12+bob, 22 if idle or back else 24, 22+bob, 3)
    s.ellipse(10, 12+bob, 20, 20+bob, 4)
    s.ellipse(13, 14+bob, 20, 21+bob, 7)
    for leg in range(4):
        phase = (i + (0, 3, 3, 0)[leg]) % 6
        reach = [3, 2, 0, -3, -1, 2][phase]
        px = [11, 20, 14, 17][leg] if idle else [11, 14, 20, 23][leg]
        py = 23 if idle else 23 - [1, 0, 0, 1, 3, 2][phase]
        if back:
            px, py = (12, 18)[leg % 2], py - (4 if leg < 2 else 0)
        start = px
        if not idle and not back:
            px += reach
        for dx in (0, 1):
            s.line(start+dx, 18+bob, px+dx, py, 2 if leg < 2 else 4)
        s.rect(px, py-1, px+1, py, 6 if leg < 2 else 7)
    for side in (-1, 1):
        edge = x + 6*side
        s.polygon([(edge, y-6), (edge, y), (x+side, y-3)], 3)
        s.line(edge, y-6, x+2*side, y-2, 5)
        s.line(edge-side, y-4, edge-side, y-1, 8)
    s.ellipse(x-7, y-4, x+7, y+5, 4)
    s.ellipse(x-5, y-4, x+4, y-1, 5)
    for dx in (-3, 0, 3):
        s.line(x+dx, y-4, x+dx, y-(1 if dx == 0 else 3), 2)
    if not back:
        mid = x if idle else x+2
        s.ellipse(mid-5, y+1, min(mid+5, x+7), y+5, 7)
        for side in (-1, 1):
            eye = mid+3*side
            s.rect(eye-1, y+1 if idle and i == 4 else y-1, eye, y+1, 0)
            if not (idle and i == 4):
                s.px(eye-1, y-1, 7)
            s.line(x+side*5, y+2, x+side*7, y+1, 1)
            s.px(x+side*5, y, 8)
        s.px(mid, y+2, 1)
    s.line(x-4, y+5, x+4, y+5, 9)
    s.line(x-3, y+6, x+3, y+6, 10)
    if back:
        s.ellipse(11, y+7, 20, y+13, 3)
        for j in range(8):
            tx = 16 + round((swing+2)*j/4)
            s.ellipse(tx-1, 19-j, tx+1, 21-j, (2,3,3,4,2,4,7,7)[j])
    else:
        s.rect(x-1, y+7, x+1, y+9, 1)
        s.rect(x-1, y+7, x, y+8, 11)
        s.px(x-1, y+7, 7)
    s.outline(0)
    return s.composite()


if __name__ == "__main__":
    art = Image.new("RGBA", (32*6, 26*3))
    for row in range(3):
        for i in range(6):
            art.paste(cat(row, i), (32*i, 26*row))
    art.save(OUT / "guide-cat.png")
    preview = ROOT / ".local/terraces"
    preview.mkdir(exist_ok=True, parents=True)
    art.resize((1152, 468), Image.Resampling.NEAREST).save(preview / "cat.png")
