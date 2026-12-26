"""Six 32 px seals for the boss telegraphs, in H01–H06 order."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

# Half-patterns are reflected at the centre. The curling wave is asymmetric.
SWORD = """
              HG
             HGG
             GAS
              SS
      H       AG
      HG      GG
       HGA    SS
        HGGA  HG
        SHHHGGHH
       GHGGGHGAA
      AAS   SGAS
           AGGHH
           GHGAH
     H      HGAH
    HGH     HGAH
     H      HGAS
            HGAS
         G  HGAS
         HA HGAS
          AAHGAH
          SAHGAH
           SHGAH
             HAG
             HAG
              HG
              HG
               H
"""
STAG = """
      H
     HA    H
     HA    HA
     AS    HA
     AS    AS
  H  AAS  HAA
  H   HAAAAS
  HA   HAAS
  HA   AAS
  HA   AAS    H
  HAA  HAS   HA
  SHAASHAA   HA
    HAAAAAA HAA
     SHHAASAAA
       SHAAAS
   HG    HASS HG
   HGAAS  HAS GG
    HAAASHHAGHGG
     SSAASAGGGGH
        SHHGGAHH
          SAHHAA
           SAASH
           HAAAH
           SAAHH
            HAAH
             HAG
              HG
"""
WAVE = """
             HG
        HG  HHHG   HHHHHGG
        HH  SSA GHHHHHHHHHGG
         S   HHHHHHHAAAAAHHHG
           HHHHAAAAAAAAAAASHHG
     HG   HHAAAAAHHHHAAAASHHGA
     HH  HHAAAAHGGGGGHHAAASHH
     AS HHAAAHG       HGAASSA
       HHAAGH          GASS
      HHAAG            GG
     HHAAA
    HGAAA   HG          HA
   HGHAA   HGH         GHAA
  HGAAA   HGA         HGHAA
  GGAAA   HAA       HHHAAAAS
  AGAAA  HGAA    HHHAAAAAAAS
  AGAAAA HGAAAHHHAAAAAAASSS
   SAAAAGGAAAAAAASSSHHGG
    SAAAAAAAAASSSHHG
      SSAAAAAAHHH      HHHG
         SSHHH    HHHHHAAASS
      HHHHHH  HHHHHAAAAAS
   HHHHAAAAHHHHAAAAASS
    SSAAAAAAAAAAASS
        SSSSSSS
"""
WING = """
               H
              HG
               H
  H
  HG          HG
  HHG        HGG
  HHHG        HG
   SHHGG       G
   SHHHHGG   HHH
  H  SGHHHG HHGG
  HGG  SGGG HGAS
   HHGG  SG HGAS
   SHHHGG SHGAAS
    SGGHHGGGAGH
   H   SSGGAAGHA
   HGG  SAAAGHGA
    HHGGGAAGHGGH
     SHHAAAGHG H
      SSAGHGG  H
     HGGGGG  H G
      SSS  HGG G
         HHHG  A
          GG   A
              HG
               H
"""
FROST = """
               H
            H  H
            GA H
             HHG
     H        HA
     GH      GHH
     AGHH  HG  HH
  HH  HHHHHG   GG
   GHHHGGH    HG
    AAGGAHG  HGG
       GAAGHHGAH
      HG  HAGAHH
      GA  GAASGH
          HGSHAS
"""
BELL = """
              HG
             HGG
            HG
            HG
         HHHHGGG
        HGGGGGGG
         SSAAASS
       HHGGGGGGG
      HHGGGAAAAG
     HHGGAAAAAAG
      HGAA  HAAA
   H  HGA   HGAA
  HG  HGA  HGGGA
  GA  HGA HGGHHG
  GA  HGA  HGGGA
   A  HGAA  HGAA
      HGAA  HAAA
      HGGAAAAAAG
     HHGGGAAAAGG
     SSAAASSSSSS
    HHHGGGGGGGGG
   HHGGGGGGGGGGG
   GGAAASSSSSSSS
    SSSS
             HGG
              GA
              SA
"""

seals = [
    (SWORD, "#a82a49", "#ff303a", "#ff8043"),
    (STAG, "#117052", "#46ed8b", "#d5ff7b"),
    (WAVE, "#2252ae", "#18bdf3", "#85feff"),
    (WING, "#ba591d", "#ffa424", "#ffde65"),
    (FROST, "#6350cb", "#9690ff", "#97f4ff"),
    (BELL, "#a13e22", "#f37c23", "#ffce55"),
]

sheet = Image.new("RGBA", (192, 32))
for i, (pattern, shadow, body, bright) in enumerate(seals):
    colors = {"H": "#ffffdf", "G": bright, "A": body, "S": shadow}
    glyph = Image.new("RGBA", (32, 32))
    pen = ImageDraw.Draw(glyph)
    rows = pattern.strip("\n").splitlines()
    if pattern == FROST:
        rows += rows[::-1]
    for y, row in enumerate(rows, (33 - len(rows)) // 2):
        for x, pixel in enumerate(row):
            if pixel == " ":
                continue
            pen.point((x, y), colors[pixel])
            if pattern != WAVE:
                pen.point((31 - x, y), colors[pixel])
    outline = Image.new("RGBA", glyph.size, "#451327")
    outline.putalpha(glyph.getchannel("A").filter(ImageFilter.MaxFilter(3)))
    sheet.paste(Image.alpha_composite(outline, glyph), (32 * i, 0))

target = Path(__file__).resolve().parents[2] / "card-demo/assets/effects/boss-areas"
target.mkdir(exist_ok=True)
sheet.save(target / "sigils.png")
