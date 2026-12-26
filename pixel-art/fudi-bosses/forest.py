"""残旗剑士与荆冠鹿骑。分件轮廓、关节和动作均按首领原画像素坐标绘制。"""

from math import cos, pi, sin

from PIL import Image, ImageDraw
from rig import Rig

# 分件沿铠甲接缝裁开；肩甲随上臂，剑尖以握剑手为轴。
KNIGHT = {
    "flag": [(0,0),(33,0),(37,29),(43,39),(39,40),(28,36),(23,75),(19,87),(0,87)],
    "head": [(45,0),(73,0),(71,24),(68,31),(63,37),(58,40),(50,33),(48,25)],
    "blade": [(85,113),(91,110),(124,142),(124,177),(114,176),(90,127)],
    "gauntlet": [(78,74),(94,72),(97,84),(91,91),(94,108),(91,113),(86,116),
                 (81,110),(81,102),(84,99),(83,91),(78,85)],
    "sword_arm": [(75,34),(93,35),(94,72),(88,78),(82,78),(78,75),(79,69),
                  (74,60),(70,55),(71,48)],
    "fist": [(23,76),(30,72),(39,75),(40,84),(34,90),(35,99),(39,106),
             (37,113),(34,116),(22,111)],
    "arm": [(27,36),(41,40),(46,42),(48,55),(44,59),(40,69),(40,74),(36,78),
            (31,78),(27,72)],
    "boot_l": [(45,130),(50,127),(58,130),(59,148),(59,196),(48,196),(49,171)],
    "boot_r": [(60,130),(67,127),(73,130),(73,146),(68,171),(70,196),(60,196)],
    "leg_l": [(47,91),(59,100),(59,130),(55,134),(46,132),(43,120),(43,105)],
    "leg_r": [(60,100),(71,91),(76,108),(75,124),(72,132),(65,134),(60,130)],
}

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


def swordsman(r, skill, i):
    if skill == "idle":
        t = i*pi/3
        a = sin(t)
        x,y,lean,arm,fore,blade,left,fist,flag,step = (
            0, 1.6*a, a, 2*a, 4*a, 5*sin(t-.6), -3*a, -4*a, -6*sin(t-.4), 0)
    elif skill == "walk":
        a = cos(i*pi/4)
        x,y,lean,arm,fore,blade,left,fist,flag,step = (
            0, -3*(1-abs(a)), 5+2*a, 15*a, 19*a, 18*a-8, -16*a, -21*a, -11+5*a, 14*a)
    elif skill == "hit":
        v = (1,.56)[i]
        x,y,lean,arm,fore,blade,left,fist,flag,step = [n*v for n in (-6,3,-16,-32,-55,-48,31,59,-25,6)]
    else:
        x,y,lean,arm,fore,blade,left,fist,flag,step = pose(SWORD, skill, i)
        if skill == 3 and i >= 8:
            fore -= 360*(.92,.68,.27,0)[i-8]
            blade -= 360*(.92,.68,.27,0)[i-8]

    hip = 59+x, 95+y
    r.draw("cape", -lean*.47+flag*.23, x, y)
    for side, stride in (("l", -step), ("r", step)):
        px = r.pivots["leg_"+side][0]
        if skill == "walk":
            knee = stride - max(0, sin(i*pi/4)*(1 if side == "l" else -1))*24
        else:
            knee = stride*.34+max(y,0)*1.8
            stride -= max(y,0)*1.7
        leg = joint(r, "leg_"+side, stride, (px+x*.65,95+min(y,3)))
        joint(r, "boot_"+side, knee, leg("boot_"+side))

    body = joint(r, "body", lean, hip)
    joint(r, "head", lean*.6, body("head"))
    a = joint(r, "arm", left, body("arm"))
    hand = joint(r, "fist", fist, a("fist"))
    grip = hand("grip")
    fx, fy = body("flag")
    if skill in (2,4) and i < 11:
        transfer = min(1,(i+1)/4,(11-i)/4)
        u,v = rotate(flag, -16,-29)
        fx += (grip[0]+u-fx)*transfer
        fy += (grip[1]+v-fy)*transfer
        dx,dy = rotate(flag, 43,78) if skill == 4 else rotate(flag, 28,51)
        ox,oy = r.origin
        shaft = ImageDraw.Draw(r.frame)
        sx,sy = round(fx+ox), round(fy+oy)
        end = round(fx+(dx-u)*transfer+ox),round(fy+(dy-v)*transfer+oy)
        shaft.line([(sx,sy),end], "#180f12", 5)
        shaft.line([(sx,sy),end], "#6d4937", 2)
        if transfer == 1:
            ex,ey = end
            for z in (.87,.94):
                px,py = round(sx+(ex-sx)*z),round(sy+(ey-sy)*z)
                shaft.ellipse((px-2,py-2,px+2,py+2), "#80221e")
                shaft.line((px-1,py-1,px+1,py-1), "#bb6c45")
            shaft.ellipse((ex-2,ey-2,ex+2,ey+2), "#363330")
            shaft.line((ex-1,ey-1,ex+1,ey), "#c2a581")
    joint(r, "flag", flag, (fx,fy))
    arm_node = joint(r, "sword_arm", arm, body("sword_arm"))
    fore_node = joint(r, "gauntlet", fore, arm_node("gauntlet"))
    joint(r, "blade", blade, fore_node("blade"))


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
    k = Rig("H01")
    k.pivots.update(body=(59,95), grip=(33,107))
    for part,pivot in zip(KNIGHT, [(41,39),(59,35),(88,112),(85,74),(77,49),(34,74),
                                   (40,49),(52,132),(66,132),(52,95),(66,95)], strict=True):
        k.cut(part, KNIGHT[part], pivot)
    k.cut("cape",[(0,50),(35,50),(41,80),(49,90),(59,101),(71,90),
                  (76,80),(86,72),(124,180),(124,196),(0,196)], (59,85))
    cape = ImageDraw.Draw(k.parts["cape"])
    cape.polygon([(44,91),(74,91),(80,166),(68,179),(64,172),(56,184),(53,175),
                  (42,181),(40,166)],"#221317")
    cape.polygon([(58,110),(65,170),(56,182)],"#301617")
    underpaint(k, "body", (39,41,79,70), "#301619")
    underpaint(k, "arm", (29,68,39,79), "#191719")
    underpaint(k, "sword_arm", (79,68,89,79), "#191719")
    underpaint(k, "gauntlet", (84,107,92,115), "#191719")
    k.build(swordsman)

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
