"""福地地物。每格 48×48，地面锚点 (24, 40)，光从左上落下。"""

from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
INK = {
    "#": "#191d2c", "s": "#2c3247", "t": "#425267", "g": "#64848d",
    "l": "#9fc6bc", "a": "#e5dcbe", "w": "#fff9da",
    "b": "#45212c", "c": "#853a30", "d": "#b76030", "e": "#e39434",
    "f": "#ffd268", "m": "#19534d", "n": "#549650", "h": "#c4db65",
    "r": "#b6432e", "o": "#f17029", "y": "#ffae38", "z": "#ffe875",
    "u": "#17576a", "v": "#1ba886", "i": "#86eece",
    "j": "#472e62", "k": "#8150ad", "p": "#c582e3", "q": "#ffd4f6",
}

RESOURCES = {
    "wood": """
             ecbb
           feefddbc
        ceeddcbccdc
      deeeddccbeedcb
   eeedddcccbeecccb#
  fzzfecccbdeebcccb
 wfecdfdbfffeccbbb#
 afcfeebefzzfecbdccb
 effedfbfedcefdbcccb
  efffbafcfeedbcbbb#
   bccbfeeccfbbbc##
       beeffebcb#
        bccb##
""",
    "fiber": """
          h
    h     nh    h h
     nh  hhnh  h nh
     hhn  hnm nhnhm
  h   nnm hnm nhnm h
  hhnm nhmnm nhnmmn
   nhhnnhnmnnnnmm
    mmnhhmnnnhnm
       eefzzedc
       ffeeddcb
       cdefefcb
      mnhnmnnm#
    hnnmnnhnnnm
   nhnnmmnhnmnmn
   mm#mmmnnmm#mn
       ##m#
""",
    "ore": """
       tlg
     glaawlg
    llgggllts   gt
    ggtttgtts  llag
  gggttsssts#lgatss
 lalgttslgtgttglgts
 tgtsstlwaagttssss#
 sstsstggllgstt##
  ###stttgssstggts
     #ssssss##sts#
       #####
""",
    "crystal": """
          q
         qpk
        qppkj
        wqpkj
        qpkjj    p
  qk    qppkj   qpk
  pqkj  wppkj  qpkj
   qpkj qpkjj ppkj
   wppkjqpkjjqpkjj
    qpkjppkjqpkjj
    pppjkkjjpkjj
     jkkjkjjjjj#  g
   gtjjjkpjjj# tggs
   sssttggtttsss##
     ##stssss#
""",
    "iron": """
        wa
    aawwallt
  tggla#lgt  gl
  lllggggtcgaags
  ggecttssawallts
  tcttsslalllgtes
  sststlgglllgtcs
   ##sglwagttcs#
     sgggctsss#
      stts#
      sss#
""",
    "copper": """
      eeeeed
    efzzzzfedb
  cffedcccddefc
  zfcc####cdefec
 cfc  cefffecdeb
 cec cfzfeddefec
  dc ecbb#cdefdc
  bceec##cdfedcb
   bcefefefedccb
    bcdefedccbccb
      bbbbb#   feb
""",
    "resin": """
        h  hn
   hn   n nnn hn
    nnn nmnmmnm
   hhnmnbbmbb
      ccdeecdc
     ceddeeccec
    cdeeffebcccb
   cdcbwzyycbccdc
   edbcwzyyobdcb
  dccboyyoodbccb
  bcbbooodbcfffcb
  bcffcccbcyyyoc
   cycbbbdcoodb
    bb  bbcb#
""",
    "sand": """
        ee
       fzfd
     efwzfefc
    efffeeefedc
   efedeeeefeddb
 eefffeddecddeddc
 dfedeeedddccddccb
  cdedccdccccebb#
   bbccbb###  ef
       ##
""",
    "paper_ash": """
       glt
   lawawagt  lgg
   aafrccltgaltg
  gawffrrlggalgst
  lawfrccgggllgt
  aafrrltttgltts
 twallllgssgtsts
 tggggttssllgggss
 sgttssgtttggss#
  ssssglggtsss#
    ##tggtss# ss
       ####
""",
    "memory_sand": """
            i
      i   viwi
     viv  viivu
    ivvu  vvvviu
   viwuviivvuuvuu
   ivuiawviuuvvuuu
  uuvviiivvuvuuus#
 uuviaivvuuvvuss
 suuvviuuvuusss   i
  ssuuvuusss    uv
    ssss#      s
""",
    "spirit_stone": """
        glg
      glawalt
    glaltglgts
    lgggffgtts
   tlggfpqfgtts
   tgjfqwpjftts
  tggteqqpjjtts#
  tgttjepkfjtss#
  stgttjfetsss#
   sttttsssss#
    #ssssss## gts
     #####    ss
""",
}

STOVE = """
    ssssssssssssssssssssssssss
   glllawllllagtglllallgglllgts
  ggggggttggggggggtgggggttgttts#
  tddddecbcedddcbdddecbccdcctss#
  tddddccbcddccccddcccbbcccctss#
  tccbbbccbbbbbbbbbbbbbbbbbbsss#
  teedcbdddecbbb######bbbbccsss#
  tddcbbbb###gglaaaaaalgt##bsssb
  tccbb##gllggttttttttgglg##ssbb
  tcc##ggttss########sssttgg##sdb
  s##sggtss#nceffoedfecn#sstgt#db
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
  bdedcbdc#croyoyrc#dcbbdcscbbs#
  bddccbdc#royzyozr#ccbbdcssss#
  bbcccccb#oyzzwoor#bbbbbbss#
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
    tfzeeeeeed
   gtllggggggts
  gllaltggtttgts
eaggtgttgtttttttge
 dfzeeeefedeeefec
  bccddcccdccccb
  bdbbbbbbbbbbcb
  bfwwafbfwwaab
  bfaaccbaccfacb
  baaafabaaaafcb
  bafccabacffaeb
  bafafabaaarrcb
  beeeddcfaarrcc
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
  deefzeeeeeedeedb
  befeeddddffddceedb
  bezbcddddefzfddcdeddb
  bddccdefffzzffycddccb
  becddddcdeffedcccdcb
  bccddcccbefebccccb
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
    ground = Sprite(48, 48)
    x = 24 - radius
    end = 24 + radius
    ground.ellipse(x, 36, end + 3, 43, (24, 30, 39, 96))
    ground.ellipse(x + 2, 37, end + 1, 42, (29, 25, 31, 168))
    if index % 3 == 0:
        paint(ground, ["  dd", " ccb", "bb"], x, 39)
        paint(ground, ["  n", "mnm"], end - 2, 40)
        ground.line(20, 43, 22, 42, INK["n"])
    elif index % 3 == 1:
        paint(ground, [" hn", "mnnm", " bmm"], x, 39)
        ground.line(end - 2, 42, end, 42, INK["c"])
    else:
        paint(ground, ["   g", " tgtss", "ss#"], end - 4, 39)
        ground.line(x, 41, x + 2, 40, INK["d"])
        ground.line(18, 42, 19, 43, INK["b"])
    sprite = Sprite(48, 48)
    rows = art.strip("\n").splitlines()
    paint(sprite, rows, 24 - max(map(len, rows)) // 2, bottom + 1 - len(rows))
    if lit:
        paint(sprite, FLAME.strip("\n").splitlines(), 15, 23)
    sprite.outline(INK["#"])
    return Image.alpha_composite(ground.composite(), sprite.composite())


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
