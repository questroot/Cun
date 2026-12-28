"""Cun: carve a turquoise merchant from the local artisan sprite."""
from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "card-demo/assets/fudi"
source = Image.open(ART / "passers.png").crop((64, 64, 128, 128)).convert("RGBA")
s = Sprite(64, 64)
ink, plum, leather, tan, peach, cream = "#24192b", "#493046", "#834535", "#bf7251", "#efa671", "#ffdb9c"
deep, teal, jade, mint, ice = "#17344c", "#145664", "#169587", "#63dec0", "#dbfff5"
gold, honey = "#efaa48", "#ffeb91"

for y in range(60):
    for x in range(64):
        r, g, b, a = source.getpixel((x, y))
        if a < 124:
            continue
        shade = (r + 2 * g + b) // 4
        cloth = ((22 <= y < 35 and 27 <= x < 38 and y + x > 54)
                 or (40 <= y < 51 and 22 <= x < 41))
        if cloth:
            color = (ink, deep, teal, jade, mint)[sum(shade > k for k in (33, 51, 78, 114))]
        else:
            color = (ink, plum, leather, tan, peach, cream)[sum(shade > k for k in (39, 65, 102, 143, 193))]
        s.px(x, y, color)

# Hairpin and a jade clasp over dark hair.
s.line(17, 8, 24, 12, gold)
s.line(18, 8, 21, 9, honey)
s.polygon([(21, 11), (22, 8), (25, 7), (24, 11)], jade)
s.line(22, 10, 24, 8, mint)
s.line(25, 9, 26, 11, gold)
s.line(20, 14, 20, 19, gold)
s.rect(19, 18, 20, 20, jade)
s.line(19, 18, 20, 18, mint)
s.line(22, 7, 23, 7, honey)
s.line(26, 12, 31, 9, gold)
s.line(31, 9, 35, 9, honey)
s.rect(28, 10, 30, 12, teal)
s.px(29, 10, ice)
s.px(30, 11, mint)
s.rect(34, 9, 35, 10, jade)
s.px(34, 9, mint)
s.line(29, 14, 31, 14, plum)
s.line(30, 15, 30, 16, ink)
s.line(34, 14, 34, 15, ink)
s.line(32, 18, 33, 18, leather)
s.line(30, 17, 31, 17, cream)
s.px(27, 17, gold)

# Leather straps, apron, brass fittings and a loop of jeweller's tools.
s.line(25, 22, 30, 29, leather)
s.line(26, 22, 31, 29, tan)
s.line(35, 23, 34, 28, leather)
s.line(29, 28, 35, 28, gold)
s.line(30, 29, 35, 29, deep)
s.line(29, 31, 26, 34, mint)
s.line(33, 31, 35, 33, teal)
s.px(34, 32, gold)
s.line(24, 29, 23, 31, cream)
s.rect(29, 35, 35, 37, leather)
s.rect(31, 35, 33, 37, gold)
s.px(32, 36, teal)
s.line(36, 36, 37, 41, gold)
s.line(37, 40, 39, 43, tan)
s.rect(24, 40, 29, 46, leather)
s.line(24, 41, 29, 41, gold)
s.line(25, 39, 26, 42, peach)
s.line(27, 39, 27, 42, gold)
s.line(28, 42, 29, 39, cream)
s.rect(24, 43, 29, 43, plum)
s.rect(25, 44, 28, 45, tan)
s.px(26, 44, gold)
s.line(24, 49, 38, 49, gold)
s.line(30, 50, 37, 50, tan)
s.line(31, 40, 29, 47, jade)
s.line(25, 47, 28, 47, mint)
s.line(27, 48, 30, 48, jade)
s.line(22, 57, 24, 57, gold)
s.line(36, 57, 38, 57, tan)
s.rect(21, 59, 25, 59, plum)
s.line(35, 59, 40, 59, plum)
s.line(35, 44, 33, 47, teal)

# Hold a cut stone up to the light in a jeweller's brass mount.
s.line(41, 27, 43, 24, leather)
s.line(42, 27, 44, 24, gold)
s.line(41, 25, 46, 25, honey)
s.rect(40, 16, 47, 24, None)
for j, row in enumerate([
    "  mmiiiim  ",
    " mjimmjmjm ",
    "mijttjjtjjm",
    "tmmiiimmtjt",
    " ttjmmjjtt ",
    "  ttjmjtt  ",
    "   dtjtd   ",
    "    dtd    ",
    "     d     ",
]):
    for i, c in enumerate(row):
        if c != " ":
            s.px(39 + i, 16 + j, {"d": deep, "t": teal, "j": jade, "m": mint, "i": ice}[c])
s.outline(ink)
s.line(45, 15, 46, 15, mint)
s.line(44, 17, 44, 18, ice)
s.px(41, 19, ice)
s.px(48, 18, ice)
s.save_png(ART / "jeweler.png")
