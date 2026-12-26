"""Fudi's stone path lantern. Light centre (16, 19), ground anchor (16, 48)."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
PALETTE = {
    "#": "#20202b", "s": "#303944", "t": "#415861", "g": "#617b7c",
    "l": "#94aca0", "a": "#c8d0b0", "b": "#523037", "c": "#884433",
    "d": "#b37640", "e": "#e3a454", "f": "#ffce76", "r": "#f57727",
    "o": "#ffa832", "y": "#ffdf77", "w": "#fff8cc",
}
LANTERN = """
               ##
              #fe#
             #efed#
             #decb#
              #db#
            ##dfed##
          ##eggtstss##
 #      ##aedglgtsttts##      #
 #e#  ##lgdegtggststtsgt##  #d#
 #fd##llgdegtggggtstttscts##dd#
  #deeggedgltgtgtstttsttdsded#
   #cdeeeeffffeeeddddddddcbb#
    ##bbbccddddddeeddccbbb##
      #bdbrreooooooorrcdb#
      #beborcrryyyyrrcocb#
      #bdbooodoyyyyodrocb#
      #bdbroodoyyyyodrocb#
      #bdbooydoywwyodyocb#
      #bebooydoywwyodyocb#
      #bebooydywwwwydyocb#
      #bebooydywwwwydyocb#
      #bdbooydywwwwydyocb#
      #bdbooodoywwyodrocb#
      #bdbrordoyyyyodrocb#
     ##ddcbbcrroooorrbbcd##
    #geddeeeeeffffeeeeeeddc#
    #ltgggddeeeeeeeedddttsb#
     #tssbbbbccccccbbbbssb#
      ##tgldggggggggdttt##
        #stttdggggdttss#
         ##ssbcsscbss##
          #lggeffegts#
          #ttsdccdsts#
          #lgttggtsts#
          #lgtgttgtts#
          #ggtsssstts#
          #tgtsttstss#
          #tgtsttstss#
          #tgttggttss#
         #ggttttttssts#
        #lggeeddddeetss#
       #tssbbccccccbbsss#
      #agglgggggggggtttss#
     #lgttttttttttstttssss#
    #lggggglgggggggggttttss#
    #tgtsttttgttttttttsssss#
     ##stttsssssssssssss###
       ##################
"""

if __name__ == "__main__":
    lamp = Sprite(32, 48, palette=list(PALETTE.values()))
    for y, row in enumerate(LANTERN.strip("\n").splitlines()):
        for x, pixel in enumerate(row):
            if pixel != " ":
                lamp.px(x, y, PALETTE[pixel])
    lamp.save_png(ROOT / "card-demo/assets/fudi/lantern.png")
    preview = ROOT / ".local/lighting"
    preview.mkdir(parents=True, exist_ok=True)
    lamp.save_png(preview / "lantern-6x.png", scale=6)
