"""Pack the ten open landscapes and eight boss battlefields for Godot."""
from pathlib import Path
import hashlib
import json
from PIL import Image
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'output/imagegen/fudi-open'
TARGET = ROOT / 'card-demo/assets/backgrounds/fudi'
# First road: previous/next gate; second road ends at the cross-ring gate.
# Other roads are accessible lanes to existing painted buildings and courtyards.
LAYOUTS = {
    'grove': dict(spawn=[.14,.50], sites=[[.25,.48],[.50,.27],[.80,.39]], door=[.29,.34], half_width=125,
        roads=[[[.08,.50],[.24,.50],[.50,.27],[.64,.40],[.92,.38]], [[.50,.27],[.50,.08]], [[.50,.80],[.53,.68],[.53,.51],[.50,.43],[.50,.27]], [[.29,.44],[.29,.34]], [[.24,.50],[.29,.44]]],
        obstacles=[[.36,.43,.12,.21],[.59,.63,.11,.14],[.12,.04,.26,.22],[.68,.07,.15,.18]]),
    'post': dict(spawn=[.14,.50], sites=[[.24,.50],[.49,.70],[.77,.27]], door=[.21,.30], half_width=130,
        roads=[[[.08,.50],[.24,.50],[.49,.70],[.77,.27],[.92,.50]], [[.49,.70],[.50,.92]], [[.24,.50],[.21,.40],[.21,.30]]],
        obstacles=[[.34,.17,.09,.27],[.59,.70,.12,.14],[.05,.05,.14,.20],[.62,.15,.08,.16]]),
    'quarry': dict(spawn=[.14,.50], sites=[[.25,.50],[.51,.26],[.77,.70]], door=[.76,.31], half_width=130,
        roads=[[[.08,.50],[.25,.50],[.51,.26],[.77,.70],[.92,.50]], [[.51,.26],[.50,.08]], [[.55,.33],[.68,.31],[.76,.31]], [[.76,.31],[.76,.42]]],
        obstacles=[[.35,.44,.11,.18],[.60,.73,.13,.11],[.68,.04,.18,.20],[.10,.12,.17,.13]]),
    'ruins': dict(spawn=[.14,.49], sites=[[.24,.49],[.50,.70],[.77,.25]], door=[.21,.40], half_width=130,
        roads=[[[.08,.49],[.24,.49],[.50,.70],[.77,.25],[.92,.49]], [[.50,.70],[.50,.92]], [[.24,.49],[.21,.40]], [[.21,.40],[.21,.51]]],
        obstacles=[[.35,.18,.10,.27],[.61,.67,.10,.18],[.04,.08,.15,.25],[.82,.12,.10,.20]]),
    'refuge': dict(spawn=[.14,.50], sites=[[.24,.50],[.50,.26],[.77,.70]], door=[.22,.34], half_width=130,
        roads=[[[.08,.50],[.24,.50],[.50,.26],[.77,.70],[.92,.50]], [[.50,.26],[.50,.08]], [[.24,.50],[.22,.43],[.22,.34]]],
        obstacles=[[.34,.45,.11,.17],[.62,.12,.10,.17],[.05,.05,.15,.23],[.57,.80,.13,.10]]),
    'wetland': dict(spawn=[.14,.49], sites=[[.25,.49],[.50,.13],[.77,.57]], door=[.62,.326], half_width=115,
        roads=[[[.08,.49],[.25,.49],[.50,.13],[.77,.57],[.92,.44]], [[.77,.57],[.68,.66],[.61,.77],[.52,.89]]],
        obstacles=[[.33,.43,.12,.20],[.78,.74,.13,.15],[.58,.04,.18,.20],[.06,.65,.10,.16]]),
    'causeway': dict(spawn=[.14,.46], sites=[[.25,.46],[.49,.68],[.78,.29]], door=[.275,.25], half_width=105,
        roads=[[[.08,.46],[.25,.46],[.47,.68],[.53,.68],[.78,.29],[.92,.47]], [[.25,.46],[.27,.08],[.43,.08]]],
        obstacles=[[.33,.18,.10,.25],[.63,.72,.16,.13],[.35,.18,.09,.22],[.12,.72,.15,.13]]),
    'kilnwood': dict(spawn=[.14,.48], sites=[[.24,.48],[.50,.17],[.77,.65]], door=[.66,.29], half_width=130,
        roads=[[[.08,.48],[.24,.48],[.50,.17],[.77,.65],[.92,.46]], [[.77,.65],[.50,.91]], [[.58,.31],[.66,.29]]],
        obstacles=[[.35,.43,.10,.13],[.57,.69,.10,.10],[.61,.03,.17,.19],[.10,.73,.18,.09]]),
    'archive': dict(spawn=[.14,.50], sites=[[.24,.50],[.50,.70],[.78,.25]], door=[.118,.255], half_width=130,
        roads=[[[.08,.50],[.24,.50],[.50,.70],[.78,.25],[.92,.48]], [[.24,.50],[.24,.09],[.50,.09]], [[.14,.50],[.14,.42],[.14,.34],[.118,.33],[.118,.255]]],
        obstacles=[[.34,.17,.10,.26],[.61,.68,.12,.18],[.025,.005,.17,.21],[.66,.10,.09,.14]]),
}


def pack(image, path):
    rgb = image.convert('RGB')
    rgb.save(path, lossless=True, method=4)
    with Image.open(path) as decoded:
        assert decoded.convert('RGB').tobytes() == rgb.tobytes(), path
    print(path.name, image.size, flush=True)


def arenas():
    folder = TARGET / 'arenas'
    folder.mkdir(exist_ok=True)
    # The generated atlas seams are a few pixels off the midpoint.
    for sheet, (name, y) in enumerate([('11_arenas-A', 510), ('12_arenas-B', 484)]):
        im = Image.open(SOURCE / (name + '.png'))
        assert im.size == (1536, 1024)
        for i in range(4):
            x0 = (0, 768)[i % 2]
            y0, y1 = ((0, y), (y, 1024))[i // 2]
            floor = im.crop((x0 + 4, y0 + 4, x0 + 764, y1 - 4))
            pack(floor.resize((768, 512), Image.Resampling.NEAREST), folder / f'H{4*sheet+i+1:02}.webp')


def interiors():
    folder = ROOT / 'card-demo/assets/fudi/interiors'
    sheets = {'13_halls-a': ['ruins', 'refuge', 'wetland'],
              '14_halls-b': ['causeway', 'kilnwood', 'snowridge']}
    for sheet, regions in sheets.items():
        atlas = Image.open(SOURCE / (sheet + '.png')).convert('RGB')
        assert atlas.size == (1536, 1024)
        for row, name in enumerate(regions):
            top = round(row * 1024 / 3) + 3
            bottom = round((row + 1) * 1024 / 3) - 3
            split = (top + bottom) // 2
            for x, suffix in [(0, ''), (768, '_inner')]:
                room = Image.new('RGB', (320, 144))
                for a, b, y, h in [(top, split, 0, 60), (split, bottom, 60, 84)]:
                    section = atlas.crop((x + 3, a, x + 765, b))
                    room.paste(section.resize((320, h), Image.Resampling.LANCZOS), (0, y))
                room.save(folder / f'{name}{suffix}.png')


def channel(art, region):
    # Reuse the very same channel shape as the five-unit collision field.
    import runpy
    routes = runpy.run_path(str(ROOT / 'pixel-art/fudi-routes/build.py'))
    paths = Image.open(ROOT / f'card-demo/assets/fudi/routes/{region}-paths.png')
    y, x = (np.indices(paths.size[::-1], dtype='f') + .5) * 5
    river = routes['river'](region, x, y)
    red, _, blue = np.asarray(paths).transpose(2, 0, 1)
    bank = np.maximum(red, blue)
    water = (river > -55) & (bank < 32)
    depth = np.minimum(river, 170) / 170
    rng = np.random.default_rng(22)
    def ripple(step):
        pattern = rng.standard_normal((paths.height//step, paths.width//(step*3))).astype('f')
        return np.asarray(Image.fromarray(pattern).resize(paths.size, Image.Resampling.BICUBIC))
    swell = ripple(6)
    grain = ripple(2)
    wave = (swell + grain * .52) * 6 + (grain > 1.65) * 26
    shoal = np.clip(depth + wave * .003, 0, 1)
    tone = np.array([50, 163, 157]) - shoal[..., None] * [35, 84, 59] + wave[..., None]
    tone[bank > 12] += [40, 28, 19]
    tone[bank > 23] += [82, 50, 41]
    edge = (river > -55) & (bank >= 32) & (bank < 46)
    tone[edge] = np.array([79, 79, 54]) + grain[edge, None] * 14
    tone[edge & (bank > 39)] += [85, 69, 43]
    layer = Image.fromarray(np.uint8(np.clip(tone, 0, 255)))
    mask = Image.fromarray(water | edge)
    art.paste(layer.resize(art.size, Image.Resampling.NEAREST), mask=mask.resize(art.size, Image.Resampling.NEAREST))


def passers():
    source = Image.open(SOURCE / '20_townsfolk.png').convert('RGBA')
    assert source.size == (1254, 1254)
    atlas = Image.new('RGBA', (256, 256))
    rows = [0, 310, 622, 936, 1254]
    for i in range(16):
        x, y = i % 4, i // 4
        tile = source.crop((x*314, rows[y]+2, (x+1)*314, rows[y+1]-2))
        bounds = tile.getchannel('A').point(lambda a: 255 if a >= 125 else 0).getbbox()
        art = tile.crop(bounds)
        art = art.resize((round(54 * art.width / art.height), 54), Image.Resampling.LANCZOS)
        art.putalpha(art.getchannel('A').point(lambda a: 255 if a >= 125 else 0))
        atlas.paste(art, (x*64+32-art.width//2, y*64+6))
    atlas.save(ROOT / 'card-demo/assets/fudi/passers.png')


def landscapes():
    records = {}
    for index, region in enumerate([*LAYOUTS, 'snowridge'], 1):
        source = SOURCE / f'{index:02}_{region}.png'
        art = Image.open(source).convert('RGB')
        assert art.size == (1536, 1024)
        if region in ('wetland', 'causeway'):
            channel(art, region)
        target = TARGET / f'{region}.webp'
        pack(art, target)
        if region in LAYOUTS:
            records[region] = dict(LAYOUTS[region], source=source.relative_to(ROOT).as_posix(),
                texture=f'res://assets/backgrounds/fudi/{region}.webp',
                source_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),
                sha256=hashlib.sha256(target.read_bytes()).hexdigest(), size=list(art.size))
    (TARGET / 'manifest.json').write_text(json.dumps(dict(version=1, maps=records), ensure_ascii=False, indent=2)+'\n', encoding='utf-8')


if __name__ == '__main__':
    landscapes()
    arenas()
    interiors()
    passers()
