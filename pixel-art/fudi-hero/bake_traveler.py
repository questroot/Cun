"""Build the Fudi-only traveler, gear channels and all animation sheets."""
import json
from itertools import chain
from pathlib import Path
from PIL import Image
from traveler import pose
from weapons import WEAPONS, forge

HERO = Path(__file__).resolve().parents[2] / "card-demo/assets/characters/hero"
MELEE = ("slash", "rise", "cross", "slam", "spin")
ACTIONS = (*MELEE[:3], "cast", *MELEE[3:], "bow", "thunder", "dragon")


def frame(kind, direction, index, weapon=None):
    image = pose(kind, direction, index, weapon)
    if kind == "dodge":
        image = image.crop((0, 40, 224, 200))
    x, y, right, bottom = image.getbbox()
    assert min(x, y, image.width - right, image.height - bottom) >= 2, (kind, direction, index, image.getbbox())
    return image


def walks(weapon):
    yield frame("idle", 2, 0, weapon)
    for direction in range(8):
        for step in range(8):
            yield frame("walk", direction, step, weapon)


def moves(kinds, weapon=None):
    for kind in kinds:
        for direction in range(8):
            for step in range(6):
                yield frame(kind, direction, step, weapon)


def save(name, columns, rows, frames, height=224):
    sheet = Image.new("RGBA", (columns * 224, rows * height))
    for i, image in enumerate(frames):
        sheet.paste(image, (i % columns * 224, i // columns * height))
    assert (i + 1) in (columns * rows, 305)
    sheet.save(HERO / (name + ".png"))
    print(name, i + 1, flush=True)


if __name__ == "__main__":
    weapons = {name: forge(name[:3]) for name in WEAPONS}
    save("fudi-traveler", 13, 5, walks(None))
    save("fudi-attacks", 16, 27, moves(ACTIONS))
    save("fudi-dodge", 16, 12, (frame("dodge", d, i, weapon)
         for weapon in (None, *weapons.values()) for d in range(8) for i in range(4)), 160)
    for name, weapon in weapons.items():
        save(name, 17, 18, chain(walks(weapon), moves(MELEE, weapon)))
    # Direction columns. Stand, four stops, two pivots, eight sprint frames, blink and inhale.
    for name, weapon in (("base", None), *weapons.items()):
        poses = [frame("motion", d, i, weapon) for i in range(7) for d in range(8)]
        poses += [frame("run", d, i, weapon) for i in range(8) for d in range(8)]
        poses += [frame("idle", d, i, weapon) for i in (2, 5) for d in range(8)]
        save("fudi-motion-" + name.split("-")[0], 8, 17, poses)
    anchors = {"feet": [pose("walk", d, i).info["feet"] for d in range(8) for i in range(8)]}
    (HERO / "fudi-anchors.json").write_text(json.dumps(anchors, separators=(",", ":")) + "\n", encoding="utf8")
