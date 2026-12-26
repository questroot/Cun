"""Jade and brass bezel for the 234 x 156 exploration chart."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

out = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain"
w, h = 254, 196
ink, jade, gold, light = "#0a1c23", "#3a7771", "#c59854", "#ffe2a1"
im = Image.new("RGBA", (w, h))
d = ImageDraw.Draw(im)
for margin, color in enumerate([ink, "#59432e", gold, "#6c5a3b", ink, "#193738"]):
    m = margin
    d.rounded_rectangle((m, m, w-1-m, h-1-m), radius=10-m, fill=color)
# A tiny mountain landscape between the compass and the progress inlay.
d.ellipse((136, 10, 147, 21), "#855d3e")
d.ellipse((137, 10, 146, 19), "#bb9056")
for y, x in [(13, 114), (16, 130), (21, 71)]:
    d.line((x, y, x+24, y), "#657055")
for top, color in [
    ([(61, 19), (94, 12), (108, 15), (116, 12), (123, 18), (135, 15), (139, 17),
      (154, 9), (166, 14), (191, 18)], "#315855"),
    ([(65, 20), (94, 19), (108, 15), (123, 23), (143, 18), (151, 20), (164, 12),
      (181, 17), (190, 18)], "#244745"),
    ([(14, 21), (76, 10), (100, 20), (112, 21), (125, 24), (148, 22),
      (183, 14), (242, 19)], "#152f31")
]:
    d.polygon([(5, 28), *top, (248, 28)], color)
d.line((117, 23, 125, 23, 144, 18, 148, 19), "#54837a")
d.line((133, 24, 149, 24), "#446a62")
for i, c in enumerate(["#345853", "#907347", "#101e20"]):
    d.rectangle((7+i, 27+i, w-8-i, h-8-i), outline=c)
d.rectangle((10, 30, w-11, h-11), (6, 29, 36, 94))
# Vignette beneath the icons and inset corners.
for i in range(1, 13):
    d.rectangle((9+i, 29+i, w-10-i, h-10-i), outline=(6, 24, 29, 94+(13-i)*7))
corner = Image.new("RGBA", (22, 22))
c = ImageDraw.Draw(corner)
c.line((0, 17, 0, 0, 17, 0), gold, 2)
c.line((1, 16, 1, 1, 16, 1), light)
c.polygon([(0, 0), (11, 0), (0, 11)], ink)
c.line((1, 11, 6, 6, 6, 3, 3, 3, 3, 6, 6, 6, 11, 1), gold)
c.rectangle((3, 3, 4, 4), light)
for x, tile in [(6, corner), (w-28, ImageOps.mirror(corner))]:
    im.alpha_composite(tile, (x, 26))
    im.alpha_composite(ImageOps.flip(tile), (x, h-28))
for y in (2, h-3):
    d.line((91, y, 162, y), light)
    d.polygon([(122, y), (127, y-2), (132, y), (127, y+2)], gold)
    d.line((126, y, 128, y), light)
# Compass rose, illuminated on the north-west faces.
x, y = 20, 16
d.ellipse((x-8, y-8, x+8, y+8), fill=ink, outline=gold)
d.ellipse((x-6, y-6, x+6, y+6), outline=jade)
for dx, dy in [(0, -1), (1, 0), (0, 1), (-1, 0)]:
    a = (x+dx*10, y+dy*10)
    for side, color in [(1, light), (-1, "#c88848")]:
        d.polygon([(x,y), a, (x+dx*2+dy*side*2, y+dy*2+dx*side*2)], color)
d.ellipse((x-2,y-2,x+2,y+2), fill="#4ce0c4", outline=ink)
im.save(out / "chart.png", optimize=True)
