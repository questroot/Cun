"""Pack named, ordered boss parts. Each pose keeps the original foot anchor."""
import json
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi/boss-motion"


def outline(frame, color):
    image = Image.new("RGBA", (144, 140))
    for layer in frame.values():
        image.alpha_composite(layer)
    rim = Image.new("RGBA", image.size, color)
    rim.putalpha(image.getchannel("A").filter(ImageFilter.MaxFilter(3)))
    rim.alpha_composite(image)
    return Image.alpha_composite(Image.new("RGBA", image.size), rim)


def save_layers(key, frames, outline_color=None, foot=(144, 250)):
    assert len(frames) == 76
    unit = 2 if outline_color else 1
    pieces = {}
    poses = []
    for layers in frames:
        if outline_color:
            # Keep the one-pixel outer contour on its own part without outlining inside seams.
            alpha = Image.new("L", (144, 140))
            for layer in layers.values():
                alpha = ImageChops.lighter(alpha, layer.getchannel("A"))
            outside = ImageChops.invert(alpha)
        pose = []
        for name, layer in layers.items():
            if outline_color:
                rim = Image.new("RGBA", layer.size, outline_color)
                rim.putalpha(ImageChops.darker(outside, layer.getchannel("A").filter(ImageFilter.MaxFilter(3))))
                rim.alpha_composite(layer)
                layer = rim
            box = layer.getbbox()
            if not box:
                continue
            x, y, right, bottom = box
            assert x > 0 and y > 0 and right < layer.width and bottom < layer.height, (key, name, len(poses), box)
            crop = layer.crop(box)
            part = (crop.size, crop.tobytes())
            pieces.setdefault(part, crop)
            pose.append([name, x * unit - foot[0], y * unit - foot[1], part])
        poses.append(pose)

    # Height-sorted rows with a transparent one-pixel gutter. Reused parts share a rect.
    width = 2048
    rects = {}
    x = y = row = 1
    for part, crop in sorted(pieces.items(), key=lambda item: -item[1].height):
        if x + crop.width >= width:
            x, y, row = 1, y + row + 2, 0
        rects[part] = [x, y, crop.width, crop.height]
        x += crop.width + 2
        row = max(row, crop.height)
    atlas = Image.new("RGBA", (width, y + row + 1))
    assert atlas.height <= 4096, (key, atlas.size)
    for part, crop in pieces.items():
        atlas.paste(crop, rects[part][:2])
    for pose in poses:
        for layer in pose:
            layer[3:] = rects[layer[3]]
    atlas.save(OUT / f"{key}.png")
    rows = [json.dumps(pose, separators=(",", ":")) for pose in poses]
    data = '{"unit":%d,"poses":[\n%s\n]}\n' % (unit, ",\n".join(rows))
    (OUT / f"{key}.json").write_text(data, encoding="utf8")
    print(key, len(pieces), atlas.size, flush=True)
