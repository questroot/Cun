"""Fudi road pottery. Two 24x24 poses, six 8x8 chips and a ground shadow."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ROOT = Path(__file__).resolve().parents[2]
CLAY = {
    "#": "#281c2c", "s": "#602f3a", "t": "#a44a37",
    "o": "#d97343", "a": "#f8b366", "w": "#fff0ba",
}
POT = """
         ######
       ##wwaaaa##
      #wassttttao#
     #awss###sssat#
     #ao########ot#
      #wwa####aat#
       #oawaaoot#
   #####sttsssts#####
  #aoo#oawaaaooots#ot#
 #a# #owwaaooooots# #t#
 #o #oaaaoooooootts# s#
 #t #aaaooooooootts# s#
  #s#waoooowwooootos##
   #oowaaowttwotaots#
   #tooawwtootaaaots#
   #tooooowttatttsss#
    #tooooowwoottts#
    #tttooooootttss#
     #ssttttttttss#
      ##ssttttss##
      #toosssstss#
       ##oottts##
         ######
"""
CHIPS = [
    ["  ###", " #waas#", " #ott#", "  #s#"],
    ["    #", "  #ao#", " #wot#", " #ots#", "  #s#"],
    [" ###", " #aot#", "  #ts#", "   ##"],
    ["  ##", " #ao#", " #ts#", "  ##"],
    ["  #wa#", " #ot#", " #s#"],
    ["  #", " #a#", " #s#"],
]

if __name__ == "__main__":
    sheet = Sprite(64, 32, palette=list(CLAY.values()))
    for y, row in enumerate(POT.strip("\n").splitlines(), 1):
        assert len(row) + row.index("#") == 24, f"Off-centre silhouette at row {y}"
        for x, pixel in enumerate(row):
            if pixel != " ":
                for offset in [0, 24]:
                    sheet.px(offset + x, y, CLAY[pixel])
    crack = [(13, 6), (13, 7), (12, 8), (11, 9), (12, 10),
             (12, 11), (11, 12), (10, 13), (9, 14), (9, 15), (8, 16),
             (9, 17), (10, 18), (9, 19), (13, 11), (14, 11), (15, 12),
             (16, 13), (17, 13), (18, 13), (19, 14)]
    for offset, color in [(23, "w"), (24, "#")]:
        for x, y in crack:
            sheet.px(offset + x, y, CLAY[color])
    for i, chip in enumerate(CHIPS):
        for y, row in enumerate(chip):
            for x, pixel in enumerate(row):
                if pixel != " ":
                    sheet.px(48 + (i % 2) * 8 + x, (i // 2) * 8 + y + 2, CLAY[pixel])
    for y, half in enumerate([5, 7, 8, 8, 7, 5], 25):
        sheet.line(12 - half, y, 11 + half, y, CLAY["#"])
    sheet.save_png(ROOT / "card-demo/assets/fudi/pots.png")
    output = ROOT / ".local/pots"
    output.mkdir(parents=True, exist_ok=True)
    sheet.save_png(output / "pots-8x.png", scale=8)
    sheet.save_silhouette(output / "silhouette.png")
    sheet.stats()
