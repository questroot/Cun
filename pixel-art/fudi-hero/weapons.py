"""Bake the five Fudi weapon variants against the original hands, cloak and poses."""
from math import degrees
from cmath import phase
from PIL import Image, ImageDraw
from build import CELL, DIRS, FOOT, HERO, PALETTE, PREVIEW, Sprite, pose, xy

WEAPONS = ("w01-ashen-echo", "w02-ruinsplitter", "w03-prism-saber", "w05-bone-halberd", "w06-falling-crag")
# Hand centres in the quarter-resolution walking art. The original axe and staff
# move independently of the shoulders and pass behind the cape in the back views.
HANDS = {
    "idle": [(32,48)],
    "E":  [(82,56),(82,56),(79,57),(80,56),(81,59),(81,58),(79,58),(81,60)],
    "SE": [(85,54),(85,54),(87,54),(85,54),(85,58),(87,55),(86,56),(86,60)],
    "S":  [(28,51),(28,51),(27,53),(29,52),(28,53),(28,50),(27,53),(30,56)],
    "SW": [(27,54),(25,54),(24,54),(29,54),(22,54),(25,54),(22,52),(29,53)],
    "W":  [(27,56),(27,56),(26,56),(28,55),(26,57),(27,55),(25,56),(32,57)],
    "NW": [(70,52),(69,51),(72,53),(70,52),(68,53),(67,53),(68,51),(69,51)],
    "N":  [(82,51),(81,51),(78,52),(79,52),(83,55),(84,55),(83,55),(83,54)],
    "NE": [(84,56),(84,54),(85,56),(84,52),(86,54),(85,52),(83,57),(84,58)],
}
# Axe head boundary towards the body, height of the lower staff occlusion,
# and end of the lower staff. Each row follows a hand-painted walk sequence.
SHAFT = {
    "idle": (-0.20,  [44], [112], [42]),
    "E":    (0.17,   [73,73,70,72,71,70,69,67], [82,80,81,76,74,76,74,77], [73,71,71,71,72,71,72,73]),
    "SE":   (0.10,   [74,74,75,74,73,74,74,73], [114]*8, [80,79,82,81,81,81,81,82]),
    "S":    (-0.12,  [40,40,40,41,40,40,40,42], [119]*8, [37,36,34,35,34,31,33,35]),
    "SW":   (-0.21,  [39,37,35,40,33,37,35,41], [116]*8, [37,34,33,40,30,34,31,39]),
    "W":    (-0.26,  [36,36,35,37,35,36,34,41], [81,81,80,76,81,80,81,74], [41,40,40,43,40,41,39,44]),
    "NW":   (0.10,   [59,58,60,59,57,56,57,58], [64,63,62,62,62,63,61,62], [67,66,69,67,65,65,66,67]),
    "N":    (0.06,   [71,70,68,68,72,73,72,72], [74,73,76,76,80,79,76,77], [79,82,80,81,80,83,81,81]),
    "NE":   (0.15,   [74,73,74,72,72,72,72,72], [88,86,87,78,89,85,88,82], [77,77,77,78,82,80,77,79]),
}

def walk_frames():
    for facing, grips in HANDS.items():
        path = "idle/hero_idle.png" if facing == "idle" else f"walk/walk_{facing}.png"
        art = Image.open(HERO / path).convert("RGBA")
        tilt, borders, stops, tips = SHAFT[facing]
        for i, (hx,hy) in enumerate(grips):
            x,y = i%4 * 448, i//4 * 512
            img = art.crop((x,y,x+448,y+512)).resize((112,128),Image.Resampling.LANCZOS)
            img.putalpha(img.getchannel("A").point(lambda a: 255 if a >= 110 else 0))
            original = img.copy()
            hand = img.crop((hx-3,hy-3,hx+3,hy+3))
            # Remove the embedded axe head, retaining the adjacent gold nimbus.
            brush = ImageDraw.Draw(img)
            side = 1 if tilt > 0 else -1
            border = borders[i]
            bottom = hy - 3
            brush.rectangle((min(border,hx+side*26),0,max(border,hx+side*26),bottom),fill= (0,0,0,0))
            # Heal the strip of cloth hidden by the old shaft, then remove the finial.
            tip, stop = tips[i], stops[i]
            for row in range(hy+3,stop):
                line = hx + (tip-hx) * (row-hy)/53
                pad = 3 if row < hy+43 else 5
                for col in range(round(line)-pad,round(line)+pad+1):
                    ink = (0,0,0,0)
                    x1 = round(line) - side * (pad + 1)
                    if facing in ("SE","S","SW","idle") and row > hy+11:
                        # Paint the folds from the cape edge towards its shadow.
                        edge = abs(col - x1)
                        if facing == "SW":
                            if 76+edge < row < 92+edge:
                                ink = (108,35,37,255) if row < 91+edge else (255,181,77,255)
                        elif row > 68+edge and row < 103-int(edge*0.6):
                            streak = int((col - row*0.10) % 7)
                            ink = [(78,18,27,255),(103,23,35,255),(149,30,36,255),
                                   (171,44,37,255)][min(streak, 6-streak)]
                        if facing == "idle" and row < 80+edge:
                            ink = (0,0,0,0)
                    img.putpixel((col,row),ink)
            if facing in ("E","W","N") and (i not in (3,7) or facing == "N"):
                start = {"E":[73,70,70,0,71,70,71,0], "W":[41,40,40,0,40,41,39,0],
                         "N":[79,81,78,80,80,84,81,82]}[facing][i]
                if facing != "W" or i != 2:
                    top = 105
                    brush.polygon([(start-4,top+6),(start-2,top-4),(start+1,top-5),(start+3,top+5),
                                   (start+1,121),(start-2,121)],fill=(0,0,0,0))
            if facing == "E" and i in (1,5):
                img.paste(original.crop((73,101,85,119)), (73,101))
            if facing == "idle":
                # Foreground sabaton behind the jewel. Rejoin the shaded folds below the glove.
                boot = Image.new("1",img.size)
                ImageDraw.Draw(boot).polygon([(45,88),(45,100),(44,104),(44,108),(42,111),
                                               (34,117),(55,118),(55,88)],fill=1)
                img.paste(original, mask=boot)
                brush.polygon([(37,65),(34,80),(27,92),(31,91),(28,99),(22,107),(30,104),
                               (40,95),(40,92),(39,96),(38,82)],fill="#601a26")
                brush.polygon([(37,73),(33,91),(26,104),(33,98),(37,95)],fill="#9b2830")
                brush.line([(37,73),(32,92),(26,102)],fill="#ef9e49")
            if facing == "NE":
                brush.polygon([(tip,stop-5),(tip+3,stop-6),(tip+2,stop+1),(tip-1,stop+1)],fill=(0,0,0,0))
            body = Image.new("RGBA",CELL)
            body.paste(img,(56,50))
            grip = complex(hx+56,hy+50)
            yield body, hand, grip, complex(tilt,-1), stop+50 if facing in ("NW","E","W","N","NE") else 200

def forge(name):
    # Centre of the grip is (32,64). The original item icons define the edge,
    # material and setting of each blade, not its foreshortened world angle.
    gold = ["#1a111c","#542432","#9d4e28","#d88938","#ffd069","#fff2c4"]
    palette = {
        "w01": ["#122636","#235055","#3d8581","#3bd7ec","#b7fcf4"],
        "w02": ["#281c2a","#4c3944","#79543b","#fb5128","#fff080"],
        "w03": ["#2d427b","#428dcc","#7de4ff","#ffadfa","#f7ffff"],
        "w05": ["#243132","#45634d","#91ad6f","#85e476","#ffefbd"],
        "w06": ["#1b292d","#374d4b","#708574","#b9bd87","#d8ffed"],
    }[name]
    s = Sprite(64,116,palette=gold+palette)
    # Pommel and leather binding
    end = {"w01":83,"w02":82,"w03":82,"w05":108,"w06":87}[name]
    s.rect(30,39,34,end,0)
    s.rect(31,40,33,end-2,2)
    s.line(31,40,31,end-2,4)
    for y in range(59,end-1,4):
        s.line(31,y+1,33,y,6)
    s.rect(29,end-4,35,end-1,0)
    s.rect(30,end-3,34,end-2,4)
    s.polygon([(29,end),(32,end+4),(35,end)],0)
    s.px(32,end+1,9)
    if name in ("w01","w02","w03"):
        s.polygon([(22,51),(28,53),(36,53),(42,49),(41,55),(34,58),(30,58),(22,55)],0)
        s.polygon([(23,52),(30,54),(36,54),(41,51),(40,54),(33,56),(29,56),(23,54)],3)
        s.line(24,53,29,54,5)
        s.line(36,54,40,52,4)
    if name == "w01":
        s.polygon([(32,2),(36,14),(37,43),(39,47),(37,52),(27,52),(25,47),(27,43),(28,14)],0)
        s.polygon([(32,4),(35,15),(36,50),(27,49),(29,14)],7)
        s.polygon([(32,4),(31,44),(28,49),(29,14)],8)
        s.line(32,6,32,48,9)
        s.line(32,6,32,29,10)
        s.line(34,23,35,42,6)
        s.line(28,29,27,44,9)
        for x in (25,37):
            s.polygon([(x,42),(x+2,47),(x+2,51),(x-1,48)],3)
    if name == "w02":
        s.polygon([(40,5),(41,22),(37,26),(41,26),(40,36),(38,47),(36,52),(26,52),(23,41),(24,27),
                   (29,23),(25,23),(28,14)],0)
        s.polygon([(39,7),(34,34),(28,51),(24,42),(25,28),(30,23),(27,22),(29,15)],7)
        s.polygon([(39,9),(40,21),(36,25),(40,27),(37,47),(35,51),(28,51)],6)
        s.polygon([(39,6),(38,11),(30,19),(27,22),(29,14)],8)
        s.polygon([(40,12),(39,22),(35,25),(39,27),(36,45),(34,49),(35,34),(31,31),
                   (35,22),(37,21)],9)
        s.line(37,11,32,15,10)
        s.line(38,28,36,36,10)
        s.line(33,27,31,33,9)
        s.line(31,33,30,29,9)
        s.polygon([(22,47),(26,46),(31,51),(29,54),(24,52)],2)
        s.line(23,46,28,50,4)
    if name == "w03":
        s.polygon([(35,3),(38,8),(36,49),(33,53),(27,52),(27,14)],6)
        s.polygon([(35,4),(37,9),(35,48),(29,51),(28,15)],8)
        s.polygon([(35,4),(32,15),(30,41),(28,16)],10)
        s.line(35,5,34,43,7)
        s.line(29,44,35,36,10)
        s.line(29,41,34,35,9)
        s.line(30,29,34,24,10)
        s.line(31,29,35,24,9)
        s.line(35,7,36,9,10)
        s.line(36,10,35,30,10)
        s.line(28,22,28,48,10)
        s.line(34,46,29,50,9)
    if name == "w05":
        s.rect(30,16,34,58,0)
        s.rect(31,17,33,57,7)
        s.line(31,18,31,56,8)
        s.polygon([(15,28),(19,17),(28,12),(32,1),(36,12),(46,17),(51,29),(40,23),(37,29),(32,24),(27,30),(24,23)],0)
        s.polygon([(17,26),(20,18),(30,12),(32,4),(35,13),(44,17),(49,26),(39,20),(32,24),(25,20)],8)
        s.polygon([(18,24),(23,18),(28,16),(32,20),(35,15),(44,19),(48,25),(39,21),(37,26),(32,23),(27,27),(25,21)],7)
        s.line(20,17,30,12,10)
        s.line(35,13,44,17,10)
        s.line(32,4,32,12,10)
        s.line(19,18,17,25,10)
        for y in [21,33,47,85,95]:
            s.polygon([(26,y+1),(30,y),(34,y-2),(38,y-3),(38,y-1),(35,y+1),(31,y+4),(27,y+3)],6)
            s.line(28,y+2,34,y-1,8)
            s.line(34,y-1,36,y-2,9)
        s.circle(32,16,4,0)
        s.circle(32,16,3,7)
        s.line(32,14,32,18,9)
        s.px(32,15,10)
    if name == "w06":
        s.rect(29,32,35,53,0)
        s.rect(30,34,34,52,2)
        s.line(31,34,31,50,4)
        s.polygon([(12,16),(18,11),(24,11),(26,14),(38,14),(40,11),(47,11),(52,16),(52,37),
                   (47,42),(40,42),(38,39),(26,39),(24,42),(17,42),(12,37)],0)
        s.rect(16,17,48,37,7)
        s.rect(23,15,41,37,8)
        s.rect(24,17,40,36,7)
        s.line(24,15,40,15,10)
        for x in (14,41):
            s.polygon([(x,17),(x+4,12),(x+7,12),(x+9,17),(x+9,36),(x+6,40),(x,36)],7)
            s.polygon([(x,18),(x+4,12),(x+7,12),(x+9,17),(x+8,21),(x,21)],8)
            s.line(x,18,x,35,8)
            s.line(x+2,15,x+6,12,9)
            s.line(x+8,21,x+8,34,6)
            s.line(x+2,36,x+6,38,6)
        s.polygon([(32,17),(40,26),(32,35),(24,26)],6)
        s.polygon([(32,18),(38,26),(32,32),(26,26)],3)
        s.polygon([(32,20),(37,26),(32,31),(27,26)],8)
        s.polygon([(32,22),(35,26),(32,29),(29,26)],10)
        s.line(30,45,34,45,4)
    if name in ("w01","w02","w03"):
        s.circle(32,52,4,0)
        s.circle(32,52,3,4)
        s.circle(32,52,2,7)
        s.line(32,51,32,53,9)
        s.px(32,51,10)
    image = s.composite()
    if name == "w05":
        canvas = Image.new("RGBA", (144, 144))
        canvas.paste(image, (40, 8))
        image.info["polearm"] = scale2x(scale2x(canvas))
    return image


def scale2x(src):
    # Preserve palette and hard alpha at the forked blade and the one-pixel burrs.
    width, height = src.size
    dst = Image.new("RGBA", (width*2, height*2))
    pixels, out = src.load(), dst.load()
    for y in range(height):
        for x in range(width):
            center = pixels[x, y]
            up, down = pixels[x, max(0, y-1)], pixels[x, min(height-1, y+1)]
            left, right = pixels[max(0, x-1), y], pixels[min(width-1, x+1), y]
            edge = up != down and left != right
            out[x*2, y*2] = up if edge and left == up else center
            out[x*2+1, y*2] = up if edge and right == up else center
            out[x*2, y*2+1] = down if edge and left == down else center
            out[x*2+1, y*2+1] = down if edge and right == down else center
    return dst


def held(weapon, delta, scale):
    angle = -degrees(phase(delta/abs(delta)))-90
    size = 2 * round(72*scale)
    if "polearm" in weapon.info:
        src = weapon.info["polearm"].rotate(angle, Image.Resampling.NEAREST)
        return src.resize((size, size), Image.Resampling.NEAREST)
    src = Image.new("RGBA", (144,144))
    src.paste(weapon, (40,8))
    if size != 144:
        src = src.resize((size,size),Image.Resampling.NEAREST)
    return src.rotate(angle,Image.Resampling.NEAREST)


def wield(canvas, hand, delta, weapon):
    length = min(1,abs(delta)/34)
    reach = min(hand.real, hand.imag, 224-hand.real, 224-hand.imag) - 6
    scale = min(.49+length*.41, reach/63)
    blade = held(weapon, delta, scale)
    canvas.alpha_composite(blade,xy(hand-complex(blade.width,blade.height)/2))


def walks(walk_data,weapon):
    for clean, hand, grip, delta, occlusion in walk_data:
        img = clean.copy()
        blade = held(weapon,delta,.90)
        x,y = xy(grip-complex(blade.width,blade.height)/2)
        blade = blade.crop((0,0,blade.width,min(blade.height,occlusion-y)))
        img.alpha_composite(blade,(x,y))
        img.alpha_composite(hand,xy(grip-3-3j))
        yield img


def bake():
    PREVIEW.mkdir(parents=True,exist_ok=True)
    full_walk = list(walk_frames())
    review = Image.new("RGB",(224*6,224*5),"#334253")
    for row,item in enumerate(WEAPONS):
        weapon = forge(item[:3])
        colors = Image.new("P", (1,1))
        tones = sorted(set(c[:3] for c in weapon.get_flattened_data() if c[3]))
        colors.putpalette(bytes.fromhex("".join(c[1:] for c in PALETTE)) + bytes(k for c in tones for k in c))
        atlas = Image.new("P",(224*17,224*18),255)
        atlas.putpalette(bytes(colors.getpalette()).ljust(768,b"\x00"))

        def store(img,index):
            mask = img.getchannel("A").point(lambda a: 255 if a >= 115 else 0)
            img = img.convert("RGB").quantize(palette=colors,dither=Image.Dither.NONE)
            x0,y0,x1,y1 = mask.getbbox()
            assert min(x0,y0,224-x1,224-y1) >= 2,(item,index,img.getbbox())
            atlas.paste(img, (index%17*224,index//17*224), mask)
            check = [0,1,17,66,65+48*3,65+48*4+3]
            if index in check:
                review.paste(img,(check.index(index)*224,row*224),mask)

        for index,img in enumerate(walks(full_walk,weapon)):
            store(img,index)
        for n,kind in enumerate(("slash","rise","cross","slam","spin")):
            for direction in range(8):
                for frame in range(6):
                    img = pose(kind,direction,frame,lambda canvas,hand,delta:wield(canvas,hand,delta,weapon))
                    store(img,65+n*48+direction*6+frame)
        atlas.save(HERO/f"{item}.png",transparency=255)
        assert Image.open(HERO/f"{item}.png").info["transparency"] == 255
    review.save(PREVIEW/"weapon-review.png")


if __name__ == "__main__":
    bake()
