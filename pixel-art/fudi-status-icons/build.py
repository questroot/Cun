"""Small, opaque outlined marks for the player HUD and enemy health bars."""
from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
ink = "#181529"
sheet = Image.new("RGBA", (144, 24))


def stamp(sprite, column):
    sprite.outline(ink, diagonals=True)
    sheet.paste(sprite.composite(), (column * 24, 0))


# Flame
s = Sprite(24, 24)
s.polygon([(3, 15), (5, 7), (8, 11), (12, 5), (11, 2), (16, 6), (17, 11),
           (19, 8), (20, 15), (18, 19), (14, 21), (9, 21), (5, 19)], "#bc3435")
s.polygon([(5, 15), (6, 10), (8, 13), (13, 5), (16, 13), (18, 11),
           (18, 16), (15, 19), (10, 20), (7, 18)], "#ff702d")
s.polygon([(8, 17), (9, 14), (10, 15), (13, 9), (15, 16), (16, 15),
           (15, 19), (10, 20)], "#ffbe45")
s.polygon([(10, 18), (13, 14), (14, 18), (12, 20)], "#fffa9a")
s.line(5, 8, 6, 11, "#ff9445")
s.line(13, 5, 11, 8, "#ffab43")
s.rect(7, 4, 8, 5, "#ff9c42")
stamp(s, 0)

# Venom
s = Sprite(24, 24)
s.ellipse(3, 3, 20, 17, "#137558")
s.rect(7, 14, 16, 20, "#137558")
s.ellipse(4, 3, 19, 16, "#62db64")
s.rect(8, 14, 15, 19, "#62db64")
s.ellipse(5, 4, 16, 12, "#baf65f")
s.rect(8, 5, 12, 6, "#f2ffa1")
for x in (6, 13):
    s.ellipse(x, 9, x + 4, 13, ink)
s.line(6, 8, 10, 10, "#baf65f")
s.line(17, 8, 13, 10, "#62db64")
s.line(6, 14, 9, 14, "#baf65f")
for x in (10, 13):
    s.line(x, 18, x, 20, ink)
s.rect(11, 14, 12, 15, ink)
stamp(s, 1)

# Ice crystal
s = Sprite(24, 24)
for i in range(4):
    s.rect(11, 2, 12, 11, "#74eaff")
    s.line(7, 4, 10, 7, "#47bbff")
    s.line(8, 4, 11, 7, "#74eaff")
    s.line(16, 4, 13, 7, "#47bbff")
    s.line(15, 4, 12, 7, "#74eaff")
    s.line(11, 3, 11, 9, "#eeffff")
    s.frames[0].cels["main"] = s.composite().transpose(Image.Transpose.ROTATE_90)
s.polygon([(7, 11), (11, 7), (12, 7), (16, 11), (16, 12), (12, 16), (11, 16), (7, 12)], "#2196ef")
s.polygon([(8, 11), (11, 8), (15, 11), (12, 15)], "#68e7ff")
s.rect(10, 10, 13, 13, "#f4ffff")
stamp(s, 2)

# Daze
s = Sprite(24, 24)
s.ellipse(2, 9, 21, 18, "#9255da", False)
s.ellipse(2, 8, 21, 17, "#db93ff", False)
for x, y, r in ((9, 9, 6), (18, 15, 3), (6, 18, 2)):
    s.polygon([(x - r, y), (x - 1, y - 2), (x, y - r), (x + 2, y - 1),
               (x + r, y), (x + 1, y + 2), (x, y + r), (x - 2, y + 1)], "#dd90ff")
    s.line(x, y - r // 2, x, y + r // 2, "#fff6fe")
    s.line(x - r // 2, y, x + r // 2, y, "#fff6fe")
s.line(10, 16, 14, 16, "#bb60f7")
s.line(18, 6, 21, 9, "#e498ff")
s.rect(15, 4, 16, 5, "#e498ff")
stamp(s, 3)

# Slow
s = Sprite(24, 24)
for top in (4, 12):
    s.polygon([(4, top), (11, top + 4), (19, top), (19, top + 4),
               (11, top + 9), (4, top + 4)], "#4066b9")
    for i in range(3):
        color = "#b5cfff" if i == 0 else "#7793ff"
        s.line(4, top + i, 11, top + 4 + i, color)
        s.line(12, top + 4 + i, 19, top + i, color)
stamp(s, 4)

# Shock
s = Sprite(24, 24)
s.polygon([(11, 2), (19, 2), (13, 9), (20, 9), (6, 21), (10, 13), (4, 13)], "#ef9327")
s.polygon([(11, 2), (17, 2), (11, 10), (17, 10), (9, 17), (12, 12), (5, 12)], "#ffe943")
s.line(11, 3, 6, 11, "#ffffd8")
s.line(11, 3, 14, 3, "#ffffd8")
s.line(14, 11, 11, 14, "#ffffd8")
stamp(s, 5)

sheet.save(ROOT / "card-demo/assets/fudi/status-icons.png")
