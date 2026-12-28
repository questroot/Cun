"""Small silhouettes for the minimap, in Fudi map order."""
from pathlib import Path
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/terrain"
atlas = Image.new("RGBA", (24 * 10, 18))
ink, trim, adobe, light = "#111725", "#f4c479", "#bb7040", "#ffe8a3"
for i, (tile, ridge) in enumerate([
    ("#108985","#84eed9"), ("#276c88","#78ced7"), ("#a24126","#ffa45c"),
    ("#0574ad","#80f6ff"), ("#248567","#b5f596"), ("#4c597a","#c3c8ed"),
    ("#505978","#bacade"), ("#9d472d","#ff9d46"), ("#843f9a","#ffa7f9"),
    ("#3a5aac","#e3f6ff")
]):
    icon = Image.new("RGBA",(24,18))
    p = ImageDraw.Draw(icon)
    p.rectangle((3,8,20,16),ink)
    p.rectangle((5,9,18,14),adobe)
    for x in (6,15):
        p.rectangle((x,10,x+2,13),ink)
        p.line((x+1,11,x+1,12),light)
    p.rectangle((10,10,13,15),ink)
    p.rectangle((11,11,12,14),light)
    p.line((9,15,14,15),trim)
    p.line((7,16,16,16),ink)
    if i in (3,8,9):
        p.pieslice((4,2,19,17),180,360,tile,ink)
        p.arc((6,3,17,16),185,275,ridge)
        p.line((11,0,11,8),trim)
        p.line((12,0,12,7),ink)
        p.rectangle((2,8,21,10),ink)
        p.line((3,9,20,9),trim)
    elif i in (2,7):
        p.rectangle((4,1,8,9),ink)
        p.rectangle((5,2,7,7),adobe)
        p.line((4,2,8,2),trim)
        p.polygon([(2,10),(12,1),(22,10)],tile,ink)
        p.line([(4,9),(12,3),(19,9)],ridge)
        p.rectangle((8,11,15,15),ink)
        p.polygon([(9,14),(11,11),(12,13),(13,12),(14,14)],"#ff8a23")
        p.point((11,13),light)
    else:
        p.polygon([(0,5),(5,6),(9,2),(14,2),(18,6),(23,5),(21,10),(2,10)],tile,ink)
        p.line([(3,7),(6,7),(9,4),(14,4),(18,7),(20,7)],ridge)
        p.line((3,9,20,9),trim)
        if i in (1,6):
            for x in (1,18):
                p.rectangle((x,4,x+4,14),ink)
                p.rectangle((x+1,5,x+3,11),adobe)
                p.polygon([(x-1,5),(x+2,1),(x+5,5)],tile,ink)
                p.line((x+1,6,x+3,6),light)
        if i==5:
            p.line((3,15,20,15),trim)
            p.line((6,16,6,17),ink)
            p.line((17,16,17,17),ink)
    atlas.paste(icon,(24*i,0))
atlas.save(out/"roofs.png")
