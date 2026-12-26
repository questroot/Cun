"""Rooted 32px growth stages in fudi_material_art.HERBS order."""
from pathlib import Path
import sys

from PIL import Image, ImageColor, ImageDraw, ImageEnhance, ImageFilter

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ART = Path(__file__).resolve().parents[2] / 'card-demo/assets/fudi'
HERBS = ('bloodgrass', 'dewleaf', 'berry', 'wakeleaf', 'restflower', 'herb',
         'warmflower', 'moss', 'mint', 'rush', 'bitterroot')

SOIL = ('#273030', '#4f4434', '#7f6642', '#aa8550')
LEAVES = ('#142f2d', '#234738', '#376643', '#548341', '#84a045', '#b6c85c', '#e3da84')
COOL = ('#1b4f4d', '#277865', '#4b9b7c', '#71c7a7', '#b9e9cd')
RED = ('#652835', '#a13048', '#d54e50', '#fe9160', '#ffda87')
BLUE = ('#397688', '#45b6b2', '#86e5cf', '#ecf1ce')
GOLD = ('#9e4628', '#d87934', '#fab84c', '#fff097')
LILAC = ('#523757', '#875881', '#bd83bd', '#efbeea')
FLOWERS = (RED, BLUE, RED, GOLD, LILAC, BLUE, GOLD, (), LILAC, GOLD, GOLD)


BLOOMS = {
    'bloodgrass': [(11, 7), (16, 9), (10, 12), (20, 10), (15, 14)],
    'dewleaf': [(18, 7), (14, 10), (11, 16), (21, 16)],
    'berry': [(13, 12), (16, 11), (18, 13), (15, 15)],
    'wakeleaf': [(11, 8), (7, 11), (19, 11), (13, 18)],
    'restflower': [(10, 12), (15, 9), (20, 12)],
    'warmflower': [(13, 8), (9, 11), (19, 11)],
    'mint': [(15, 9), (12, 12), (22, 10)],
    'rush': [(16, 9), (13, 11), (23, 10)],
}


def crown(name, row, stage):
    if name == 'bitterroot':
        source = Image.open(ART / 'fine/herbs/bitterroot.png')
        im = source.crop(source.getbbox())
        im = im.crop((0, 0, im.width, round(im.height * 0.71)))
    else:
        source = Image.open(ART / f'fine/plants/{name}.png')
        side = source.height
        im = source.crop((side * stage, 0, side * (stage + 1), side))
        im = im.crop(im.getbbox())
        if name != 'moss':
            im = im.crop((0, 0, im.width, im.height - 15))

    h = (12, 15, 18)[stage]
    w = min(22, round(h * im.width / im.height))
    im = im.resize((w, h), Image.Resampling.LANCZOS)
    rgb = ImageEnhance.Brightness(im.convert('RGB')).enhance(1.1)
    detail = rgb.filter(ImageFilter.UnsharpMask(radius=1, percent=75, threshold=10))
    rgb = Image.composite(detail, rgb, im.getchannel('A').point(lambda a: 255 if a > 231 else 0))
    palette = Image.new('P', (1, 1))
    colors = SOIL + LEAVES + COOL + FLOWERS[row]
    palette.putpalette([v for c in colors for v in ImageColor.getrgb(c)])
    leaf = rgb.quantize(palette=palette, dither=Image.Dither.NONE).convert('RGBA')
    leaf.putalpha(im.getchannel('A').point(lambda a: 255 if a >= 88 else 0))
    # Keep the roots anchored while breaking the symmetry of the source paintings.
    lean = (-2, 3, 1, -3, -1, 2, -1, -2, 2, 3, -2)[row]
    crown = Image.new('RGBA', (32, h))
    for y in range(h):
        shift = round(lean * (1 - y / h) ** 2)
        crown.paste(leaf.crop((0, y, w, y + 1)), (16 - w // 2 + shift, y))
    return crown


def plant(name, row, stage):
    im = Image.new('RGBA', (32, 32))
    d = ImageDraw.Draw(im)
    x = 16
    w = 4 + stage * 2
    d.polygon([(x-w, 24), (14, 22), (21, 23), (x+w+4, 24),
               (x+w+2, 26), (19, 27), (14, 27), (x-w-1, 25)], '#17243071')
    d.polygon([(x-w, 24), (13, 22), (19, 23), (x+w, 25), (19, 26), (12, 25)], SOIL[0])
    d.line((12, 24, 20, 25), SOIL[1], 2)
    leaf = crown(name, row, stage)
    im.alpha_composite(leaf, (0, 25 - leaf.height))

    if name == 'bloodgrass' and stage == 0:
        d.line((14, 13, 14, 14), RED[2])
    if stage == 2:
        if name == 'restflower':
            for u, v in [(11, 13), (15, 10), (20, 13)]:
                d.line((u+1, v+1, 16, 20), LEAVES[1])
                d.line((u, v, 15, 19), LEAVES[3])
        for u, v in BLOOMS.get(name, ()):
            colors = FLOWERS[row]
            d.point((u+1, v+1), colors[0])
            d.point((u-1, v), colors[-2])
            d.point((u, v+1), colors[-2])
            d.point((u, v), colors[-1])
        if name == 'restflower':
            for point in BLOOMS[name]:
                d.point(point, GOLD[-1])
        if name == 'bitterroot':
            for u, v in [(9, 9), (14, 8), (19, 10), (10, 14)]:
                d.line((u, v, u+1, v+1), LEAVES[4])
                d.point((u, v), LEAVES[5])
            d.line((14, 17, 15, 20), GOLD[2])

    # Each colony has a few leaves at ground level and a broken edge of stones.
    for side, step in ((-1, row % 4), (1, (row + 2) % 5)):
        u = x + side * (w - 1 - step)
        v = 25 - (row + side) % 2
        d.line((u, v, u + side * 4, v - 3), LEAVES[1], 2)
        d.line((u - side, v, u + side, v - 4), LEAVES[2])
        d.line((u + side * 2, v - 2, u + side * 4, v - 3), LEAVES[4])
        d.line((u, v - 2, u + side, v - 4), LEAVES[5])
        u += side * 3
        v += step % 2
        d.line((u-1, v, u+1, v), SOIL[1])
        d.point((u-1, v-1), '#b2a883')
        d.point((u, v-1), '#807961')
        d.point((u+side*2, v-1), SOIL[2])
    u = 11 + row % 5
    d.line((u, 26, u+2, 26), SOIL[2])
    d.point((u-1, 26), SOIL[3])
    d.line((u+2, 25, u+4, 24), LEAVES[3])
    d.point((u+4, 24), LEAVES[5])
    return im


if __name__ == '__main__':
    atlas = Sprite(96, 352)
    for row, name in enumerate(HERBS):
        for stage in range(3):
            tile = plant(name, row, stage)
            assert tile.getbbox()[3] == 28
            atlas._img().paste(tile, (32 * stage, 32 * row))
    out = ART / 'ecology/plants.png'
    out.parent.mkdir(exist_ok=True)
    atlas.save_png(out)
