"""Four mineral outcrops and their chips, plus the lumber marks and splinters."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ROCK = ["#201d31", "#383246", "#59536a", "#858392", "#c6bcaf"]
GEMS = [
    ["#26334c", "#325882", "#588fc7", "#98d2f5", "#fff8dd"],
    ["#462351", "#7f3ba4", "#bd61e3", "#f7a8ff", "#fff3df"],
    ["#183e4c", "#166e79", "#1db0b2", "#69efee", "#e9fff1"],
    ["#28275c", "#5248a3", "#8e7ff6", "#c4bfff", "#f9f5ff"],
]


def stone(s, x, y, r, h, c):
    a, b, d = (x-r, y-h//2), (x-r//3, y-h), (x+r//2, y-h+1)
    e, f, g = (x+r, y-3), (x+r//2, y), (x-r+2, y-1)
    s.polygon([a, b, d, e, f, g], c[1])
    m = (x+1, y-h//2)
    s.polygon([a, b, d, m, g], c[2])
    s.polygon([a, b, d, m], c[3])
    s.polygon([a, b, (x+1, b[1]), (a[0]+2, a[1])], c[4])
    s.polygon([a, b, d, e, f, g], ROCK[0], fill=False)
    s.line(x-r+2, y-h//2-1, x-r//3, y-h+1, c[4])


def blade(s, x, y, dx, h, r, c):
    a, b = (x+dx, y-h), (x+dx-r, y-h+r+1)
    d, e, f = (x+dx+r, b[1]-1), (x+r-1, y-1), (x-r+1, y)
    m = (a[0]-1, b[1]+1)
    s.polygon([a, b, f, e, d], c[1])
    s.polygon([a, b, f, (x+1, y-3), m], c[3])
    s.polygon([a, d, m], c[2])
    s.polygon([b, m, (x+1, y-3), f], c[2])
    s.line(*m, x+1, y-3, c[3])
    s.line(*b, *m, c[4])
    if h > 14:
        s.line(b[0]+2, b[1]+1, b[0]+1, b[1]+4, c[3])
        s.line(b[0]+1, b[1]+1, b[0]+1, b[1]+2, c[4])
        s.polygon([d, (x+r-1, y-3), (x+1, y-1)], c[0])
    s.polygon([a, b, f, e, d], ROCK[0], fill=False)
    s.line(a[0]-1, a[1]+2, b[0]+1, b[1], c[4])
    s.px(d[0]-1, d[1]+1, c[3])


def outcrop(row, cracked):
    c = GEMS[row]
    s = Sprite(40, 40, palette=ROCK+c)
    stone(s, 17, 32, 13, 16, ROCK)
    if row == 0:
        stone(s, 18, 27, 10, 16, c)
        s.line(14, 16, 17, 13, c[4])
        s.line(20, 17, 23, 14, c[2])
        s.line(21, 17, 24, 14, c[3])
        stone(s, 28, 31, 8, 13, ROCK)
        stone(s, 12, 31, 9, 12, ROCK)
        for x, y in [(20, 24), (27, 24), (13, 27), (20, 29)]:
            stone(s, x, y, 4, 6, c)
    elif row == 1:
        blade(s, 25, 30, 7, 16, 4, c)
        blade(s, 15, 29, -7, 12, 4, c)
        blade(s, 18, 31, 3, 27, 6, c)
        blade(s, 24, 32, 1, 13, 4, c)
    elif row == 2:
        stone(s, 22, 31, 13, 17, ROCK)
        for x, y, dx, h in [(12, 27, -4, 12), (18, 21, -1, 10), (26, 23, 3, 11),
                            (29, 31, 5, 12), (20, 28, 3, 12), (15, 31, -2, 9)]:
            blade(s, x, y, dx, h, 3, c)
    else:
        stone(s, 20, 32, 13, 20, c)
        s.polygon([(20, 7), (29, 18), (20, 29), (11, 18)], c[0])
        s.polygon([(20, 9), (27, 18), (20, 26), (13, 18)], c[2])
        s.polygon([(20, 9), (20, 26), (13, 18)], c[3])
        s.polygon([(15, 18), (20, 11), (20, 19)], c[4])
        s.polygon([(20, 19), (27, 18), (20, 26)], c[1])
        s.line(22, 15, 23, 16, c[3])
        s.polygon([(20, 15), (22, 18), (20, 21), (18, 18)], c[4])
    for x, y, r, h in [(9, 34, 5, 7), (17, 36, 6, 6), (29, 34, 7, 8), (34, 32, 4, 6)]:
        stone(s, x, y, r, h, ROCK)
    stone(s, 24, 35, 4, 6, c)
    if cracked:
        path = [(20, 12), (17, 18), (22, 21), (19, 26), (21, 30), (18, 35)]
        for a, b in zip(path, path[1:]):
            s.line(a[0]+1, a[1], b[0]+1, b[1], c[4], only="opaque")
            s.line(*a, *b, ROCK[0], only="opaque")
        s.line(19, 26, 10, 24, ROCK[0], only="opaque")
        s.line(21, 21, 29, 19, ROCK[0], only="opaque")
    return s.composite()


def lumber(sheet):
    ink, dark, bark, wood, light, tie, red, gold = colors = [
        "#271c2b", "#583133", "#ab5436", "#ef9b4b", "#ffdf8d",
        "#9f2938", "#f34b39", "#ffd341"]
    for i in range(4):
        s = Sprite(8, 8, palette=colors)
        s.polygon([(0, 2), (5, 1), (7, 3), (2, 6), (0, 5)], ink)
        s.polygon([(1, 3), (5, 2), (6, 3), (2, 5)], bark if i % 2 else wood)
        s.line(1, 3, 5, 2, wood if i % 2 else light)
        s.line(2, 5, 4, 4, dark if i % 2 else bark)
        sheet.paste(s.composite().transpose(Image.Transpose.ROTATE_90) if i > 1 else s.composite(), (88, i * 8))
    for cut in range(2):
        s = Sprite(16, 10, palette=colors)
        if cut:
            s.polygon([(1, 2), (13, 4), (11, 6), (2, 8)], ink)
            s.polygon([(2, 3), (11, 5), (2, 7)], wood)
            s.line(2, 6, 9, 5, light)
            s.line(7, 4, 8, 1, dark)
            s.line(10, 5, 13, 8, ink)
        else:
            s.polygon([(2, 1), (12, 2), (14, 6), (10, 4), (2, 5)], ink)
            s.polygon([(3, 2), (11, 2), (13, 4), (3, 4)], tie)
            s.line(3, 2, 9, 3, red)
            s.polygon([(9, 3), (13, 3), (15, 8), (12, 7), (10, 9)], tie)
            s.line(11, 4, 13, 6, red)
            s.line(11, 4, 11, 7, red)
            s.line(10, 3, 11, 3, gold)
            s.line(10, 4, 11, 4, gold)
        sheet.paste(s.composite(), (88, 32 + cut * 10))


if __name__ == "__main__":
    sheet = Image.new("RGBA", (104, 160))
    for row, colors in enumerate(GEMS):
        for stage in range(2):
            model = outcrop(row, stage)
            assert len(model.getcolors()) <= 11
            sheet.paste(model, (stage*40, row*40))
        for i in range(4):
            chip = Sprite(8, 8, palette=ROCK+colors)
            stone(chip, 3, 6, 3 if i < 2 else 2, 5 if i % 2 == 0 else 4, ROCK if i == 1 else colors)
            sheet.paste(chip.composite(), (80, row*40+i*8))
    lumber(sheet)
    sheet.save(ROOT / "card-demo/assets/fudi/minerals.png")
    preview = ROOT / ".local/minerals"
    preview.mkdir(parents=True, exist_ok=True)
    sheet.resize((728, 1120), Image.Resampling.NEAREST).save(preview / "models.png")
