"""贴肩披风。前、斜前、侧、斜后、后各六帧，左右共用镜像。"""
from math import sin, tau
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/characters/hero/regalia.png"
# 暗衬、深褶、主布、亮褶、滚边、纹样、高光
CLOTH = {
    "tide":  ("#11233c", "#123850", "#105868", "#137b80", "#21ac9c", "#67e1cb", "#ffe293"),
    "moon":  ("#201a37", "#2d2149", "#453063", "#62458c", "#9275bc", "#c0b5de", "#fff1e4"),
    "grove": ("#1a2434", "#1a393b", "#205445", "#347857", "#75aa70", "#bcd58d", "#ffe7ac"),
    "ember": ("#301928", "#542031", "#852632", "#b13627", "#e5612c", "#ffad4d", "#ffdfa0"),
    "frost": ("#192745", "#273960", "#36578b", "#4c7ab0", "#80b8d5", "#b8e3f3", "#fff8e6"),
}
SNOW = ("#351d43", "#692047", "#a82352", "#d8405a", "#ff9e94", "#ffdcdd", "#ffffe9")
CREST = {
    "tide":  ("   6   ", "  565  ", " 54 45 ", "5  5  5", "  565  ", " 5 5 5 ", "  5 5  "),
    "moon":  ("   65  ", "  5    ", " 5    5", " 5     ", " 65   4", "  6554 ", "   5   "),
    "grove": ("     6 ", "   555 ", "  545  ", " 54 5  ", " 555   ", " 6     ", "5      "),
    "ember": ("   6   ", "   55  ", " 5  5  ", " 55  5 ", " 5 6 5 ", "  565  ", "   5   "),
    "frost": ("   6   ", "  5 5  ", " 5 4 5 ", "6 464 6", " 5 4 5 ", "  5 5  ", "   6   "),
}
LENGTH = {"tide": 29, "moon": 31, "grove": 23, "ember": 26, "frost": 28}


def cape(name, view, frame, colors):
    cloth = Image.new("RGBA", (48, 48))
    pen = ImageDraw.Draw(cloth)
    # 锁骨固定在 (24, 8)，下摆越远，布料摆幅越大。侧身把布收向背面。
    phase = frame * tau / 6
    back = view >= 3
    lean = (0, 6, 12, 6, 0)[view]
    shoulder = (9, 8, 4, 7, 9)[view]
    length = LENGTH[name]
    for y in range(length + 1):
        t = y / length
        drift = round(2.2*t*t*sin(phase-3*t))
        mid = 24 - round(lean*(.29 + .71*t)) + drift
        radius = min(5 + y * 2, shoulder + round((4 if view == 2 else 6)*t))
        for u in range(-radius, radius+1):
            d = u / radius
            edge = radius - abs(u)
            wave = round(sin(phase - 3*t + d*3) * t)
            bottom = length - round(3 * abs(d)) + wave
            if name == "tide": bottom -= round(3 * (1-abs(d))**3)
            if name == "moon": bottom -= round(2 * abs(sin(d*5)))
            if name == "ember": bottom -= round(4 * (1-abs(d))**2)
            if name == "frost": bottom -= round(3 * abs(d))
            hem = bottom - y
            if hem < 0: continue
            # 垂直褶线随布料向下展开，反面压暗，滚边保持整像素。
            v = sin(11*d + .34*sin(phase-y*.24)*t)
            shade = 3 if v > .6 else 1 if v < -.52 else 2
            if not back: shade -= 1
            if edge == 0: shade = 3
            if edge == 1: shade = 4 if back or u < 0 else 3
            if hem == 0: shade = 1
            if hem == 1: shade = 4
            if hem == 3 and name in ("tide", "frost"): shade = 3
            if name == "ember" and hem == 2 + abs(u % 6 - 3): shade = 4
            pen.point((mid+u, 8+y), colors[shade])

    # 折领和肩缝连续，下缘压住主布，后背留给各套纹章。
    cx = 24 - round(lean*.28)
    for n in (2, 1, 0):
        w = shoulder - n
        top = 9 + 2*n
        pen.line([(cx-w, top+2), (cx-w//2, top+3), (cx, top+5),
                  (cx+w//2, top+3), (cx+w, top+2)], colors[1+n], 2)
    pen.line([(cx-shoulder, 11), (cx-4, 8), (cx+3, 8), (cx+shoulder, 11)], colors[4])
    if back:
        fur = name == "moon"
        pen.line([(cx-shoulder, 11), (cx-4, 13), (cx, 14), (cx+4, 13),
                  (cx+shoulder, 11)], colors[5 if fur else 4], 2 if fur else 1)
        if fur:
            for u in range(-8, 9, 3):
                pen.line((cx+u, 11, cx+u-1, 15-abs(u)//3), colors[5])
                pen.point((cx+u, 11), colors[6])
        for y, row in enumerate(CREST[name]):
            for x, c in enumerate(row):
                if c != " ":
                    pen.point((cx-3+x-(2 if view == 3 else 0), 17+y), colors[int(c)])
    rim = Image.new("RGBA", cloth.size, "#221c31")
    rim.putalpha(cloth.getchannel("A").filter(ImageFilter.MaxFilter(3)))
    rim.alpha_composite(cloth)
    return rim


def bake(palette, output):
    atlas = Image.new("RGBA", (30 * 96, 5 * 96))
    for row, name in enumerate(CLOTH):
        for view in range(5):
            for f in range(6):
                sprite = cape(name, view, f, palette[name])
                left, top, right, bottom = sprite.getbbox()
                assert min(left, top) > 0 and max(right, bottom) < 48
                atlas.paste(sprite.resize((96, 96), Image.Resampling.NEAREST),
                            ((6*view+f)*96, row*96))
    atlas.save(output)


if __name__ == "__main__":
    bake(CLOTH, OUT)
    bake(dict.fromkeys(CLOTH, SNOW), OUT.with_name("regalia-snow.png"))
