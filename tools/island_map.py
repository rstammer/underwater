"""Draws the islands tools/island_probe.rb dumped, in cross-section.

    python3 tools/island_map.py <out_dir> [sector ...]

One PNG per island: water, rock, sand, trapped air, the sea floor. Two world
pixels to one of the picture's."""
import glob
import os
import sys

from PIL import Image, ImageDraw

SCALE = 2
WATER = (58, 110, 150)
SKY = (176, 208, 228)
ROCK = (74, 66, 58)
SAND = (222, 200, 150)
FLOOR = (150, 128, 96)
AIR = (236, 240, 244)


def draw(path, out_dir):
    head, columns, airs = None, [], []
    for line in open(path, encoding="utf-8"):
        part = line.rstrip("\n").split("\t")
        if part[0] == "I":
            head = part
        elif part[0] == "C":
            slabs = []
            for slab in filter(None, part[3].split(",")) if len(part) > 3 else []:
                ceiling, crown, kind = slab.split(":")
                slabs.append((int(ceiling), int(crown), kind))
            columns.append((int(part[1]), int(part[2]), slabs))
        elif part[0] == "A":
            airs.append(tuple(int(v) for v in part[1:5]))
    waterline = int(head[2])
    first, last = int(head[3]), int(head[4])
    columns = [c for c in columns if first - 700 <= c[0] <= last + 700]
    left = min(c[0] for c in columns)
    right = max(c[0] for c in columns) + 8
    bottom = min(c[1] for c in columns) - 120
    top = waterline + 380
    w, h = (right - left) // SCALE, (top - bottom) // SCALE
    image = Image.new("RGB", (w, h), SKY)
    pen = ImageDraw.Draw(image)

    def box(x0, y0, x1, y1, ink):  # world coordinates, y up
        pen.rectangle([(x0 - left) // SCALE, (top - y1) // SCALE,
                       (x1 - left) // SCALE - 1, (top - y0) // SCALE - 1], fill=ink)

    box(left, bottom, right, waterline, WATER)
    for x, floor, slabs in columns:
        box(x, bottom, x + 8, floor, FLOOR)
        for ceiling, crown, kind in slabs:
            box(x, ceiling, x + 8, crown, SAND if kind == "s" else ROCK)
    for x, y, aw, ah in airs:
        box(x, y, x + aw, y + ah, AIR)
    pen.text((6, 4), " ".join(head[1:2] + head[5:]), fill=(20, 20, 20))
    name = os.path.join(out_dir, os.path.basename(path).replace(".txt", ".png"))
    image.save(name)
    print(name, image.size)


def main():
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)
    wanted = sys.argv[2:]
    for path in sorted(glob.glob("logs/island_*.txt")):
        sector = os.path.basename(path)[len("island_"):-len(".txt")]
        if sector == "only" or (wanted and sector not in wanted):
            continue
        draw(path, out_dir)


main()
