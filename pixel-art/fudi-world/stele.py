"""Regenerate the animated sword stele and companion effects at native pixel size."""
import math
from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path.home() / ".codex/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi"
INK, SHADE, STONE, EDGE, STEEL, LIGHT = ("#1b1b32", "#2e364d", "#495774", "#7d91a0", "#b4c5bc", "#fff9d9")
BRONZE, COPPER, GOLD, SUN = ("#6c3933", "#ba713e", "#f4b856", "#ffe6a0")
WINE, RED, CORAL = ("#732038", "#ce3441", "#ff7350")
JADE, LEAF, MINT, ICE = ("#124456", "#208575", "#53deac", "#b0ffe9")


def monument(frame, lit):
    s = Sprite(64, 64)
    phase = frame * math.tau / 8
    glow = ([LEAF, MINT, ICE, LIGHT, LIGHT, ICE, MINT, LEAF] if lit else
            [STONE, STONE, EDGE, EDGE, STEEL, EDGE, EDGE, STONE])[frame]
    # Three layers of chipped slate on a bronze plinth.
    s.ellipse(10, 55, 52, 61, SHADE)
    s.polygon([(12,53), (17,50), (44,50), (50,54), (49,57), (15,57)], STONE)
    s.line(14, 54, 46, 54, EDGE)
    s.rect(22, 54, 40, 56, BRONZE)
    s.rect(25, 54, 37, 55, COPPER)
    s.rect(29, 54, 33, 55, GOLD)
    s.polygon([(20,51), (19,42), (24,39), (23,35), (30,28), (39,31), (43,43), (43,52)], SHADE)
    s.polygon([(19,43), (27,33), (32,33), (31,51), (21,51)], STONE)
    s.polygon([(21,41), (24,35), (28,32), (26,41), (22,43)], EDGE)
    for x, y, dx in [(20, 46, 3), (42, 48, -4), (37, 36, 3)]:
        s.line(x, y, x+dx, y-3, INK)
        s.line(x, y+1, x+dx, y-2, EDGE)
    for x, y in [(14, 50), (40, 51), (17, 56)]:
        s.polygon([(x,y), (x+2,y-5), (x+6,y-5), (x+8,y+1), (x+1,y+1)], SHADE)
        s.line(x+1,y-2,x+4,y-5,EDGE)
        s.line(x+2,y-5,x+5,y-5,STEEL)
    # Straight double-edged blade with a light-facing bevel.
    s.rect(26, 20, 36, 48, INK)
    s.rect(27, 22, 29, 46, STEEL)
    s.rect(27, 25, 27, 41, LIGHT)
    s.rect(33, 22, 35, 46, STONE)
    s.line(35, 23, 35, 45, EDGE)
    s.polygon([(27,46), (31,43), (35,46), (31,51)], INK)
    s.rect(30, 22, 31, 43, glow)
    for y in (35, 40):
        s.line(29,y,31,y-2,glow)
        s.line(31,y-2,33,y,glow)
    s.line(31, 45, 31, 48, glow)
    for x in (28, 34):
        s.line(31, 29, x, 26, glow)
        s.line(x, 28, 31, 31, glow)
    # Two ends of the silk knot respond at different rates to the breeze.
    for side, length in [(1, 26), (-1, 20)]:
        for i in range(length):
            t = i / length
            y = 15 + round(t * (10 + 4 * math.sin(phase)) + t * 5 * math.cos(t * 6 - phase))
            x = 31 + side * (i+2)
            s.line(x, y, x, y+4, WINE)
            s.line(x, y, x, y+2, RED if i < length-2 else COPPER)
            s.px(x, y, CORAL if i < length-2 else GOLD)
    # Wrapped hilt, ring pommel and two upswept guard wings.
    s.rect(29, 4, 33, 18, BRONZE)
    for i in range(7, 17, 3):
        s.line(30, i, 32, i-1, COPPER)
        s.px(30, i, SUN)
    s.circle(31, 5, 3, GOLD)
    s.circle(31, 5, 2, BRONZE)
    s.px(31, 5, glow)
    for side in (-1, 1):
        wing = [(31+side*x,y) for x,y in [(0,16),(9,17),(15,14),(13,20),(5,22),(4,24),(0,22)]]
        s.polygon(wing, BRONZE)
        s.line(31,17,31+side*9,18,GOLD)
        s.line(31+side*9,18,31+side*14,15,SUN)
        s.line(31+side*5,21,31+side*11,19,COPPER)
    s.polygon([(31,13),(36,19),(31,25),(26,19)], GOLD)
    s.polygon([(31,15),(34,19),(31,23),(28,19)], INK)
    s.polygon([(31,17),(32,19),(31,21),(30,19)], glow)
    s.outline(INK)
    for x in (17, 40):
        s.rect(x, 50, x+4, 51, LEAF)
        s.line(x+2, 51, x+4, 48, MINT)
    if lit:
        for i in range(5):
            x = 31 + (-1)**i * (10 + 3*i)
            y = 49 - (frame * 2 + i*5) % 16
            s.line(x, y, x, y+1, glow)
    return s.composite()


def blossom(frame):
    s = Sprite(32, 32)
    for i in range(5):
        a = i * math.tau / 5 - math.pi / 2
        x, y = round(math.cos(a)*7), round(math.sin(a)*7)
        s.polygon([(16,16),(16+x-y//2,16+y+x//2),(16+2*x,16+2*y),(16+x+y//2,16+y-x//2)], LEAF)
        s.line(16+x,16+y,16+2*x,16+2*y,MINT)
    for i in range(5):
        a = i * math.tau / 5 + math.pi / 2
        x, y = 16+round(math.cos(a)*6), 16+round(math.sin(a)*6)
        s.circle(x,y,4,MINT)
        s.circle(x-1,y-1,3,ICE)
        s.line(x-2,y-3,x,y-3,LIGHT)
    s.circle(16,16,4,COPPER)
    s.circle(16,15,3,GOLD)
    s.circle(15,14,1,LIGHT)
    s.outline(JADE)
    for i in range(3):
        x, y = (4,26,21)[i], (frame*3 + 7*i) % 25 + 3
        s.line(x-1,y,x+1,y,ICE)
        s.line(x,y-1,x,y+1,LIGHT)
    return s.composite()


def hammer():
    s = Sprite(32, 32)
    s.rect(14, 4, 17, 29, BRONZE)
    s.line(14, 12, 14, 28, COPPER)
    for y in (17, 22, 27):
        s.line(14, y, 17, y-1, RED)
        s.px(14, y, CORAL)
    s.rect(13, 27, 18, 29, GOLD)
    s.rect(4, 5, 27, 15, STONE)
    s.rect(4, 5, 27, 7, EDGE)
    s.rect(4, 13, 27, 15, SHADE)
    for x in (3, 24):
        s.rect(x, 4, x+4, 16, COPPER)
        s.rect(x, 5, x+3, 13, GOLD)
        s.rect(x, 5, x+3, 7, LIGHT)
        s.line(x+1, 9, x+1, 13, SUN)
    s.polygon([(16,3),(22,10),(16,17),(10,10)], GOLD)
    s.polygon([(16,5),(20,10),(16,15),(12,10)], WINE)
    s.polygon([(16,7),(18,10),(16,12),(14,10)], CORAL)
    s.line(16,8,16,10,LIGHT)
    s.line(9,6,12,6,LIGHT)
    s.line(19,13,22,13,EDGE)
    s.outline(INK)
    return s.composite()


stele = Image.new("RGBA", (512, 128))
skills = Image.new("RGBA", (256, 64))
for n in range(8):
    for row in range(2):
        stele.paste(monument(n, row), (n*64, row*64))
    skills.paste(blossom(n), (n*32, 0))
    skills.paste(hammer().rotate(-45*n, Image.Resampling.NEAREST), (n*32, 32))
stele.save(OUT / "sword-stele.png")
skills.save(OUT / "companion-skills.png")
