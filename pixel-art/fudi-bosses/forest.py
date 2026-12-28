"""残旗剑士与荆冠鹿骑。分件轮廓、关节和动作均按首领原画像素坐标绘制。"""

from base64 import b64decode
from io import BytesIO
import json
import subprocess
from math import cos, pi, sin

import numpy as np
from PIL import Image, ImageDraw, ImageOps
from rig import Rig, ROOT, ASSETS
from layers import save_layers

STAG = {
    "antler_l": [(0,0),(51,0),(51,42),(56,48),(50,53),(40,49),(0,49)],
    "antler_r": [(55,0),(102,0),(102,36),(80,39),(69,45),(61,44),(56,41)],
    "skull": [(35,50),(55,44),(64,40),(70,45),(72,53),(70,64),(66,72),
              (60,76),(58,81),(44,82),(35,74)],
    "hook": [(0,117),(26,119),(32,127),(41,126),(42,147),(26,167),(0,167)],
    "vine": [(25,116),(39,102),(54,92),(63,100),(67,111),(54,125),(44,122),
             (39,132),(29,129)],
    "shoulder_l": [(48,78),(60,71),(70,62),(76,81),(68,100),(62,109),(54,100)],
    "claw": [(115,108),(135,104),(135,147),(114,147),(109,132),(112,118)],
    "elbow": [(108,77),(129,72),(135,88),(135,114),(118,117),(111,108)],
    "pauldron": [(82,39),(119,36),(124,56),(119,78),(106,91),(98,84),
                 (84,78),(79,63)],
    "hoof_l": [(21,198),(46,170),(66,163),(70,171),(79,171),(73,186),(73,206),(23,210)],
    "hoof_r": [(107,165),(133,164),(131,212),(99,212)],
    "shin_l": [(44,143),(53,139),(65,141),(79,159),(84,169),(72,175),
               (62,165),(46,154)],
    "shin_r": [(89,149),(102,145),(118,150),(127,166),(119,177),(108,170),(96,162)],
    "thigh_l": [(76,106),(84,119),(78,134),(63,146),(57,151),(45,148),
                (45,136),(61,118)],
    "thigh_r": [(93,106),(109,110),(110,137),(107,150),(99,155),(89,151),(89,132)],
}


# 每招按蓄满、出手、命中、追势、制动排姿势。角度均为从待机起顺时针转的绝对角。
# 剑士：重心 x/y、躯干、上臂、前臂、剑、空手上臂/前臂、残旗、前腿。
SWORD = [
    # 断旗斩：肘高举过头顶，刀锋绕肩前落。
    [(-5,4,-9,-91,-130,-187,18,20,-10,-7),
     (1,-4,1,-94,-104,-118,22,49,-20,-12),
     (4,3,10,-42,-34,-39,31,58,-10,-16),
     (12,8,18,-37,-12,-20,39,44,9,-16),
     (10,7,15,-26,8,-12,31,34,17,-12)],
    # 破阵穿刺：收肘贴腰，蹬地平刺。
    [(-18,8,-10,51,-50,-55,-12,-38,-16,7),
     (-12,4,3,7,-82,-61,9,10,-25,-8),
     (-8,2,8,-18,-86,-61,28,43,-25,-20),
     (-6,3,8,-19,-89,-60,42,51,-13,-21),
     (-3,5,6,-14,-73,-54,39,49,-3,-15)],
    # 血旗横扫：抽旗上扬后向前甩出，剑臂在后侧保持平衡。
    [(6,5,-8,22,38,41,34,82,-29,7),
     (0,2,-5,20,61,52,2,13,17,-7),
     (5,1,5,16,70,63,-45,-84,73,-14),
     (8,6,12,9,49,53,-64,-93,119,-16),
     (6,6,12,14,35,36,-56,-89,131,-10)],
    # 回身剑轮：反握蓄势，绕肩一周。
    [(-2,9,-12,39,76,107,-14,-38,-25,11),
     (0,5,-5,55,112,148,-20,-51,-33,6),
     (2,-2,2,4,167,201,-35,-44,-19,-4),
     (1,0,8,-58,234,266,12,18,6,-13),
     (1,7,9,-51,305,338,33,56,20,-9)],
    # 血旗三插：竖旗、刺地、上提、再压。
    [(-2,-3,-6,-30,-24,-20,72,128,26,3),
     (0,1,1,-15,-18,-9,23,57,32,-2),
     (2,9,12,22,24,50,12,10,24,-11),
     (2,1,5,13,9,37,7,28,26,-5),
     (3,10,14,26,39,65,14,16,33,-12)],
]

# 鹿骑：重心 x/y、躯干、颈、藤臂、前臂、钩、后爪、前膝、后膝。
DEER = [
    # 荆棘践踏：提膝收爪，前蹄重踏。
    [(6,-5,9,17,-18,-23,-21,-26,32,-3),
     (4,-8,12,13,-26,-40,-45,-32,43,-5),
     (-3,7,-12,-22,10,30,38,12,-11,8),
     (-6,10,-17,-24,21,35,46,15,-15,10),
     (-4,6,-9,-15,16,24,32,13,-8,7)],
    # 地脉藤枪：侧身后引，长臂送出。
    [(9,6,8,6,-47,-22,13,-23,-8,-12),
     (2,6,-2,-3,0,21,21,-39,0,-15),
     (-12,3,-10,-9,31,48,53,-52,10,-18),
     (-15,3,-11,-10,35,49,48,-59,14,-18),
     (-9,4,-7,-8,28,39,42,-41,11,-13)],
    # 飞种围猎：反曲举爪，分三拍掷出。
    [(2,2,6,15,21,65,96,-83,6,-7),
     (0,-4,8,15,34,97,120,-112,10,-11),
     (-5,0,-6,9,39,63,80,-48,11,-10),
     (-6,-2,2,12,30,77,109,-72,9,-10),
     (-7,4,-9,-2,29,38,55,-41,7,-7)],
    # 森冠禁环：收臂、昂首、向两侧展开。
    [(1,8,-11,-20,-28,-36,-44,33,-5,4),
     (1,0,2,10,8,12,27,-34,10,-7),
     (1,-5,8,26,34,55,94,-84,18,-16),
     (0,-4,7,23,31,48,76,-76,16,-14),
     (0,-1,5,20,28,39,61,-63,11,-9)],
    # 荆冠冲撞：低头压角，双臂拖后，后蹄蹬地。
    [(10,8,-12,-31,-20,-17,-25,-20,9,-4),
     (5,6,-17,-41,-33,-28,-39,-42,17,-13),
     (-9,2,-21,-52,-44,-49,-51,-57,20,-18),
     (-13,4,-23,-55,-53,-56,-56,-52,15,-22),
     (-9,6,-14,-37,-31,-41,-43,-23,8,-15)],
]


def rotate(angle, x, y):
    t = angle*pi/180
    return x*cos(t)-y*sin(t), x*sin(t)+y*cos(t)


def joint(r, name, angle, point):
    """父节点给出当前关节的位置，子件围绕这处关节旋转。"""
    x, y = r.pivots[name]
    a, b = point
    r.draw(name, -angle, a-x, b-y)

    def child(part):
        u, v = r.pivots[part]
        dx, dy = rotate(angle, u-x, v-y)
        return a+dx, b+dy
    return child


def pose(keys, skill, i):
    # 命中定格后留一帧余势，最后三帧落回起始站姿。
    if i < 3:
        return [v * (.16,.52,.89)[i] for v in keys[skill][0]]
    if i == 4:
        return [a*.8 + b*.2 for a,b in zip(*keys[skill][:2])]
    if i < 8:
        return keys[skill][i-3]
    if i == 8:
        return [v*.92 for v in keys[skill][4]]
    return [v * (.68,.27,0)[i-9] for v in keys[skill][-1]]


def knight_parts():
    atlas = Image.open(ROOT / "output/imagegen/fudi-open/19_h01-knight.png").convert("RGB")
    assert atlas.size == (1536, 1024)
    parts = subprocess.check_output(["node", ROOT / "pixel-art/fudi-bosses/knight.mjs"])
    kit = {key: Image.open(BytesIO(b64decode(data))).convert("RGBA") for key, data in json.loads(parts).items()}
    for i, (name, size) in enumerate([("head", (70,76)), ("body", (124,128)), ("arm", (90,74)),
                                     ("fist", (57,76)), ("leg", (76,99))]):
        x, y = i % 3 * 512, i // 3 * 512
        rgb = np.array(atlas.crop((x, y, x+512, y+512)), dtype=np.int16)
        red, green, blue = rgb.transpose(2, 0, 1)
        alpha = np.uint8(green < np.maximum(red, blue) + 24) * 255
        green[:] = np.minimum(green, np.maximum(red, blue))
        art = Image.fromarray(rgb.astype("uint8")).convert("RGBA")
        art.putalpha(Image.fromarray(alpha))
        art = art.crop(art.getbbox()).resize(size, Image.Resampling.LANCZOS)
        art.putalpha(art.getchannel("A").point(lambda a: 255 if a >= 120 else 0))
        kit[name] = art
    return kit


def swordsman(kit, skill, i):
    # Keep the five original attack rhythms. Pivot the new armour from its own joints.
    t = i*pi/3
    x = step = lift = 0
    if skill == "idle":
        a = sin(t)
        y,lean,arm,fore,blade,left,fist,flag = 2*a, a, 2*a, 4*a, 4*sin(t-.6), -3*a, -4*a, -6*sin(t-.4)
    elif skill == "walk":
        t = i*pi/4
        a = cos(t)
        y,lean,arm,fore,blade,left,fist,flag = -5*abs(sin(t)), 5+2*a, 15*a, 19*a, 12*a-9, -16*a, -21*a, -11+5*a
        step, lift = 15*a, 12*sin(t)
    elif skill == "hit":
        x,y,lean,arm,fore,blade,left,fist,flag,step = [n*(1,.45)[i] for n in (-9,6,-13,-32,-40,-32,31,38,-25,6)]
    else:
        x,y,lean,arm,fore,blade,left,fist,flag,step = pose(SWORD, skill, i)
        if skill == 3 and i >= 8:
            fore -= 360*(.92,.68,.27,0)[i-8]
            blade -= 360*(.92,.68,.27,0)[i-8]

    layers = {}
    def blank(name):
        layers[name] = Image.new("RGBA", (688, 466))
        return ImageDraw.Draw(layers[name])

    def place(name, art, anchor, where, angle=0):
        # Work from the same foot pivot, leaving room for the sword and banner.
        layer = Image.new("RGBA", (688, 466))
        cx, cy = map(round, where)
        layer.alpha_composite(art, (cx-anchor[0], cy-anchor[1]))
        layers[name] = layer.rotate(-angle, center=(cx,cy), resample=Image.Resampling.NEAREST)

    def shift(p, angle, dx, dy):
        u,v = rotate(angle, dx, dy)
        return round(p[0]+u), round(p[1]+v)

    hip = (round(328+x),round(266+y))
    neck = shift(hip,lean+7,1,-70)
    front = shift(neck,lean,14,0)
    place("halo",kit[f"halo{i%6}"],(130,130),shift(neck,lean,-8,4))
    place("cape",kit[f"cape{i%6}"],(140,6),neck)
    for sign in [1,-1]:
        boot = kit["leg"] if sign > 0 else ImageOps.mirror(kit["leg"])
        dx = step*sign if skill=="walk" else -step*sign*.52
        at = (round(328+sign*42+dx), 346-round(max(0, lift*sign)))
        place("leg_r" if sign>0 else "leg_l",boot,(38,99),at,-sign*6 + step*.32)

    arm_r = shift(neck,lean,51,17)
    arm_l = shift(neck,lean,-60,12)
    elbow_r = shift(arm_r,arm,13,34)
    elbow_l = shift(arm_l,left,-19,36)
    grip = shift(elbow_r,fore,14,31)
    offhand = shift(elbow_l,fist,-8,34)
    tilt = 3 * round(flag*.22) - 9
    place("flag",kit[f"flag{i%6}"],(126,48),shift(offhand,tilt,0,-115),tilt)
    place("shaft",kit["shaft"],(22,163),offhand,tilt)
    for name, a, b in [("sword_arm",arm_r,elbow_r),("arm",arm_l,elbow_l)]:
        link = blank(name)
        link.line([a,b],"#140f22",38)
        link.line([a,b],"#343556",28)
        link.line([a,b],"#73728b",9)
    place("body",kit["body"],(62,80),hip,lean+7)
    place("shoulder_r",ImageOps.mirror(kit["arm"]),(43,43),arm_r,arm*.36+3)
    place("shoulder_l",kit["arm"],(47,43),arm_l,left*.36-10)
    place("head",kit["head"],(35,64),front,lean*.56+5)
    place("visor",kit["eyes"],(25,54),front,lean*.56+5)
    place("fist",ImageOps.mirror(kit["fist"]),(19,61),offhand,fist+4)
    angle = 107 + blade
    if skill == 1:
        angle -= blade * .72
    # Foreshorten the sword as the tip swings towards the viewer near the floor.
    weapon = kit["blade"]
    depth = -cos(angle*pi/180)
    length = 177
    if depth * length > 350 - grip[1]:
        length = round((350 - grip[1]) / depth)
        weapon = weapon.resize((102,round(226*length/177)), Image.Resampling.NEAREST)
    place("blade",weapon,(51,length),grip,angle)
    place("gauntlet",kit["fist"],(38,61),grip,fore)
    return layers


def bake_knight():
    kit = knight_parts()
    frames = [swordsman(kit,k,i) for k,n in [("idle",6),("walk",8),("hit",2)]+[(s,12) for s in range(5)] for i in range(n)]
    portrait = Image.new("RGBA", (688, 466))
    for layer in frames[0].values():
        portrait.alpha_composite(layer)
    save_layers("H01", frames, foot=(328,350))
    portrait.crop(portrait.getbbox()).save(ASSETS/"characters/bosses/H01.png")


def stag(r, skill, i):
    if skill == "idle":
        t = i*pi/3
        a = sin(t)
        x,y,lean,head,arm,fore,hook,back,front,rear = (
            0,2*a,a,3*sin(t-.6),-3*a,4*a,8*sin(t-.3),4*a,0,0)
    elif skill == "walk":
        a = cos(i*pi/4)
        x,y,lean,head,arm,fore,hook,back,front,rear = (
            0,-3*(1-abs(a)),-5+3*a,-6+6*a,-13*a,-21*a,-24*a,22*a,19*a,-19*a)
    elif skill == "hit":
        v = (1,.47)[i]
        x,y,lean,head,arm,fore,hook,back,front,rear = [n*v for n in (7,1,13,21,25,49,61,-39,11,-9)]
    else:
        x,y,lean,head,arm,fore,hook,back,front,rear = pose(DEER,skill,i)

    for side, angle in (("l",front),("r",rear)):
        thigh, shin, hoof = "thigh_"+side,"shin_"+side,"hoof_"+side
        k = max(0, sin(i*pi/4)*(1 if side=="r" else -1))*27 if skill == "walk" else 0
        if skill == 0 and side == "l":
            k = max(0,front)*.38
        px,py = r.pivots[thigh]
        leg = joint(r, thigh, angle, (px+x, py+y))
        lower = joint(r, shin, angle*.55-k-y*.8, leg(shin))
        joint(r, hoof, angle*.36+k*.55, lower(hoof))

    body = joint(r, "body", lean, (88+x,109+y))
    upper = joint(r, "pauldron", back*.52, body("pauldron"))
    wrist = joint(r, "elbow", back, upper("elbow"))
    joint(r, "claw", back*1.2, wrist("claw"))
    upper = joint(r, "shoulder_l", arm, body("shoulder_l"))
    wrist = joint(r, "vine", fore, upper("vine"))
    joint(r, "hook", hook, wrist("hook"))
    neck = joint(r, "skull", head, body("skull"))
    for part, flex in (("antler_l",1),("antler_r",-1)):
        spread = 5 if skill == 3 and i in (4,5,6) else 1.5
        joint(r, part, head+flex*spread*sin(i*pi/4), neck(part))


def underpaint(r, name, box, color):
    """给原画中被护甲挡住的关节补暗部，以便关节弯曲时也能衔接。"""
    piece = r.parts[name]
    behind = Image.new("RGBA", piece.size)
    ImageDraw.Draw(behind).ellipse(box, color)
    behind.alpha_composite(piece)
    r.parts[name] = behind


if __name__ == "__main__":
    bake_knight()

    d = Rig("H02")
    d.pivots["body"] = (88,109)
    for part,pivot in zip(STAG, [(50,49),(63,42),(66,62),(33,126),(59,103),(69,79),
                                 (123,111),(111,80),(93,67),(72,168),(116,169),(56,145),
                                 (100,150),(81,115),(98,114)], strict=True):
        d.cut(part, STAG[part], pivot)
    body = ImageDraw.Draw(d.parts["body"])
    for box in [(0,0,70,55),(0,81,67,135),(0,155,134,211),(98,130,134,155),
                (103,74,134,92)]:
        body.rectangle(box,(0,0,0,0))
    underpaint(d, "body", (65,55,104,121), "#20190d")
    underpaint(d, "body", (73,83,102,129), "#2a1b0d")
    underpaint(d, "shoulder_l", (56,66,79,91), "#231e10")
    underpaint(d, "shin_l", (63,161,79,177), "#17150d")
    underpaint(d, "shin_r", (108,158,121,175), "#1b150d")
    underpaint(d, "thigh_l", (70,104,89,127), "#21170c")
    underpaint(d, "thigh_r", (89,106,105,126), "#19150c")
    d.build(stag,flip=True)
