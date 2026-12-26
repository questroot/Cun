"""福地地物。每格 48×48，地面锚点 (24, 40)，光从左上落下。"""

from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
INK = {
    "#": "#20232e", "s": "#323948", "t": "#46596a", "g": "#688589",
    "l": "#9fbab0", "a": "#d2d9bc", "w": "#fff1c2",
    "b": "#492d30", "c": "#794134", "d": "#ac6840", "e": "#da9753",
    "f": "#f3c67a", "m": "#385349", "n": "#728447", "h": "#b9bf66",
    "r": "#b6432e", "o": "#f17029", "y": "#ffae38", "z": "#ffe875",
    "u": "#236064", "v": "#369c97", "i": "#80ded0",
    "j": "#424271", "k": "#7562a0", "p": "#ae8ccf", "q": "#f1c6e5",
}

RESOURCES = {
    "wood": """
           ccbb
         deeddcbc
      cdeedccbbbdc
    bedddccbcddedc#
  beffecccbdeebccb#
 baffefdbeedccbbb#
 bedccebecb#bcccdcb
 bfdcedbfdeccbbcccb
  bddcbffeccbbcccb#
   bbbafdefbccbbb#
      bfcedcbb##
       bddb##
        ##
""",
    "fiber": """
       m        h
    n  nh    h nh
     hnnh   hnnhn
     nhhnm nhnhn
 hhn  nhnmnhnnm
  nnhnmnhmnmnm
    nhhmnnnnm#
      effedc#
     beedcc#
     nhnmnn#
   hnnmnnhnm
  nnnmmnhnmnn
  mm#mmnnmm#mn
      ##m#
""",
    "ore": """
      stggls
     glllagts
    llgggttts  tls
    ggttstsss tgats
  gggttsstt#sglgsss
 glgttssgtgttssst#
 tgtsstllagts#ss#
 sstsstggtsstt##
  ###stttssstgts
     #sssss##ss#
       ####
""",
    "crystal": """
         j
        pkj
       qppkj
       qppkj   j
  k    wppkj  pkj
 qpkj  qpkjj ppkj
  qpkj qpkkjqpkj
  pppkjppkjqpkjj
   qppjpkjjpkjj
   pkpkjkkjkj#
    jkkjkjjj#  g
  gtjjjj#j# tggs
  sssttgtttss##
    ##stsss#
""",
    "iron": """
        ag
    laaallt
  tggla#lgt  gl
  lllggggtcglags
  gggcttssaallgts
  tcttsslaggagtcs
  sststlgglllgccs
   ##sgllagttcs#
     sgggctsss#
      stts#
      sss#
""",
    "copper": """
      ccccc
    ceffffecb
  cefecccddecb
  efcc####cdedb
 cecb cefffecdb
 cecbefdcccdedb
  dcbecb###cedb
  bccedcccedccb
   bcddeeedccbb
     ccccdccbccb
      bbbbb#   deb
""",
    "resin": """
        h  hn
   hn   n nnn hn
    nnn nmnmmnm
   hhhmnbbmbb
      ccdeecdc
     ceddeeccec
    cdeeffebcccb
   cdcbwzyycbccdc
   edbczzyyobdcb
  dccboyyoodbccb
  bcbbooodbcfffcb
  bcffcccbcyyyoc
   cycbbbdcoodb
    bb  bbcb#
""",
    "sand": """
       ddec
      efweedc
     efafefedc
    efeeefedecb
  eeefeeddecddcb
 efeeeddcedddccdc
 cddddeedddccccbb
  ccddccccccbb#
   bbccbb##  de
       ##
""",
    "paper_ash": """
       ggt
   llaaaagt  lgg
   aafdccltgaltg
  gawffdflggalgst
  laffdccgggllgt
  aafdfltttgltts
 twallllgssgtsts
 tggggttssllgggss
 sgttssgtttggss#
  ssssglggtsss#
    ##tggtss# ss
       ####
""",
    "memory_sand": """
           v
         vuiv
     v  viivu
    ivu  vvvvu
   vivuiivvuuuu
   ivuiawvuuuvvuu
  uuvviiivvuvuuus
 uuviaivvuuvvuss
 suuvviuuvuusss  i
  ssuuvuusss   uv
    ssss#     s
""",
    "spirit_stone": """
       tggt
     glallgts
    glggggktts
   tlgjkkkgtts
   tgjpqpkjtts
  tggjqqpkjtts#
  tgttjkkjttss#
  stgttjttsss#
   stttsssss#
    #sssss## gts
     ####    ss
""",
}

STOVE = """
    ssssssssssssssssssssssssss
   glllagllllagtgllllllgglllgts
  ggggggttggggggggtgggggttgttts#
  tddddecbcedddcbdddecbccdcctss#
  tddddccbcddccccddcccbbcccctss#
  tccbbbccbbbbbbbbbbbbbbbbbbsss#
  teedcbdddecbbb######bbbbccsss#
  tddcbbbb###gglaaaaaalgt##bsssb
  tccbb##gllggttttttttgglg##ssbb
  tcc##ggttss########sssttgg##sdb
  s##sggtss#cceffededccb#sstgt#db
 ##tc#ggts#cdeddefeeedncb#sttg##b#
 #stt#llgttssbccdddccbsssttggt#ss#
  ###sggllggtttssssstttgglgtts###
  agg#tggggglllaaaaaallgggtss#ts#
 lgggt#tgggtttttgggttttttsss#ttss#
 ggggtt#sttttttssssssssssss#ggts#
 tttgggg###ssssssssssss###gggtss#
 sggggggggg############ggggtstts#
 seddedcbddeedcccdddecbcdccsbccs#
 sdddcccbdccbbbbbbcccbcccctsbbs#
  bbbbbbbcb#cccccc#bbbbbbbssccs#
  bdedcbdc#crbobrrc#dcbbdcscbbs#
  bddccbdc#royyrozr#ccbbdcssss#
  bbcccccb#oyzrroor#bbbbbbss#
   bcbddcbbrrcccrcbbddccb##
    bbbbbbbbbbbbbbbbbbbb#
"""

HEARTH = """
      ttgtts glgtts
   gglgttss#tgggts#ggts
  tgttsstgbbbcbccbsttss
  ss##ccceecbbbdeddcb##
 glgtbdddccbbdedccbbbglts
 tggsbbbccdeedccbbb#stggs
 stss#ddeedccbcddedc#tts#
  #tggbbccbbbbbccbbbgtss
   gllgts##gllgttgllgts#
   tgggttsggggttsttts#
    ssstssstttss##ss#
       ##  ####
"""

FLAME = """
         r
        or
       yor
      oyor   o
   o  oyyr  or
   ro ozyor yor
  ryooyzyoooyr
  ryyozzyyoyyr
  oyzzzzzyzyor
  oyyzzwzzzyor
   ozzwwwzyyr
   royzzzzyor
    oryyyoor
     rrorrr
"""

NOTICE = """
    teeeeeeeed
   gtllggggggts
  gllgltggtttgts
eaggtgttgtttttttge
 defeeeeeedeeeedc
  bccddcccdccccb
  bdbbbbbbbbbbcb
  befefddefffdcb
  befccddafccfcb
  bffefdeffeffcb
  befccddafcffcb
  befffddefccfcb
  bdeddccdeeeecc
  bbbbbbbbbbbbb#
  beedddeddddccb
  bccb######bcc#
  roorb     bdc#
 rorbcb     bdc#
 r bcdb     bcc#
   bdc#     bcc#
  tgltss   tggts
  sggtts   stgss
   ss##     ss#
"""

SIGN = """
        bb
       efdc
       bdc#
       bec#
   bbbbbccbbbbbbb
  deefeeeeeeddeedb
  bedeeddddeeedceedb
  bedbcddddeffddcdeddb
  bddccddddefeddcdddccb
  becddddccdddddcccdcb
  bccddcccbcccbccccb
   bbbbbccbbbbbbb#
      uivvvub
   uiviivvvuu
  viivuuvubvu
 uivu  becc uvv
 viuu  becc  uiv
 iu    bdc#  uvv
       bed#   vu
       bdc#    u
       bdc#
       bec#
      nbcc#
    nhngggts ng
    mmggttssgmms
     ss#ss##mm
"""


def paint(sprite, rows, x, y):
    for dy, row in enumerate(rows):
        for dx, token in enumerate(row):
            if token != " ":
                sprite.px(x + dx, y + dy, INK[token])


def prop(index, art, radius, bottom, lit=False):
    sprite = Sprite(48, 48)
    x = 24 - radius
    end = 24 + radius
    sprite.ellipse(x, 36, end + 3, 43, (24, 30, 39, 96))
    sprite.ellipse(x + 2, 37, end + 1, 42, (29, 25, 31, 168))
    if index % 3 == 0:
        paint(sprite, ["  dd", " ccb", "bb"], x, 39)
        paint(sprite, ["  n", "mnm"], end - 2, 40)
        sprite.line(20, 43, 22, 42, INK["n"])
    elif index % 3 == 1:
        paint(sprite, [" hn", "mnnm", " bmm"], x, 39)
        sprite.line(end - 2, 42, end, 42, INK["c"])
    else:
        paint(sprite, ["   g", " tgtss", "ss#"], end - 4, 39)
        sprite.line(x, 41, x + 2, 40, INK["d"])
        sprite.line(18, 42, 19, 43, INK["b"])
    rows = art.strip("\n").splitlines()
    paint(sprite, rows, 24 - max(map(len, rows)) // 2, bottom + 1 - len(rows))
    if lit:
        paint(sprite, FLAME.strip("\n").splitlines(), 15, 23)
    return sprite.composite()


if __name__ == "__main__":
    cells = [prop(i, art, 9, 41) for i, art in enumerate(RESOURCES.values())]
    cells += [prop(11, STOVE, 16, 41), prop(12, HEARTH, 12, 42, True),
              prop(12, HEARTH, 12, 42), prop(14, NOTICE, 8, 41), prop(15, SIGN, 8, 41)]
    image = Image.new("RGBA", (48 * len(cells), 48))
    for i, cell in enumerate(cells):
        image.paste(cell, (48 * i, 0))
    target = ROOT / "card-demo/assets/fudi/ecology/props.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target)
