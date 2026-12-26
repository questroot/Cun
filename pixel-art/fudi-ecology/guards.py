"""福地石灵。帧序为待机 6、行走 8、蓄力 4、攻击 4、受击 2、碎裂 4。"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw
sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
# Cold cut stone, gilded ridges, vermilion silk and two shades of jade.
PALETTE = {
    "k": "#181623", "s": "#292940", "t": "#3a465b", "u": "#517582",
    "i": "#80acac", "l": "#c9d8bc", "g": "#fff7dc",
    "b": "#5c292a", "c": "#985329", "d": "#db8737", "e": "#ffbc52", "f": "#ffe69a",
    "r": "#77192f", "v": "#d23b37", "x": "#20b2b0", "y": "#95fff0",
}
CURSED = dict(PALETTE, k="#170e25", s="#301a41", t="#50316c", u="#794a9c",
              i="#ac74cf", l="#edc7ff", x="#fc5aa7", y="#ffe79c",
              r="#64204a", v="#bd316a")


# Parts face right, slightly toward the viewer. X is the centre, Y the top edge.
def stamp(x, y, rows, flip=False):
    rows = rows.splitlines()
    width = max(map(len, rows))
    for dy, line in enumerate(rows):
        for dx, c in enumerate(line):
            if c != " ":
                at = width - 1 - dx if flip else dx
                ink.point((x + at - width // 2, y + dy), palette[c])


def stroke(c, width, *points):
    ink.line(points, palette[c], width)


def ribbon(x, y, tip):
    path = [(x, y), (x - 6, y + 1), (x - 11, y - 1), (x - 16, y + tip), (x - 19, y + tip - 2)]
    stroke("k", 5, *path)
    stroke("r", 3, *path)
    stroke("v", 1, *[(u, v - 1) for u, v in path])
    stamp(x - 15, y + tip - 2, "fe\n d\n d\n e")
    stamp(x - 19, y + tip - 4, """ vv
 vvv
  rvv
   r
 vvr
rr""")


def foot(x, y, far=False):
    stamp(x, y - 6, """  tttss
 ututs
 idcccb
 sssstss
 ttuuttss
stttttttss
 kkkkkkkk""" if far else """  uittt
 liluit
 feddccb
 sttuttu
 iiluiiius
uuttttttsss
 kkkkkkkkk""")


def fist(x, y, far=False):
    stamp(x, y - 5, """  utttss
 iuutttss
 eddccccb
 cbbbcbbk
 ltuiuuttt
 ettuttstu
 ttsststss
  sskssks
   kkkk""" if far else """   liiuts
  feeeedd
 dbcceecbc
 cdffyfddc
 kbbcecbbk
 lisliisit
 iluiuutiu
 utstutstt
 tsstsstsk
 skkskksk
   kk  kk""")
    if windup:
        stamp(x, y - 3, "efgfe\n efed" if not far else "efd\n b")


def mask(x, y, blink, rage):
    # The cheek plates frame a dark slit. An open jaw survives the 2x world view.
    stamp(x, y, """       iiill
     liuuieeutt
   iiuuttdefcttt
  iluutscfygecut
 liuttscefyxecst
 edcccdedegedddc
 iefeebkstdskbccb
 ciedskkkkkkkkkks
 ueccskkkktkkkkkk
 iedctukkkstukkks
 tdcbtilliiuuttt
 tbbtsufktuutkft
   ststkkstsskkc
    kssttilluts
       sstsss""")
    if not blink:
        stamp(x + 3, y + 8, "eggf   gf\n ff    e" if rage else "xyyy   yx\n xy    x")
    if rage:
        stamp(x + 2, y + 2, " e\nege\n e")
    if cursed:
        stamp(x, y - 4, """l        g        l
ii      iyi      iu
 uit    iyu    iiu
 liiu  iyyyt  iius
  ixiuiuygyuiuiyu
   tiideeeedditu
    tcbccdcccbt
     tbtfttbt""")
    else:
        stamp(x - 6, y - 2, """f
ge
 fe    l
  ed  lii
  fedtiu
   dccc
   bbbc""")
        stamp(x + 7, y - 1, """   f
  ed
 dc
cb""")


def sentinel(pose=None):
    # Bend at the knees, lift the near fist above the crest, then drive it down.
    bx = (0,) * 14 + (-1, -2, -3, -3, 4, 5, 3, 1, -4, -2, -2, -3)
    by = (0, -1, -1, -1, 0, 0, 0, -1, -2, -1, 0, -1, -2, -1,
          1, 0, -1, -1, 3, 4, 2, 1, 1, 2, 3, 7)
    x, y = 32 + bx[frame], 44 + by[frame]
    near, far = gait(0), gait(4)
    fx, fy = ((-9 + far[0], -9 + far[1]) if frame < 14 else
              [(-12,-11),(-14,-16),(-13,-23),(-11,-28),(14,-7),(11,-6),(4,-7),(-5,-8),
               (-13,-13),(-10,-8),(-10,-6),(-12,-6)][frame - 14])
    hand = (x + 11, y - (14 if windup else 10) - fall)
    if pose:
        dx, dy, fx, fy, hx, hy = pose
        x, y = 32 + dx, 44 + dy
        hand = (x + hx, y + hy)
    arm = (x + fx, y + fy - fall)
    foot(38 + far[0], 41 + far[1], True)
    foot(27 + near[0], 44 + near[1])
    ribbon(x - 4, y - 17, wave)
    stroke("s", 7, (x + 5, y - 19), hand)
    fist(*hand, True)
    stamp(x, y - 22, """    iuuiillt
  iluutuututtstt
 ilutttssssttuuts
 iuutsssstuuutttt
 utssuuttttstttss
 ttttvvvvvvrrrbb
 tttsrvdddfcddrb
 utusrvccegebcsst
 iuuurrrdcfdttutt
 sttttrvrbcbtutt
 ffeeddcedeedddc
 cbcccbfxyfecbbb
 iittttcefdtttit
 litustrrbsttiut
 iiiittrvrssuitt
 utssrrrvvrbuuts
  ssk  rvbkssss
       cbk""")
    mask(x + 2, y - 31, blink, windup)

    sx = x + (1 if frame in (18, 19, 20) or fx > 4 else -7)
    stroke("s", 7, (sx, y - 17), arm)
    stroke("u", 4, (sx, y - 18), arm)
    stroke("i", 1, (sx, y - 20), (arm[0], arm[1] - 2))
    stamp((sx + arm[0]) // 2, (y - 17 + arm[1]) // 2 - 3, """  liiu
 iuuutt
iuedecut
utcecbt
 ttbss
  tss""")
    stamp(sx - 1, y - 23, """     illi
   lliuutt
  feeeeeddc
 edcbuuttttb
 culiittuutb
 suutttiusts
  dedceedcs
   bbcbbbs
     kkk""")
    fist(*arm)


def monk(reload_frame=-1):
    # Pin the robe hem to the stepping leg. The right sleeve carries a loose rock.
    lift = [0, -1, -2, -2, -1, 0, 0, -1, -2, -1, 0, -1, -2, -1,
            1, 0, -1, -2, 2, 3, 2, 1, -1, 1, 3, 8][frame]
    x = 32 + ((-1,-2,-3,-3,4,5,3,1,-4,-1,-2,-3)[frame - 14] if frame >= 14 else 0)
    y = 44 + lift
    if reload_frame >= 0:
        y += [1, 3, 4, 2, 0, -1][reload_frame]
    dx, dy = gait(0)
    foot(36 - dx, 41 + gait(4)[1], True)
    foot(28 + dx, 44 + dy)
    ribbon(x - 4, y - 18, wave - 1)
    stamp(x + 2, y - 22, """    rvrvvvrr
  iuuurvrrdid
  uttudrrcttts
  ststcdduttuss
  stuustrvtitts
   sutscdssttt
   edeefffeddc
   bbcceyecbbc
  iuusudfdvttus
  uutsutucrvsttt
 iuuttutudcvrsttts
 iuustttuecrrstsss
luutttssufdrrtststt
iuutttssudddbvttttts
fddtttttebsdcvutttec
cceeeeefebcdddeeedcs
  bccbcbk  bbbccbb
   sss       ss""")
    stamp(x + 2, y - 27, """  iiuuutt
 luuttsssss
 utskkkkkkks
 tskkkkkkkkk
  skkkkkkkk
  ttskkkks
  cevvrvvr
  rrvrrrbb
  rrbbbbb""")
    if not blink:
        stamp(x + 3, y - 23, "fggf  gf" if windup else "xyyx  yx")
    # Glazed tiles, an inset jewel and a tipped-up eave.
    stamp(x + 1, y - 36, """             f
            fge
            cdb
          ilfedu
        ilufeuccus
      iluteeuutdcist
    ilutsefuitsudctutt
 gfeeiiefuttttttudcttcccdf
  dfeeedcccbedddbdccccced
   bccfeeeeefggfeeeeeddc
      bbbbbbbbbbbbbbb
          kkkkkkk""")
    hx, hy = (11, -14) if frame < 14 else [
        (13,-14),(14,-19),(15,-25),(14,-30),(18,-16),(16,-12),
        (14,-11),(10,-12),(12,-18),(10,-14),(12,-9),(11,-7)][frame - 14]
    if reload_frame >= 0:
        hx, hy = [(13,-10),(14,-7),(14,-6),(15,-9),(13,-12),(11,-14)][reload_frame]
    hx, hy = x + hx, y + hy - fall
    elbow = (x + 10, (y - 14 + hy) // 2)
    stroke("s", 7, (x + 5, y - 17), elbow, (hx, hy))
    stroke("t", 5, (x + 5, y - 17), elbow, (hx, hy))
    stroke("u", 2, (x + 5, y - 18), (elbow[0], elbow[1] - 2), (hx, hy - 2))
    stamp(*elbow, """ iuut
 ituuts
 tustsd
 uddcb
 cb""")
    stamp(hx, hy - 3, """ lii  iu
 lluuiiutt
  iuutttts
  feeddcb
   bbbbc""")
    if frame < 18 and reload_frame not in (0, 1):
        stamp(hx + 1, hy - 8 + (0 if windup else wave // 2), """  liii
 lfgfiut
 iiyxutt
 uuxutt
  ttts""")
    stamp(x - 5 + dx // 2, y - 20, """  liui
 liluuut
 iiutttut
 utstttuut
 ittssstuts
 tuttttttts
 ttssttfedc
 sutteecbuu
  eedcbblit
   bbbuiutt
    sutts
     ssk""")
    stamp(x - 8, y - 25, """fe
 c
 f
efe
 c
 v
vvr
r r""")


def qilin(brake=-1):
    # Lower the neck and tuck the front feet before a four-beat gallop.
    y = 44 + [0,-1,-1,-1,0,0,0,-1,-2,-1,0,-1,-2,-1, 0,1,2,2,-1,1,1,-2,-2,1,3,5][frame]
    x = 32 - (frame - 13 if windup else 4 if frame == 22 else 0)
    if brake >= 0:
        x += [2, 1, -1, -3, -2, 0][brake]
        y += [1, 3, 4, 2, -1, 0][brake]
    for i in (1, 3, 0, 2):
        dx, dy = gait((i * 2) % 8)
        if 18 <= frame <= 21:
            dx, dy = [(6,-4),(1,-1),(-6,-1),(-2,-5)][(i + frame) % 4]
        lx, ly = [21, 25, 39, 42][i], 44 - (i % 2) * 2
        if windup and i == 2:
            dx = [1,-2,-4,-2][frame - 14]
        if brake >= 0:
            dx = [4,6,6,4,2,0][brake] * (1 if i >= 2 else -1)
        stroke("s", 5, (lx, y - 13), (lx + dx, ly - 3 + dy))
        stroke("t", 2, (lx, y - 13), (lx + dx, ly - 3 + dy))
        if i % 2 == 0:
            stroke("u", 2, (lx + 1, y - 13), (lx + dx + 1, ly - 3 + dy))
            stamp(lx + dx, ly - 10 + dy, """ lll
idfet
utect
 ttt""")
        foot(lx + dx, ly + dy, i % 2)
    tip = y - 21 + wave
    tail = [(x - 11, y - 13), (x - 17, y - 11), (x - 21, y - 14),
            (x - 20, tip), (x - 16, tip - 1), (x - 16, tip + 3), (x - 18, tip + 3)]
    stroke("s", 5, *tail)
    stroke("u", 3, *tail)
    stroke("i", 1, *[(tx, ty - 1) for tx, ty in tail])
    stamp(x - 18, y - 14, "fe\ndc\ncb")
    stamp(x - 20, tip, " f\nfye\n e")
    ribbon(x - 1, y - 19, wave - 1)
    stamp(x - 3, y - 24, """     l      l    i
    li     li   li
   ilui  slii  liu
  iliuutiilluuliuus
 lueeffdiuutffedduiuu
iudcbccdiffecccbliiuii
utcuuutbceyxecstluuiuus
tdliiuutuceecssttuuttts
tciuuttutcbbtsiuutttstt
 ucstsuiuiissuitstsutts
  tuddddddecdddeiuuttus
  ttsttstbcbtssttusssts
    tsstss   ksstutss
       ss     sssss""")
    hy = y - (22 if windup or 18 <= frame <= 21 else 26)
    hx = x + (13 if 14 <= frame <= 21 else 10)
    if brake >= 0:
        hy += [5, 7, 6, 3, -2, 0][brake]
    stamp(hx - 9, hy + 3, " v\nvvr\nrrrv\nrrrvv\n  rrvv\n   rdf")
    stamp(hx, hy, """  i       g
  li     feu
   iuiiledu
 luliiluucce
 iiutttuexyecb
 uutsudeeffeutt
 liufeddcccbtttu
 iedcbttkkkkkutt
 cdcsiutukkkkstiil
 idcuuuttssustuutts
 tcbuuststuedctsssk
  btvriuttekfkkfkk
   svvrecuukskkt
  trrrvebcsttts
    rrfb  sss
      d
      f""")
    if windup or 18 <= frame <= 21:
        stamp(hx + 8, hy + 2, """         g
      fffe
    feede
  ededdc
 cddcb
 bb""")
    else:
        stamp(hx + 5, hy - 5, """      g
     fg
    fee
   fed
  fedc
 fedd
 edc
 cb""")
    if not blink:
        stamp(hx + 3, hy + 8, "fggf" if windup else "xyyx")


def rubble():
    for i, x in enumerate([-17, -12, -6, 1, 8, 14]):
        h = [8, 4, 14, 15, 6, 9][i] if frame == 26 else i % 3 + 1
        stamp(x + 32, 39 - h, """  ilu
 liuui
iuuttt
ttttss
 ssks""")
        stamp(x + 30, 33 - 2 * h, "d\nc" if i % 2 else "ui\nts")
    stamp(34, 37, """  itt  c
 tutuuttt
ueecdduituu
ttudebbbttts
 sksstukts""")
    stamp(27, 40, "vvvr\n rrrrvr")


def gait(phase):
    if not 6 <= frame < 14:
        return 0, 0
    return [(3,0),(2,0),(0,0),(-2,0),(-3,0),(-2,-2),(0,-3),(2,-2)][(frame - 6 + phase) % 8]


# Body, near fist and far fist offsets. Three approach poses precede each hit.
STANCES = [
    # Hammer both fists down.
    [(-1,0,-11,-16,12,-16), (-2,-1,-9,-25,11,-25), (-2,-2,-5,-32,9,-32),
     (4,3,13,-7,19,-7), (4,5,12,-7,18,-8), (3,4,10,-8,16,-9), (2,3,6,-9,14,-10),
     (1,1,1,-12,13,-12), (0,0,-5,-12,12,-12), (0,0,-9,-9,11,-10)],
    # Twist the torso back for a straight punch.
    [(-1,0,-12,-14,12,-13), (-2,1,-15,-16,14,-14), (-3,2,-17,-14,14,-15),
     (4,0,21,-17,8,-11), (4,0,20,-17,8,-11), (3,-1,16,-17,10,-13), (2,-1,9,-16,12,-14),
     (0,0,2,-14,13,-15), (-1,1,-4,-10,12,-12), (0,0,-9,-9,11,-10)],
    # Low guard into a rising uppercut.
    [(0,1,-9,-10,12,-15), (-1,3,-8,-8,12,-17), (-2,4,-6,-7,12,-18),
     (4,-1,16,-22,10,-11), (3,-3,13,-31,9,-13), (2,-3,8,-33,9,-11), (1,-2,4,-29,11,-11),
     (0,-1,-3,-23,12,-13), (-1,0,-8,-15,13,-12), (0,0,-9,-9,11,-10)],
]
BRACE = [(1,1,-5,-8,11,-10), (0,2,-4,-11,10,-13), (-1,2,3,-16,13,-17),
         (-1,1,4,-18,15,-17), (0,0,-3,-14,13,-14), (0,0,-9,-9,11,-10)]


def outlined(sprite):
    sprite.outline(palette["k"], diagonals=True)
    return sprite.composite()


if __name__ == "__main__":
    sheet = Image.new("RGBA", (64 * 28, 52 * 4))
    for row, draw in enumerate([sentinel, monk, qilin, sentinel]):
        cursed = row == 3
        palette = CURSED if cursed else PALETTE
        for frame in range(28):
            sprite = Sprite(64, 52)
            ink = ImageDraw.Draw(sprite._img())
            blink = frame == 4 or frame >= 22
            windup = 14 <= frame <= 17
            fall = max(0, frame - 23) * 3
            wave = ([1, 0, -1, -2, -1, 0][frame] if frame < 6 else
                    [0, -1, -2, -1, 0, 1, 2, 1][(frame - 6) % 8])
            if frame < 26:
                draw()
            else:
                rubble()
            sheet.paste(outlined(sprite), (frame * 64, row * 52))
    output = ROOT / "card-demo/assets/fudi/ecology"
    sheet.save(output / "guards.png")

    # Top three rows: field recovery. Bottom three: cursed guard techniques.
    extra = Image.new("RGBA", (64 * 10, 52 * 6))
    frame = fall = 0
    for row in range(6):
        cursed = row >= 3
        palette = CURSED if cursed else PALETTE
        for i in range(10 if cursed else 6):
            sprite = Sprite(64, 52)
            ink = ImageDraw.Draw(sprite._img())
            blink = i == 1 and not cursed
            windup = cursed and i < 5
            wave = [0, -2, -3, 0, 2, 1, -1, -2, -1, 0][i]
            if row == 0:
                sentinel(BRACE[i])
            elif row == 1:
                monk(i)
            elif row == 2:
                qilin(i)
            else:
                sentinel(STANCES[row-3][i])
            extra.paste(outlined(sprite), (i * 64, row * 52))
    extra.save(output / "guard-moves.png")
