"""Indoor keepers, one 32 x 40 cell each, open eye and blink."""
from pathlib import Path
import sys
from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
COLORS = {
    "grove": "823449 c54e45 f28553", "post": "334664 467387 82b4b1",
    "quarry": "62313c 9c4734 ee8c48", "ruins": "2d506d 368690 73dbbf",
    "refuge": "26555b 528d75 9cc98d", "wetland": "3c4968 4f7b98 64c5be",
    "causeway": "36425a 64647a b99b85", "kilnwood": "643548 ac503d f58339",
    "archive": "393765 655e9d ac97d6", "snowridge": "334669 587caa 9ccfdf",
}


def keeper(name, blink):
    colors = "171827 332537 604050 a26751 e3996b ffc790 fff1c9 f0b757 c0353e " + COLORS[name]
    s = Sprite(32, 40, palette=["#" + c for c in colors.split()])
    r, l, e, poly = s.rect, s.line, s.ellipse, s.polygon
    # Indigo-lined robes, split hem, two grounded boots.
    for x in (11, 17):
        r(x, 26, x + 3, 36, 1)
        r(x - 1, 35, x + 3, 37, 0)
        l(x - 1, 36, x + 1, 36, 3)
    if name in ("grove", "ruins", "wetland", "archive"):
        e(10, 3, 18, 9, 1)
        r(12, 4, 14, 5, 2)
        l(9, 7, 21, 5, 7)
        e(8, 10, 22, 23, 1)
    if name in ("wetland", "causeway"):
        l(26, 8, 23, 36, 1)
        l(27, 8, 24, 36, 3)
        r(25, 7, 28, 10, 7)
    poly([(10, 18), (20, 18), (23, 22), (21, 25), (23, 33), (9, 33), (11, 25), (8, 22)], 9)
    poly([(11, 18), (18, 18), (19, 24), (20, 32), (10, 32), (12, 24)], 10)
    poly([(11, 18), (14, 18), (16, 23), (13, 25), (12, 32), (10, 32), (12, 24)], 11)
    r(13, 16, 18, 20, 4)
    l(12, 18, 16, 22, 6)
    l(19, 18, 13, 24, 6)
    r(11, 24, 20, 26, 1)
    r(12, 24, 19, 24, 3)
    r(16, 25, 17, 26, 7)
    l(16, 27, 15, 32, 9)
    for x, c in ((7, 11), (20, 10)):
        r(x, 20, x + 3, 26, 9)
        r(x, 21, x + 2, 24, c)
        r(x, 25, x + 3, 25, 7)
        r(x + 1, 27, x + 3, 29, 4)
        l(x + 1, 27, x + 2, 27, 5)
    # Face, fringe and folded collar.
    e(9, 7, 21, 18, 4)
    e(10, 7, 19, 17, 5)
    e(9, 6, 21, 12, 1)
    r(9, 10, 10, 15, 1)
    r(20, 10, 21, 15, 1)
    l(11, 10, 15, 7, 2)
    l(10, 13, 14, 10, 1)
    r(11, 15, 12, 15, 4)
    r(18, 15, 19, 15, 4)
    for x in (13, 17):
        r(x - blink, 14 if blink else 13, x, 14, 0)
    l(15, 16, 16, 16, 3)
    if name == "grove":
        r(12, 27, 18, 31, 6)
        r(8, 8, 21, 9, 6)
        for x in (9, 19):
            e(x, 6, x + 3, 9, 8)
            s.px(x + 1, 7, 7)
        e(4, 24, 12, 28, 3)
        l(4, 24, 12, 24, 7)
    elif name == "post":
        r(10, 4, 20, 9, 9)
        l(11, 4, 19, 4, 11)
        r(8, 8, 22, 9, 10)
        r(14, 8, 16, 10, 7)
        r(6, 23, 14, 28, 6)
        l(6, 23, 10, 26, 4)
        l(10, 26, 14, 23, 4)
        r(10, 26, 11, 27, 8)
    elif name == "quarry":
        r(8, 7, 22, 10, 8)
        l(9, 7, 20, 7, 7)
        poly([(10, 15), (15, 17), (21, 15), (19, 20), (15, 22), (11, 20)], 2)
        r(12, 26, 19, 32, 3)
        r(6, 21, 7, 31, 3)
        r(3, 19, 10, 22, 9)
        r(3, 19, 10, 20, 6)
    elif name == "ruins":
        poly([(8, 7), (15, 10), (22, 7), (21, 10), (15, 12), (10, 10)], 7)
        e(14, 8, 16, 11, 11)
        l(21, 11, 21, 18, 6)
        l(6, 17, 6, 33, 7)
        e(3, 13, 9, 19, 11)
        e(4, 14, 8, 18, 9)
        s.px(6, 16, 6)
    elif name == "refuge":
        poly([(8, 8), (13, 4), (20, 5), (22, 9), (12, 10)], 6)
        r(14, 6, 16, 8, 10)
        r(6, 25, 13, 30, 3)
        r(6, 25, 13, 26, 5)
        r(9, 26, 10, 29, 6)
        l(8, 27, 11, 27, 6)
    elif name == "wetland":
        poly([(4, 9), (14, 3), (17, 3), (27, 9)], 3)
        poly([(5, 8), (15, 3), (21, 8)], 7)
        l(5, 9, 26, 9, 5)
        l(22, 10, 22, 17, 7)
        r(19, 15, 24, 21, 8)
        r(20, 16, 23, 20, 7)
        l(21, 17, 21, 19, 6)
    elif name == "causeway":
        e(8, 3, 22, 12, 9)
        e(9, 4, 19, 9, 10)
        r(7, 9, 23, 10, 11)
        r(14, 4, 16, 10, 7)
        poly([(8, 17), (19, 19), (20, 22), (11, 21)], 8)
        l(26, 4, 26, 9, 6)
        r(25, 6, 27, 7, 11)
    elif name == "kilnwood":
        r(9, 6, 21, 10, 3)
        for x in (10, 16):
            r(x, 7, x + 4, 10, 0)
            r(x + 1, 8, x + 3, 9, 7)
            s.px(x + 1, 8, 6)
        r(11, 16, 19, 19, 1)
        r(6, 24, 11, 29, 3)
        r(7, 24, 10, 27, 8)
        r(8, 24, 9, 25, 7)
    elif name == "archive":
        r(9, 9, 21, 10, 10)
        l(19, 10, 24, 3, 6)
        l(20, 7, 22, 3, 11)
        r(11, 23, 20, 29, 3)
        r(11, 23, 19, 27, 6)
        l(15, 23, 15, 28, 7)
        l(12, 25, 13, 25, 3)
        l(17, 25, 18, 25, 3)
    elif name == "snowridge":
        e(7, 3, 23, 11, 10)
        r(8, 8, 22, 10, 6)
        e(17, 2, 21, 5, 6)
        r(8, 17, 22, 20, 11)
        l(10, 19, 20, 19, 6)
        for x, y in ((7, 26), (9, 24), (11, 22), (13, 20)):
            r(x, y, x + 2, y + 2, 7)
            s.px(x, y, 6)
    if name in ("quarry", "causeway", "kilnwood"):
        r(9, 21, 10, 23, 3)
        r(19, 21, 20, 23, 3)
        l(20, 26, 22, 28, 9)
    elif name in ("grove", "archive", "ruins"):
        r(10, 31, 20, 31, 7)
        l(21, 26, 22, 30, 11)
        r(20, 15, 20, 16, 7)
    if name == "post":
        l(17, 29, 20, 30, 7)
        l(10, 12, 10, 15, 6)
        l(20, 12, 20, 15, 6)
    if name == "snowridge":
        r(11, 21, 12, 26, 6)
        r(19, 21, 20, 26, 6)
    s.outline(0)
    return s.composite()


sheet = Image.new("RGBA", (320, 80))
for i, name in enumerate(COLORS):
    for frame in range(2):
        sheet.paste(keeper(name, frame), (i * 32, frame * 40))
sheet.save(ROOT / "card-demo/assets/fudi/interiors/residents.png")
preview = ROOT / ".local/fudi-interiors/art"
preview.mkdir(parents=True, exist_ok=True)
sheet.resize((1600, 400), Image.Resampling.NEAREST).save(preview / "residents.png")
