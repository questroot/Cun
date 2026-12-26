"""福地野生药草，每行一味，三列依次是幼苗、长成和可采。"""
from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

ART = Path(__file__).resolve().parents[2] / 'card-demo/assets/fudi'
HERBS = ('bloodgrass', 'dewleaf', 'berry', 'wakeleaf', 'restflower', 'herb',
         'warmflower', 'moss', 'mint', 'rush', 'bitterroot')

INK = '#14222b'
SOIL = ('#442c31', '#80503b', '#c6884d', '#f4c67f')
LEAVES = ('#164136', '#27704c', '#64a348', '#accd58', '#e5ec89')
JADE = ('#16404b', '#1a6c60', '#31a085', '#82d594', '#e2ef9b')
RED = ('#761f3b', '#ce3340', '#ff7b4e', '#ffdb8c', '#fff5db')
DEW = ('#245780', '#258ba4', '#49d9da', '#a4f6de', '#fffde1')
GOLD = ('#9d3c2e', '#ed7026', '#ffb638', '#ffeb8b', '#fff6dc')
LILAC = ('#542450', '#90469c', '#d685dc', '#ffd3e0', '#fff5cd')


def leaf(s, green, x, y, u, v, width):
    """叶片从 (x, y) 伸向 (u, v)，沿叶脉分出受光面和暗面。"""
    dx, dy = u-x, v-y
    n = max(abs(dx), abs(dy))
    mx, my = x + round(.6*dx), y + round(.6*dy)
    a, b = round(-width*dy/n), round(width*dx/n)
    if a + b > 0:
        a, b = -a, -b
    s.line(x+1, y+1, mx-a+1, my-b+1, INK)
    s.line(mx-a+1, my-b+1, u+1, v+1, INK)
    s.polygon([(x, y), (mx-a, my-b), (u, v)], green[1])
    s.polygon([(x, y), (mx+a, my+b), (u, v)], green[2])
    s.line(mx+a, my+b, u, v, green[3])
    s.line(x, y, mx, my, green[0])
    if width > 1:
        s.line(mx, my, u, v, green[1])
        s.line(mx+a, my+b, mx+round(a/2), my+round(b/2), green[3])
    s.px(u, v, green[4])


def bud(s, x, y, ramp):
    s.ellipse(x-2, y-2, x+2, y+2, ramp[0])
    s.ellipse(x-2, y-2, x+1, y+1, ramp[1])
    s.line(x-1, y-2, x, y-2, ramp[3])
    s.line(x, y-1, x+1, y, ramp[2])
    s.px(x-1, y-1, ramp[4])


def blossom(s, x, y, ramp):
    for dx, dy in [(0, -3), (-3, -1), (3, -1), (-2, 2), (2, 2)]:
        u, v = x+dx, y+dy
        s.ellipse(u-1, v-1, u+1, v+2, ramp[0])
        s.rect(u-1, v-1, u, v, ramp[2])
        s.px(u-1, v-1, ramp[3])
        s.px(u+1, v, ramp[1])
    s.ellipse(x-2, y-2, x+1, y+1, ramp[0])
    s.rect(x-1, y-1, x, y, SOIL[3])
    s.px(x-1, y-1, ramp[4])


def plant(name, stage):
    s = Sprite(32, 32)
    green = JADE if name in ('bloodgrass', 'dewleaf', 'herb', 'mint', 'warmflower') else LEAVES
    # 幼苗留出摆动余量，根茎和碎石收在第 21 行以下。
    top = (13, 9, 5)[stage]
    w = (5, 8, 10)[stage]
    if name == 'moss':
        # 石缝里的苔毯逐渐蔓延，最后长出金色孢蒴。
        for x, y, width in [(15, top+5, w-3), (16-w//2, 18, 4), (18+w//2, 20, 4)]:
            s.polygon([(x-width, y+2), (x-1, y), (x+width, y+2), (x+width, 24), (x-width, 24)], '#2d3c44')
            s.polygon([(x-width, y+2), (x-1, y), (x+2, y+1), (x, 22), (x-width, 23)], '#516166')
            s.line(x-width+1, y+3, x-2, y+1, '#a6b691')
            if y < 17:
                s.line(x+2, y+4, x+width-1, y+5, '#516166')
                s.line(x+3, y+5, x+2, y+9, '#516166')
                s.line(x-width+1, y+7, x-1, y+5, '#a6b691')
                s.line(x+1, y+3, x-3, y+10, INK)
                s.line(x-1, y+9, x-4, y+9, INK)
            s.ellipse(x-width, y-1, x+width, y+4, green[0])
            for j in range(-width+1, width, 3):
                v = y + abs(j)//3
                s.ellipse(x+j-1, v-2, x+j+2, v+1, green[2])
                s.line(x+j-1, v-1, x+j, v-2, green[3])
            s.line(x+1, y+1, x+1, y+5, green[1])
        if stage == 0:
            # 苔毯贴石，只有两支嫩芽探入上方的风动层。
            leaf(s, green, 14, 17, 12, 13, 1)
            leaf(s, green, 15, 17, 17, 12, 1)
        elif stage == 2:
            for x, y in [(11, 8), (16, 6), (21, 8)]:
                s.line(x-1, y+5, x, y, green[1])
                s.line(x, y, x+1, y-1, SOIL[3])
    elif name == 'bitterroot':
        for side in (-1, 1):
            x = 16 + side*w
            leaf(s, green, 16, 19, x, top+2, 3)
            s.polygon([(15, 18), (18, 17), (19, 20), (x, 23), (x+side, 25), (15, 23)], SOIL[1])
            s.line(16, 18, x, 23, SOIL[2])
            s.line(16+side, 19, 16+side*3, 20, SOIL[3])
            s.line(16+side*4, 21, 17+side*6, 24, SOIL[2])
        leaf(s, green, 16, 19, 15, top-2, 3)
        s.line(14, 19, 14, 22, SOIL[3])
        s.line(13, 22, 12, 24, SOIL[2])
        s.line(16, 20, 15, 23, SOIL[0])
        s.line(18, 19, 22, 23, SOIL[2])
        if stage == 2:
            s.line(13, 18, 9, 20, SOIL[2])
            s.line(17, 18, 20, 19, SOIL[3])
            s.line(18, 21, 20, 23, SOIL[3])
            s.line(10, 22, 6, 24, SOIL[3])
    else:
        # 叶尖、宽度和花序分别画，成熟时保留本种生长方向。
        if name in ('bloodgrass', 'rush', 'wakeleaf', 'herb'):
            width = 1 if name == 'rush' else 2
            for x, y in [(16-w+1, top+3), (16+w-1, top+2), (14, top-1)]:
                leaf(s, green, 16, 24, x, y, width)
            if stage:
                leaf(s, green, 16, 24, 20, top, width)
        elif name == 'dewleaf':
            for x, y in [(16+w-4, top+1), (17-w, top+4), (17, top+9)][:stage+1]:
                leaf(s, green, 16, 23, x, y, 1)
                s.ellipse(x-5, y-3, x+4, y+3, green[1])
                s.ellipse(x-5, y-3, x+3, y+1, green[2])
                s.line(x-4, y-1, x-2, y-3, green[3])
                s.line(x-2, y-3, x+2, y-3, green[4])
                s.line(x, y, x+2, y+2, green[0])
                if stage == 2:
                    bud(s, x-1, y, DEW)
                    s.px(x+1, y+2, DEW[3])
                    s.line(x-4, y+1, x-3, y, green[3])
        else:
            s.line(16, 24, 15, top, green[1])
            for i in range(stage, -1, -1):
                y = 22-i*4
                width = 3 if name in ('berry', 'mint') else 2
                leaf(s, green, 16, y, 16-w+i, y-4, width)
                leaf(s, green, 16, y, 16+w-i, y-6, width)
        if name == 'berry':
            for x, y in [(12, top+4), (18, top+3), (16, top+9)][:stage+1]:
                s.line(15, top+3, x, y, green[2])
                s.ellipse(x-3, y-2, x+3, y+3, RED[0] if stage == 2 else green[0])
                bud(s, x, y, RED if stage == 2 else LEAVES)
                s.line(x-1, y-2, x+1, y-3, green[3])
                s.px(x+1, y+1, SOIL[3])
        elif name in ('mint', 'bloodgrass', 'rush'):
            ramp = {'mint': LILAC, 'bloodgrass': RED, 'rush': GOLD}[name]
            for x, y in [(15, top), (8, top+5), (23, top+3)][:stage+1]:
                s.line(16, 22, x, y, green[1])
                for i in range(1+stage):
                    u, v = x + (i%2), y + i*2
                    s.rect(u-1, v-1, u+1, v+1, ramp[0])
                    s.line(u-1, v-1, u, v, ramp[2] if stage == 2 else ramp[1])
                    s.px(u+1, v, ramp[1])
                    s.px(u-1, v-1, ramp[4] if stage == 2 else ramp[2])
        elif name in ('restflower', 'warmflower', 'wakeleaf', 'herb'):
            ramp = {'restflower': LILAC, 'warmflower': GOLD, 'wakeleaf': GOLD, 'herb': DEW}[name]
            x = 13 if name == 'wakeleaf' else 16
            s.line(16, 22, x, top+2, green[2])
            if stage == 2:
                for u, v in [(x+8, top+9), (x-8, top+7)]:
                    s.line(16, 20, u, v, green[1])
                    if name in ('restflower', 'warmflower'):
                        blossom(s, u, v, ramp)
                    else:
                        bud(s, u, v, ramp)
                blossom(s, x, top+2, ramp)
            elif stage == 1:
                bud(s, x, top, ramp)
    offset = HERBS.index(name)%3
    for sign in (-1, 1):
        if name != 'bitterroot':
            x = 16 + sign * (w + offset)
            leaf(s, green, 16, 23, x, 20-sign*offset, 1)
        if stage and name not in ('moss', 'bitterroot', 'rush'):
            leaf(s, green, 16, 23, 16+sign*(w-3), 16+sign, 2)
    if name == 'berry' and stage == 2:
        bud(s, 22, 13, RED)
        s.line(14, 6, 16, 6, green[3])
    if name == 'rush':
        for x, y in [(16-w, top+1), (16+w+1, top+3), (12, top+7)]:
            s.line(16, 23, x, y, green[2])
            s.px(x, y, green[4])
    if name not in ('bitterroot', 'moss'):
        s.line(14, 24, 17, 23, green[1])
        s.line(17, 23, 20, 22, green[2])
        s.line(16, 23, 18, 22, green[3])
        s.px(18, 22, green[4])
    s.outline(INK)
    soil = Sprite(32, 32)
    soil.ellipse(16-w, 22, 19+w, 27, (13, 19, 32, 110))
    soil.ellipse(16-w, 23, 16+w, 26, INK)
    soil.line(12, 25, 18, 26, SOIL[1])
    soil.line(18, 26, 21, 25, SOIL[2])
    soil.line(13, 25, 16, 25, SOIL[2])
    soil.px(13, 25, SOIL[3])
    for x in (16-w, 13+w):
        soil.rect(x, 24, x+2, 25, SOIL[0])
        soil.line(x, 24, x+1, 24, SOIL[2])
        soil.px(x, 24, SOIL[3])
    for x in (17-w, 15+w):
        s.px(x, 25, SOIL[1])
        s.px(x-1, 25, SOIL[3])
    return Image.alpha_composite(soil.composite(), s.composite())


if __name__ == '__main__':
    atlas = Image.new('RGBA', (96, 352))
    for row, name in enumerate(HERBS):
        for stage in range(3):
            tile = plant(name, stage)
            assert tile.getbbox()[3] == 28
            atlas.paste(tile, (32 * stage, 32 * row))
    atlas.save(ART / 'ecology/plants.png')
