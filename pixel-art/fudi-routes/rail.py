"""断桥驿路木桥单侧绳栏。500×40 原图，灯芯位于 (10,8) 和 (490,8)。"""

from props import (
    BARK, GOLD, GREY, HONEY, INK, IRON, IVORY, OAK, OUT, REVIEW, SCARLET, SILVER,
    SLATE, UMBER, Sprite, bolt,
)


def lantern(s, x):
    s.rect(x-5, 5, x+5, 11, BARK)
    s.rect(x-4, 6, x+4, 10, SCARLET)
    s.rect(x-3, 5, x+3, 11, HONEY)
    s.rect(x-2, 5, x+2, 11, GOLD)
    s.rect(x-1, 6, x+1, 10, IVORY)
    s.rect(x-5, 12, x+5, 13, UMBER)
    s.line(x-4, 12, x+3, 12, GOLD)
    s.polygon([(x-6, 5), (x-3, 3), (x, 2), (x+3, 3), (x+6, 5)], SLATE)
    s.line(x-4, 4, x, 2, HONEY)
    s.line(x-6, 5, x+5, 5, OAK)
    s.line(x-5, 5, x-1, 5, GOLD)


def piling(s, x):
    s.rect(x-4, 13, x+4, 37, BARK)
    s.rect(x-3, 13, x+3, 36, UMBER)
    s.rect(x-3, 13, x, 32, OAK)
    s.line(x-3, 21, x-3, 29, HONEY)
    s.line(x, 26, x-1, 30, UMBER)
    s.line(x+2, 24, x+2, 28, BARK)
    s.rect(x-4, 13, x+4, 14, HONEY)
    s.line(x-3, 13, x+1, 13, GOLD)
    if x in (10, 490):
        lantern(s, x)
    else:
        s.rect(x-3, 11, x+3, 12, OAK)
        s.line(x-2, 11, x+1, 11, GOLD)
        s.line(x-4, 13, x+4, 13, UMBER)
    # 桩脚铁箍和铆钉。
    s.rect(x-5, 31, x+5, 36, SLATE)
    s.line(x-5, 31, x+5, 31, INK)
    s.rect(x-4, 32, x+1, 35, IRON)
    s.rect(x-4, 32, x-3, 35, GREY)
    s.line(x-4, 32, x+3, 32, SILVER)
    bolt(s, x, 34)
    # 麻绳缠两圈，交叉压住铜扣。
    s.rect(x-5, 16, x+5, 23, BARK)
    for y in (17, 20):
        s.line(x-5, y, x+5, y+1, GOLD)
        s.line(x-5, y+1, x+5, y+2, OAK)
        s.line(x-5, y+1, x, y+1, HONEY)
    s.line(x-4, 23, x+3, 16, BARK)
    s.line(x-5, 23, x+2, 16, HONEY)
    s.line(x-5, 22, x+2, 15, GOLD)
    s.line(x-3, 16, x+4, 23, UMBER)
    s.line(x-2, 16, x+5, 23, GOLD)
    s.line(x+3, 23, x+2, 26, OAK)
    s.line(x+2, 23, x+1, 25, HONEY)
    bolt(s, x, 19)


def rail():
    s = Sprite(500, 40)
    for start in range(10, 490, 96):
        for dx in range(96):
            x = start+dx
            y = 19 + round(10 * (1 - ((dx-48)/48)**2))
            s.px(x, y-1, GOLD if dx % 5 else HONEY)
            s.px(x, y, HONEY if dx % 5 != 4 else OAK)
            s.px(x, y+1, OAK if dx % 5 != 3 else UMBER)
    for x in range(10, 491, 96):
        piling(s, x)
    s.outline(INK)
    return s


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    REVIEW.mkdir(parents=True, exist_ok=True)
    sprite = rail()
    sprite.save_png(OUT / "rope-rail.png")
    sprite.save_png(REVIEW / "rope-rail.png", scale=4, bg="#576862")
