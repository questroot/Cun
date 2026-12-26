"""Bake the short step with the same hand, helmet and weapon pivots as the melee poses."""
from functools import partial
from PIL import Image
from build import CELL, DIRS, DODGE, HERO, PALETTE, PREVIEW, axe, pose
from weapons import WEAPONS, forge, wield


def bake():
    PREVIEW.mkdir(parents=True, exist_ok=True)
    # Trim the empty high swing area. Feet stay at (112, 136) in every cell.
    atlas = Image.new("RGBA", (CELL[0]*16, 160*12))
    review = Image.new("RGB", (CELL[0]*6, CELL[1]*8), "#303d4e")
    for row, item in enumerate(("axe", *WEAPONS)):
        colors = Image.new("P", (1, 1))
        palette = bytes.fromhex("".join(c[1:] for c in PALETTE))
        draw = axe
        if item != "axe":
            weapon = forge(item[:3])
            draw = partial(wield, weapon=weapon)
            tones = sorted(set(c[:3] for c in weapon.get_flattened_data() if c[3]))
            palette += bytes(k for c in tones for k in c)
        colors.putpalette(palette)
        for sector, view in enumerate(DIRS):
            for frame in range(len(DODGE)):
                img = pose("dodge", sector, frame, draw)
                alpha = img.getchannel("A").point(lambda a: 255 if a >= 115 else 0)
                img = img.convert("RGB").quantize(palette=colors, dither=Image.Dither.NONE)
                x, y, r, b = alpha.getbbox()
                assert min(x, y-40, CELL[0]-r, 200-b) >= 2, (item, view, frame, alpha.getbbox())
                index = (row * 8 + sector) * 4 + frame
                atlas.paste(img, (index%16*CELL[0], index//16*160 - 40), alpha)
                if frame == 1:
                    review.paste(img, (row*CELL[0], sector*CELL[1]), alpha)
    review.save(PREVIEW / "dodge-review.png")
    packed = atlas.convert("RGB").convert("P", palette=Image.Palette.ADAPTIVE, colors=255)
    packed.putpalette(bytes(packed.getpalette()).ljust(768, b"\x00"))
    packed.paste(255, mask=atlas.getchannel("A").point(lambda a: 255-a))
    packed.save(HERO / "fudi-dodge.png", transparency=255)
    assert Image.open(HERO / "fudi-dodge.png").info["transparency"] == 255


if __name__ == "__main__":
    bake()
