from collections import deque
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


# Trace the 5 anatomical layers on the 1024px Guofeng side-flying phoenix,
# leaving organic overlap tucked under the torso/shoulder joints.
TAIL = [
    (595, 535), (602, 575), (568, 610), (540, 680), (400, 995), (55, 995),
    (55, 760), (280, 560), (420, 530), (540, 530),
]
LEFT_WING = [
    (480, 15), (555, 15), (695, 220), (704, 345), (696, 415),
    (665, 468), (620, 420), (578, 315), (550, 260), (495, 212),
    (475, 140),
]
RIGHT_WING = [
    (120, 35), (250, 35), (420, 175), (510, 215), (565, 268),
    (612, 370), (645, 422), (664, 458), (662, 495), (636, 520),
    (565, 526), (500, 522), (430, 470), (220, 330), (120, 130),
]
BODY = [
    (714, 425), (755, 434), (784, 425), (802, 450), (805, 485),
    (765, 560), (690, 625), (675, 755), (495, 755), (502, 705),
    (535, 678), (548, 625), (568, 578), (585, 535), (620, 475),
    (668, 425),
]
HEAD = [
    (715, 222), (835, 210), (900, 340), (895, 385), (815, 395),
    (792, 468), (750, 476), (712, 460), (708, 418), (715, 360),
    (752, 350), (752, 295),
]


def key_background(source):
    """Flood-fill exterior white background from borders while preserving interior ice-white feathers."""
    arr = np.array(source.convert("RGBA"), dtype=np.uint8)
    height, width, _ = arr.shape
    red = arr[:, :, 0].astype(np.int16)
    green = arr[:, :, 1].astype(np.int16)
    blue = arr[:, :, 2].astype(np.int16)

    mn = np.minimum(np.minimum(red, green), blue)
    mx = np.maximum(np.maximum(red, green), blue)
    is_white = (mn >= 228) & ((mx - mn) <= 22)

    visited = np.zeros((height, width), dtype=bool)
    queue = deque()
    for x in range(width):
        for y in (0, height - 1):
            if is_white[y, x] and not visited[y, x]:
                visited[y, x] = True
                queue.append((y, x))
    for y in range(height):
        for x in (0, width - 1):
            if is_white[y, x] and not visited[y, x]:
                visited[y, x] = True
                queue.append((y, x))

    while queue:
        cy, cx = queue.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < height and 0 <= nx < width and not visited[ny, nx] and is_white[ny, nx]:
                visited[ny, nx] = True
                queue.append((ny, nx))

    alpha = np.where(visited, 0, 255).astype(np.uint8)
    bg_dilated = np.zeros_like(visited)
    bg_dilated[1:, :] |= visited[:-1, :]
    bg_dilated[:-1, :] |= visited[1:, :]
    bg_dilated[:, 1:] |= visited[:, :-1]
    bg_dilated[:, :-1] |= visited[:, 1:]
    rim = bg_dilated & (~visited)
    lum = 0.299 * red + 0.587 * green + 0.114 * blue
    rim_alpha = np.clip((248.0 - lum) / 48.0 * 255.0, 0, 255).astype(np.uint8)
    soft_rim = rim & (lum > 195)
    alpha[soft_rim] = np.minimum(alpha[soft_rim], rim_alpha[soft_rim])

    arr[:, :, 3] = alpha
    return Image.fromarray(arr, "RGBA")


def smooth_body_shoulder(body_layer):
    """Soften covert ink lines tucked under the near-wing root so flapping exposes clean plumage."""
    arr = np.array(body_layer, dtype=np.uint8)
    sample = arr[525:555, 665:700, :3]
    mean_col = np.median(sample.reshape(-1, 3), axis=0).astype(np.uint8)
    roi = arr[435:505, 615:662]
    opaque = roi[:, :, 3] > 20
    lum = 0.299 * roi[:, :, 0] + 0.587 * roi[:, :, 1] + 0.114 * roi[:, :, 2]
    dark_covert = opaque & (lum < 175)
    roi[dark_covert, :3] = (roi[dark_covert, :3].astype(np.float32) * 0.25 + mean_col.astype(np.float32) * 0.75).astype(np.uint8)
    arr[435:505, 615:662] = roi
    return Image.fromarray(arr, "RGBA")


def build(source_path, atlas_path):
    with Image.open(source_path) as image:
        source = image.convert("RGB")
    if source.size != (1024, 1024):
        source = source.resize((1024, 1024), Image.Resampling.LANCZOS)
    painting = key_background(source)
    atlas = Image.new("RGBA", (1536, 1024), (0, 0, 0, 0))
    specs = (
        (TAIL, 2.0, False),
        (LEFT_WING, 1.5, False),
        (RIGHT_WING, 1.5, False),
        (BODY, 0.6, True),
        (HEAD, 1.0, False),
    )
    for index, (points, feather, is_body) in enumerate(specs):
        mask = Image.new("L", source.size, 0)
        ImageDraw.Draw(mask).polygon(points, fill=255)
        if feather > 0:
            mask = mask.filter(ImageFilter.GaussianBlur(radius=feather))
        c_arr = np.array(painting, dtype=np.uint8)
        m_arr = np.array(mask, dtype=np.float32) / 255.0
        c_arr[:, :, 3] = np.round(c_arr[:, :, 3].astype(np.float32) * m_arr).astype(np.uint8)
        layer = Image.fromarray(c_arr, "RGBA")
        if is_body:
            layer = smooth_body_shoulder(layer)
        atlas.paste(layer.resize((512, 512), Image.Resampling.LANCZOS), ((index % 3) * 512, (index // 3) * 512))
    atlas.save(atlas_path, optimize=True)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python stone-court-phoenix-painting.py <reference.png> <atlas.png>")
    build(Path(sys.argv[1]), Path(sys.argv[2]))
