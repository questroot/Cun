"""Cut original artwork at joints and bake pixel-aligned frames facing right."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

from finish import finish
from layers import save_layers

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "card-demo/assets"
SIZE = (288, 280)


class Rig:
    def __init__(self, name):
        self.name = name
        body = Image.open(ASSETS / "characters/bosses" / f"{name}.png").convert("RGBA")
        finish(name, body)
        self.parts = {"body": body}
        self.pivots = {"body": (body.width // 2, body.height)}
        self.origin = (144 - body.width // 2, 250 - body.height)

    def cut(self, name, polygon, pivot):
        body = self.parts["body"]
        mask = Image.new("L", body.size)
        ImageDraw.Draw(mask).polygon(polygon, fill=255)
        piece = Image.new("RGBA", body.size)
        piece.paste(body, mask=mask)
        body.paste((0, 0, 0, 0), mask=mask)
        self.parts[name] = piece
        self.pivots[name] = pivot

    def draw(self, name, angle=0, x=0, y=0):
        layer = Image.new("RGBA", SIZE)
        layer.paste(self.parts[name], self.origin)
        px, py = self.pivots[name]
        layer = layer.rotate(angle, center=(px + self.origin[0], py + self.origin[1]),
                             translate=(round(x), round(y)), resample=Image.Resampling.NEAREST)
        self.layers[name] = layer

    def pen(self, name):
        self.layers[name] = Image.new("RGBA", SIZE)
        return ImageDraw.Draw(self.layers[name])

    def build(self, animate, flip=False):
        frames = []
        for action, count in [("idle", 6), ("walk", 8), ("hit", 2)] + [(s, 12) for s in range(5)]:
            for i in range(count):
                self.layers = {}
                animate(self, action, i)
                if flip:
                    self.layers = {name: ImageOps.mirror(layer) for name, layer in self.layers.items()}
                frames.append(self.layers)
        save_layers(self.name, frames)
