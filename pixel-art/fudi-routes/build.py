"""Bake open ground, gated channels and the original roads at five world units per pixel."""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

PROJECT = Path(__file__).resolve().parents[2] / "card-demo"
DEST = PROJECT / "assets/fudi/routes"
MAPS = json.loads((PROJECT / "assets/backgrounds/fudi/manifest.json").read_text("utf-8"))["maps"]
SIZES = {k: (int(w), int(h)) for k, w, h in re.findall(
    r'"(\w+)": \{\s*"size": Vector2\((\d+), (\d+)\)', (PROJECT / "scripts/scenes/fudi_maps.gd").read_text("utf-8"))}

# Half width in world units followed by centreline coordinates in percent.
# Single vertices are landings. Keep the paintings' original routes intact.
LANES = {
    "grove": [
        (134, (24,50), (24,63), (35,71), (49,73), (55,81), (73,81), (77,69), (65,40)),
        (136, (53,52), (53,70), (49,74)), (119, (24,62), (32,65), (38,72)),
        (104, (53,55), (61,49), (66,40)), (100, (38,38), (50,48)),
        (228, (26,53)), (260, (51,70)), (222, (72,65)), (175, (51,27)), (166, (67,41)),
    ],
    "post": [
        (105, (21,38), (33,38), (33,11), (52,11), (52,60), (49,70)),
        (117, (52,11), (70,11), (77,27)), (102, (25,49), (52,49), (66,43)),
        (102, (23,50), (18,57), (18,82), (38,82), (39,62)),
        (103, (38,82), (50,84)), (97, (72,35), (72,52), (87,53)),
        (202, (24,47)), (252, (50,68)), (222, (52,19)), (202, (76,31)),
    ],
    "quarry": [
        (154, (25,50), (33,59), (47,68), (55,87), (71,85), (77,70)),
        (134, (46,67), (57,59), (66,52)), (130, (56,34), (61,49), (57,59)),
        (112, (76,41), (78,55), (77,70)), (116, (30,45), (38,21), (51,26)),
        (219, (28,50)), (210, (50,27)), (256, (47,67)), (270, (76,71)),
    ],
    "ruins": [
        (129, (24,49), (30,43), (31,16), (50,16), (57,48), (50,70)),
        (116, (30,43), (35,52), (57,48)), (132, (57,48), (57,27), (74,27)),
        (106, (74,27), (74,47), (87,49)), (113, (24,49), (31,76), (47,76)),
        (335, (33,43)), (335, (57,48)), (335, (74,27)), (235, (50,70)),
    ],
    "refuge": [
        (150, (24,50), (26,66), (26,86), (47,85), (58,75), (73,72)),
        (125, (26,66), (38,67), (47,85)), (118, (26,44), (36,29), (51,26)),
        (143, (65,50), (78,49), (87,57)), (116, (56,35), (55,61), (58,75)),
        (365, (26,66)), (365, (51,26)), (365, (73,72)), (215, (43,84)),
    ],
    "wetland": [
        (119, (25,49), (20,63), (22,77), (35,77), (34,66), (27,49)),
        (114, (24,49), (22,34), (38,31)), (113, (66,70), (76,81), (88,74), (87,49)),
        (120, (68,42), (80,37), (88,48)), (257, (25,73)), (192, (25,48)),
        (232, (77,58)), (160, (50,16)), (157, (81,78)),
    ],
    "causeway": [
        (109, (25,46), (35,44), (47,44)), (117, (43,44), (46,56), (49,68)),
        (108, (25,46), (22,69), (31,84), (42,82), (48,68)),
        (118, (68,44), (76,55), (86,54), (92,47)), (111, (78,29), (77,55)),
        (227, (24,46)), (232, (43,44)), (239, (49,68)), (234, (69,44)),
        (240, (27,75)), (190, (78,29)),
    ],
    "kilnwood": [
        (116, (24,48), (26,73), (38,74), (37,62), (51,57), (50,17)),
        (103, (29,43), (24,19), (35,15), (39,31)), (100, (38,74), (45,84), (51,90)),
        (114, (51,57), (62,53), (64,42)), (100, (51,57), (54,70), (65,76)),
        (106, (66,29), (75,34), (82,21), (91,22), (92,46)),
        (105, (82,21), (82,48), (77,63)), (99, (26,73), (18,79), (18,91)),
        (340, (29,43)), (340, (51,57)), (340, (77,63)), (175, (38,73)),
    ],
    "archive": [
        (130, (50,9), (55,9), (55,42), (50,70)),
        (122, (24,50), (45,42), (55,42), (76,45), (78,25)),
        (118, (50,70), (50,87), (22,87), (22,66), (26,52)),
        (118, (50,87), (80,87), (80,66), (76,45), (90,48)),
        (100, (36,59), (36,78), (50,78), (64,78), (64,48)),
        (251, (24,49)), (282, (50,70)), (236, (76,45)), (217, (55,37)),
    ],
}
UNLOCKED = {
    "wetland": [(149, (50,16), (51,38), (47,61), (56,64), (67,52), (77,57)),
                (344, (51,60)), (223, (51,39)), (123, (56,64), (62,76))],
}


# Keep the building silhouettes clear. World bounds from MaterialArt.building_rect
# snapped to the five-unit grid, with the forge steps flush to the last stone.
FOUNDATIONS = {
    "grove": (695, 240, 1390, 685), "post": (475, 205, 1120, 645), "quarry": (2800, 190, 3280, 630),
    "ruins": (635, 505, 1125, 945), "refuge": (630, 445, 1305, 885), "wetland": (2810, 390, 3455, 765),
    "causeway": (540, 140, 1140, 565), "kilnwood": (2735, 350, 3420, 795), "archive": (285, 0, 895, 645),
}
RIVERS = {
    "wetland": [
        (256, (48,-5), (50,16), (51,38), (47,61), (43,79), (33,91), (27,105)),
        (404, (51,60)), (202, (48,61), (56,64), (67,52), (77,57)), (175, (56,64), (62,76)),
    ],
    "causeway": [
        (314, (46,-5), (49,14), (57,35), (57,44), (60,57), (72,79), (77,96), (82,105)),
        (480, (57,44)),
    ],
}


def field(lanes, x, y, size, floor=-64):
    depth = np.full(x.shape, floor, dtype="f")
    for radius, *vertices in lanes:
        points = np.array(vertices, dtype="f") * size / 100
        if len(points) == 1:
            a, b = points[0]
            np.maximum(depth, radius - np.hypot(x-a, y-b), out=depth)
        for (a,b), (c,d) in zip(points, points[1:]):
            u, v = c-a, d-b
            t = np.clip(((x-a)*u + (y-b)*v) / (u*u+v*v), 0, 1)
            np.maximum(depth, radius - np.hypot(x-a-u*t, y-b-v*t), out=depth)
    return depth


def river(key, x, y):
    return field(RIVERS[key], x, y, np.array(SIZES[key], dtype="f"), -256)


def open_ground(key, x, y, size, noise):
    w, h = size
    # Broad lobes leave the corners to scenery and keep the four approaches open.
    rng = np.random.default_rng(530 + list(MAPS).index(key))
    edge = Image.fromarray(rng.normal(size=(7, 10)).astype("f"))
    radius = .485 if key in RIVERS else .468
    land = 1 - ((x/w - .5)/radius)**4 - ((y/h - .5)/radius)**4
    land = land * (h/9) + 34*np.asarray(edge.resize(x.shape[::-1], Image.Resampling.BICUBIC)) + noise*.38
    land = np.minimum(land, np.minimum(np.minimum(x, w-x), np.minimum(y, h-y))-30)
    if key in RIVERS:
        land = np.minimum(land, -river(key, x, y) + noise)
    # Retain the original stone fronts, including the two parapets of the stair.
    if key == "refuge":
        land = np.minimum(land, np.hypot(x-2795, y-2005) - 150)
        rim = field([(210, (63,85), (74,88)), (158, (76,85), (80,77))], x, y, size, -256)
        land = np.minimum(land, -rim)
    elif key == "causeway":
        land = np.minimum(land, np.hypot(x-1220, y-2260) - 284)
    elif key == "kilnwood":
        land = np.minimum(land, np.hypot(x-3570, y-2310) - 330)
    left, top, right, bottom = FOUNDATIONS[key]
    wall = np.maximum(np.maximum(left-x, x-right), np.maximum(top-y, y-bottom))
    return np.minimum(land, wall)


def bake(key, data):
    size = np.array(SIZES[key], dtype="f")
    x, y = np.meshgrid(*(np.arange(2.5, n, 5, dtype="f") for n in size))
    original = field([(data["half_width"], *(np.array(r)*100)) for r in data["roads"]], x, y, size)
    fixed = field(LANES[key], x, y, size)
    unlocked = field(UNLOCKED.get(key, []), x, y, size)
    # Break the silhouettes of earthen banks. Keep the bridge's deck straight.
    rng = np.random.default_rng(100 + list(LANES).index(key))
    noise = sum(np.asarray(Image.fromarray(rng.normal(size=(n, n*2)).astype("f")).resize(
        (x.shape[1], x.shape[0]), Image.Resampling.BICUBIC)) * amp for n,amp in [(24,10),(64,5),(160,3)])
    fixed += noise
    fixed = np.maximum(fixed, open_ground(key, x, y, size, noise))
    if key == "wetland":
        unlocked += noise
    if key == "causeway":
        # A straight 1000 x 224 plank deck, bounded by the two rope rails.
        unlocked = np.minimum(500 - abs(x-2735), 112 - abs(y-1232))
    # Signed clearance, with a 32-unit border for the stone lip and contact shadows.
    depths = np.stack((fixed, unlocked, original), axis=2)
    pixels = np.clip(np.rint(depths + 32), 0, 255).astype("uint8")
    # Check the same 22-unit clearance as the player, before and after unlocking.
    old = original >= 22
    current = old | (pixels[:, :, 0] >= 54)
    areas = [old, current]
    if key in ("wetland", "causeway"):
        areas.append(current | (pixels[:, :, 1] >= 54))
    spawn = tuple((np.array(data["spawn"]) * size / 5).astype(int))
    for walk in areas[1:]:
        connected = Image.fromarray(walk.astype("uint8")).copy()
        ImageDraw.floodfill(connected, spawn, 2)
        assert 1 not in np.asarray(connected), f"{key}: isolated walkable cells"
    print(key, *(round(100 * a.mean(), 2) for a in areas))
    Image.fromarray(pixels).save(DEST / f"{key}-paths.png")


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for name, layout in MAPS.items():
        bake(name, layout)
