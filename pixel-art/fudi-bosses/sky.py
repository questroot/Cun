"""灰翼审判者、霜典记录者。坐标以左向原图为准，导出时镜像。"""

from math import cos, pi, radians, sin
from PIL import Image, ImageDraw
from rig import Rig


# 从轮廓交叠的前景开始分件，保留肩甲压住翼根、护腕压住肘的关系。
JUDGE = {
    "head": [(42,29),(48,27),(54,21),(61,17),(73,19),(70,30),(78,40),
             (71,41),(61,50),(56,54),(48,51),(42,42)],
    "halo": [(38,0),(86,0),(82,40),(72,42),(53,29),(41,33)],
    "wing_l": [(0,10),(35,10),(42,38),(47,48),(39,56),(39,64),(33,74),
               (31,79),(28,81),(23,98),(18,109),(20,164),(0,164)],
    "wing_r": [(81,6),(133,5),(133,149),(112,151),(101,140),(98,117),
               (100,91),(98,75),(94,65),(91,58),(84,48),(78,45)],
    "fist_l": [(17,105),(30,80),(38,82),(40,94),(34,107),(30,120),(20,118)],
    "fist_r": [(79,104),(84,82),(90,78),(100,79),(98,119),(90,125),(81,121)],
    "arm_l": [(29,80),(39,58),(45,55),(50,58),(48,71),(40,93),(32,92)],
    "arm_r": [(60,54),(81,38),(97,47),(101,82),(90,85),(83,85),(74,74),(66,70)],
    "boot_l": [(30,192),(31,182),(41,175),(45,142),(52,144),(51,165),(60,180),(59,195)],
    "boot_r": [(75,148),(87,151),(92,168),(100,200),(79,200),(83,179)],
    "train": [(67,101),(80,105),(85,122),(132,146),(133,199),(100,196),
              (87,166),(82,145),(78,130)],
    "skirt_l": [(13,177),(24,134),(44,91),(57,95),(53,126),(40,150),(38,174)],
}

SCRIBE = {
    "page_l": [(73,27),(81,0),(103,0),(108,13),(98,40),(87,37)],
    "page_r": [(98,40),(108,12),(102,0),(134,0),(134,25),(117,34),(105,41)],
    "wand": [(0,51),(16,72),(24,101),(30,119),(34,127),(26,124),
             (18,106),(16,96),(0,77)],
    "hand_l": [(12,98),(28,96),(32,93),(33,103),(26,109),(15,112)],
    "hand_r": [(90,58),(93,51),(97,48),(97,42),(112,39),(110,54),(98,62),(94,64)],
    "head": [(43,18),(57,16),(58,10),(76,10),(74,44),(80,53),
             (69,59),(66,69),(62,64),(59,52),(49,67),(47,62),(48,36)],
    "sleeve_l": [(24,97),(39,83),(44,68),(49,70),(51,89),(43,109),
                 (39,166),(25,178),(30,137),(28,120)],
    "sleeve_r": [(70,74),(79,60),(87,68),(91,61),(97,60),(101,83),
                 (111,151),(111,172),(98,161),(85,131),(81,106)],
    "veil_l": [(0,18),(42,18),(49,37),(46,55),(41,69),(27,95),(31,123),(29,155),(0,150)],
    "veil_r": [(74,32),(117,32),(134,36),(134,168),(109,155),(83,75),(90,64),(86,59),(76,55)],
    "boot": [(36,203),(42,190),(64,190),(76,202),(75,205)],
    "train": [(57,107),(78,114),(89,143),(134,170),(133,204),(88,204),(74,186),(63,156)],
}


def attach(r, parent, child, angle, x, y):
    """Parent rotation carries the child's joint along an arc."""
    x0, y0 = r.pivots[parent]
    px, py = r.pivots[child]
    a = radians(angle)
    return (x + (px-x0)*(cos(a)-1) + (py-y0)*sin(a),
            y + (py-y0)*(cos(a)-1) - (px-x0)*sin(a))


def poses(keys, i):
    times = (0, 4, 5, 7, 9, 11)
    start, hit, swing, recoil = keys
    rest = (0,) * len(start)
    seq = (rest, start, hit, swing, recoil, rest)
    j = next(j for j in range(5) if i <= times[j+1])
    t = (i-times[j]) / (times[j+1]-times[j])
    return [a+(b-a)*t for a, b in zip(seq[j], seq[j+1])]


# 躯干偏移、俯仰、抬头、左右翼、左右肩、左右肘、光轮。
VERDICT = [
    # 落羽裁决：升空展翼，左手从头顶压向落点。
    [(5,-19,6,12,-38,39,-126,46,-150,76,17),
     (-7,4,-12,-14,-11,8,-60,6,-49,25,-8),
     (-9,7,-14,-18,-3,-6,-26,-4,-10,6,-17),
     (-2,2,-4,0,-12,12,-38,5,-45,20,-7)],
    # 灰翼肃清：右肩蓄势，近侧翅膀带动横扫。
    [(9,5,14,6,-10,46,20,63,38,112,20),
     (-18,1,-20,-12,-39,-9,-34,-55,-76,-77,-25),
     (-13,6,-16,-14,-47,-23,-5,-62,-45,-101,-35),
     (-4,3,-5,-3,-14,-4,-7,-26,-25,-35,-8)],
    # 十字圣枪：收肘，架枪做直线突刺。
    [(8,6,7,-5,11,15,20,-25,-105,-76,10),
     (-16,1,-17,0,-15,34,-60,36,-83,78,-15),
     (-20,4,-20,-6,-12,29,-66,43,-92,85,-30),
     (-7,3,-5,0,-4,10,-26,17,-62,40,-6)],
    # 天秤终审：双手错落托起，两臂平衡后同步落下。
    [(2,-8,0,16,-14,14,-82,45,-137,93,38),
     (0,-14,0,13,-27,27,-68,69,-82,83,61),
     (0,5,-6,-14,-39,40,-36,37,-22,23,82),
     (0,0,0,0,-10,11,-17,18,-12,15,93)],
    # 裁决光环：抱胸蓄力，腾空振翼，双掌向外展开。
    [(0,9,-6,-26,14,-14,44,-44,117,-113,-25),
     (0,-17,2,20,-47,48,-74,72,-112,121,-70),
     (0,-13,1,17,-35,36,-83,88,-90,104,-103),
     (0,-3,0,7,-11,10,-28,32,-46,51,-62)],
]


def judge(r, skill, i):
    x = y = tilt = nod = left = right = elbow_l = elbow_r = halo = step = 0
    if skill == "idle":
        breath = sin(i*pi/3)
        y, nod, halo = 2*breath, -3*breath, 5*cos(i*pi/3)
        wl, wr = -4-4*breath, 4+4*breath
        elbow_l, elbow_r = -6*breath, 5*breath
    elif skill == "walk":
        step = sin(i*pi/4)
        y, tilt, nod = 3*abs(step), -5, step*4
        wl, wr = -11+step*6, 11-step*6
        left, right, elbow_l, elbow_r = 22*step, -22*step, 30*step-13, -25*step-8
    elif skill == "hit":
        force = 1-i*0.65
        x, tilt, nod = 6*force, 13*force, 19*force
        wl, wr, left, right = -28*force, 21*force, -33*force, 45*force
        elbow_l, elbow_r, halo = -18*force, 60*force, -20*force
    else:
        x,y,tilt,nod,wl,wr,left,right,elbow_l,elbow_r,halo = poses(VERDICT[skill], i)
    air = min(0, y)
    for part, angle in [("wing_l",wl), ("wing_r",wr)]:
        r.draw(part, angle, *attach(r,"body",part,tilt,x,y))
    stride = cos(i*pi/4) if skill == "walk" else 0
    r.draw("lining",tilt*.24,x*.6,y*.6)
    pen = ImageDraw.Draw(r.frame)
    ox, oy = r.origin
    for hip, knee, direction in [(50,48,-1),(67,84,1)]:
        a = (round(ox+hip+x*.7),round(oy+113+y))
        b = (round(ox+knee+x*.45+step*direction*13),round(oy+156+air-9*max(0,stride*direction)))
        pen.line([a,b],"#141416",12)
        pen.line([a,b],"#302d26",8)
        pen.line([a,b],"#484435",3)
    r.draw("boot_l", step*10, x*.45-step*13, air+min(0,stride)*9)
    r.draw("boot_r", -step*10, x*.45+step*13, air-max(0,stride)*9)
    r.draw("train", wr*.3+step*11, x, y)
    r.draw("skirt_l", -step*11+wl*.22, x, y)
    hx, hy = attach(r,"body","head",tilt,x,y)
    r.draw("halo", halo, hx, hy)
    for side, shoulder, elbow in [("l",left,elbow_l), ("r",right,elbow_r)]:
        arm, fist = "arm_"+side, "fist_"+side
        ax, ay = attach(r,"body",arm,tilt,x,y)
        fx, fy = attach(r,arm,fist,shoulder,ax,ay)
        r.draw(arm, shoulder, ax, ay)
        if side == "l":
            r.draw("body", tilt, x, y)
            r.draw("head", nod, hx, hy)
        if side == "l" and skill == 2 and 1 <= i <= 9:
            gx, gy = attach(r,fist,"lance",elbow,fx,fy)
            angle = radians((0,-73,-65,-54,-35,0,0,0,-9,-29)[i])
            ox, oy = r.origin
            def point(a, b):
                return (round(ox+25+gx+a*cos(angle)+b*sin(angle)),
                        round(oy+107+gy+b*cos(angle)-a*sin(angle)))
            pen = ImageDraw.Draw(r.frame)
            length = (0,30,46,55,61,63,63,63,55,34)[i]
            pen.line([point(-length,0),point(63,0)], "#714323", 5)
            pen.line([point(-length,0),point(63,0)], "#ffeb99", 2)
            pen.polygon([point(-length,0),point(19-length,-7),point(29-length,0),
                         point(19-length,7)], "#ffc962", "#864722")
            pen.line([point(-length,0), point(25-length,0)], "#fffee2", 3)
            pen.line([point(24-length,-12),point(24-length,12)], "#ffedbd", 3)
        r.draw(fist, elbow, fx, fy)


# 书脊独立于掌心悬浮，两面书页沿脊相向合拢。左手持笔，右手控书。
# 偏移、俯仰、头、双袖、笔、右腕、书位置、书角度、合页、冰幕。
SPELLS = [
    # 霜文封印：竖笔蓄势，向下点印。
    [(4,-8,5,12,-18,9,-58,22,-15,-21,21,14,9),
     (-7,6,-10,-19,-13,-6,92,-12,4,11,-8,3,-4),
     (-9,8,-12,-23,-6,-9,114,-20,12,19,-19,5,-7),
     (-2,2,-3,-6,-3,-2,53,0,5,8,-5,1,0)],
    # 冰页穿心：收起书页从头顶射向前方。
    [(7,2,6,4,11,15,-32,27,-34,-18,26,36,-7),
     (-12,-1,-13,-9,-23,-10,47,-26,-119,-6,65,41,18),
     (-9,3,-12,-12,-16,-4,55,-11,-138,10,74,39,12),
     (0,-2,0,7,5,12,17,33,-64,-17,50,24,6)],
    # 禁典十字：翻腕横笔，书立于前。
    [(3,-3,1,-9,18,-8,81,-31,-11,19,-53,19,-12),
     (-4,-9,-5,11,-16,19,-41,52,-100,22,0,0,7),
     (-3,-6,-6,6,-22,22,-49,66,-110,32,0,0,14),
     (0,0,1,3,-9,12,-15,34,-44,-14,-50,21,6)],
    # 零度书环：抬升后以书绕身一周。
    [(0,6,-4,-19,14,-8,37,-35,-4,58,62,30,-12),
     (0,-17,2,19,-21,22,-51,36,-129,92,134,4,22),
     (0,-20,0,17,-12,23,-66,53,-21,131,216,6,26),
     (0,-8,1,9,-5,11,-27,18,50,61,326,18,14)],
    # 霜钉标记：抬书，连点三次。
    [(0,-12,-2,16,-7,10,-25,48,19,-12,-36,10,6),
     (-4,0,-4,-4,-22,18,25,12,37,7,-20,5,9),
     (-6,4,-10,-11,-15,14,58,17,22,19,-11,12,14),
     (-4,2,-8,-8,-5,5,97,0,7,8,0,0,6)],
]


def scribe(r, skill, i):
    x = y = tilt = nod = left = right = wand = palm = bx = by = turn = fold = veil = step = 0
    if skill == "idle":
        breath = sin(i*pi/3)
        y, nod, wand = breath*2, 3*breath, 7*breath
        by, turn, fold, veil = breath*4, 5*cos(i*pi/3), 4*breath, 2*breath
    elif skill == "walk":
        step = sin(i*pi/4)
        y, tilt, nod = -2*abs(step), -5, 4*step
        sway = cos(i*pi/4)
        bx, by, turn = 3*sway, -6*abs(step), step*10
        left,right,wand,palm,veil = step*12,-step*8,step*25+sway*9,step*11,6+4*sway
    elif skill == "hit":
        x, tilt, nod, left, right, wand, palm, by, turn, fold, veil = [
            n*(1-i*.7) for n in (5,11,18,18,15,-34,45,-13,-29,31,17)]
    else:
        x,y,tilt,nod,left,right,wand,palm,bx,by,turn,fold,veil = poses(SPELLS[skill], i)
        if skill == 3 and i >= 9: turn = 326 + (i-9)*17
        if skill == 4 and i in (6,8): wand -= 31
    r.draw("veil_l",-veil,x,y)
    r.draw("veil_r",veil,x,y)
    r.draw("boot",step*4,x*.4-step*11,min(0,y))
    r.draw("lining",tilt*.5,x,y)
    r.draw("train",tilt*.42+veil*.27+step*3,x,y)
    r.draw("body",tilt,x,y)
    r.draw("head",nod,*attach(r,"body","head",tilt,x,y))
    for side, angle in [("l",left),("r",right)]:
        sleeve, hand = "sleeve_"+side, "hand_"+side
        sx, sy = attach(r,"body",sleeve,tilt,x,y)
        hx, hy = attach(r,sleeve,hand,angle,sx,sy)
        r.draw(sleeve, angle, sx, sy)
        r.draw(hand, palm if side=="r" else wand*.3, hx, hy)
        if side == "l":
            r.draw("wand",wand,*attach(r,hand,"wand",wand*.3,hx,hy))
    r.draw("page_l",turn-fold,bx,by)
    r.draw("page_r",turn+fold,bx,by)


def backing(r, piece, polygon, color):
    layer = Image.new("RGBA",r.parts[piece].size)
    ImageDraw.Draw(layer).polygon(polygon,color)
    layer.alpha_composite(r.parts[piece])
    r.parts[piece] = layer


def build():
    r = Rig("H04")
    r.pivots["body"] = (58,104)
    pivots = [(57,48),(59,25),(39,56),(87,53),(33,86),(90,84),
              (46,61),(68,58),(48,151),(84,151),(70,111),(48,105)]
    for (name, poly), pivot in zip(JUDGE.items(),pivots,strict=True):
        r.cut(name,poly,pivot)
    r.pivots["lance"] = (25,107)
    r.parts["lining"] = Image.new("RGBA",r.parts["body"].size)
    r.pivots["lining"] = (58,103)
    backing(r,"lining",[(46,94),(72,92),(91,157),(80,154),(78,165),
                       (64,143),(56,164),(51,148),(38,158)],"#161714")
    backing(r,"body",[(46,47),(62,45),(75,60),(69,86),(70,101),
                     (48,104),(39,73)],"#26231f")
    backing(r,"arm_l",[(38,68),(44,72),(38,91),(30,90)],"#342e21")
    backing(r,"arm_r",[(79,71),(95,74),(96,89),(83,90)],"#514d3d")
    r.build(judge,flip=True)
    r = Rig("H05")
    r.pivots["body"] = (53,119)
    pivots = [(103,28),(103,28),(21,103),(30,100),(94,60),(58,52),
              (44,75),(84,71),(47,65),(82,65),(55,194),(67,118)]
    for (name,poly),pivot in zip(SCRIBE.items(),pivots,strict=True):
        r.cut(name,poly,pivot)
    r.parts["lining"] = Image.new("RGBA",r.parts["body"].size)
    r.pivots["lining"] = (53,119)
    backing(r,"lining",[(61,116),(74,127),(81,162),(99,197),(84,199)],"#8baab8")
    backing(r,"lining",[(48,129),(60,104),(74,128),(86,193),(78,198),(53,198)],"#344e65")
    backing(r,"lining",[(59,105),(71,120),(82,180),(96,191),(96,197),(74,199),
                        (42,196),(46,153)],"#152536")
    backing(r,"body",[(54,42),(67,46),(86,68),(80,100),(68,118),
                      (43,109),(39,74)],"#253c51")
    backing(r,"veil_l",[(26,64),(41,50),(31,136),(23,134),(20,97)],"#b8e1ec")
    backing(r,"sleeve_l",[(28,94),(43,82),(42,138),(34,131)],"#233348")
    backing(r,"sleeve_r",[(78,73),(88,65),(94,71),(91,90),(82,91)],"#25394d")
    r.build(scribe,flip=True)


if __name__ == "__main__":
    build()
