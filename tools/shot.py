#!/usr/bin/env python3
"""Paints the frames tools/shot_probe.rb wrote out into PNGs.

    python3 tools/shot.py [out_dir] [name ...]

Reads logs/shot_<name>.txt, writes <out_dir>/<name>.png (default logs/). The
game's y runs upward from the bottom of the screen; that is turned over here.
"""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageFont

W, H = 1280, 720
_images = {}


def image(path):
    if path not in _images:
        _images[path] = Image.open(path).convert("RGBA")
    return _images[path]


def num(fields, key, default):
    value = fields.get(key)
    if value in (None, "", "nil"):
        return default
    try:
        return float(value)
    except ValueError:
        return default


def paint_sprite(canvas, f):
    x, y, w, h = num(f, "x", 0), num(f, "y", 0), num(f, "w", 0), num(f, "h", 0)
    if w <= 0 or h <= 0:
        return
    x -= num(f, "anchor_x", 0) * w
    y -= num(f, "anchor_y", 0) * h
    r, g, b = (int(num(f, c, 255)) for c in "rgb")
    a = int(num(f, "a", 255))
    left, top = round(x), round(H - y - h)
    width, height = max(1, round(w)), max(1, round(h))
    path = f.get("path", "solid")
    if path == "solid":
        tile = Image.new("RGBA", (width, height), (r, g, b, a))
    else:
        src = image(path)
        sw, sh = num(f, "source_w", -1), num(f, "source_h", -1)
        if "tile_x" in f or "tile_y" in f:
            tx, ty = num(f, "tile_x", 0), num(f, "tile_y", 0)
            tw, th = num(f, "tile_w", src.width), num(f, "tile_h", src.height)
            src = src.crop((int(tx), int(ty), int(tx + tw), int(ty + th)))
        elif sw > 0 and sh > 0:
            sx, sy = num(f, "source_x", 0), num(f, "source_y", 0)
            src = src.crop((int(sx), int(src.height - sy - sh), int(sx + sw), int(src.height - sy)))
        tile = src.resize((width, height), Image.NEAREST)
        if f.get("flip_horizontally") == "true":
            tile = tile.transpose(Image.FLIP_LEFT_RIGHT)
        if f.get("flip_vertically") == "true":
            tile = tile.transpose(Image.FLIP_TOP_BOTTOM)
        if (r, g, b, a) != (255, 255, 255, 255):
            bands = tile.split()
            tile = Image.merge("RGBA", [bands[i].point(lambda v, m=m: v * m // 255)
                                        for i, m in enumerate((r, g, b, a))])
    angle = num(f, "angle", 0)
    if angle:
        big = Image.new("RGBA", (width * 3, height * 3), (0, 0, 0, 0))
        big.paste(tile, (width, height))
        tile = big.rotate(angle, resample=Image.NEAREST)
        left -= width
        top -= height
    canvas.alpha_composite(tile, (left, top)) if 0 <= left and 0 <= top and left + tile.width <= W and top + tile.height <= H \
        else _clipped(canvas, tile, left, top)


def _clipped(canvas, tile, left, top):
    box = (max(0, -left), max(0, -top), min(tile.width, W - left), min(tile.height, H - top))
    if box[0] >= box[2] or box[1] >= box[3]:
        return
    canvas.alpha_composite(tile.crop(box), (left + box[0], top + box[1]))


_fonts = {}


# The engine sets a label of size_enum n in a line 22 + 2n px high, but the
# letters in it are nine tenths of that: calcstringbox gives 9.9 px a character
# at size 0, where the font at 22 px would give 11. Drawn at the line's height
# every text came out a tenth too wide, and things that fit looked as if they
# did not.
INK = 0.9


def font(px):
    if px not in _fonts:
        _fonts[px] = ImageFont.truetype("font.ttf", px * INK)
    return _fonts[px]


def paint_label(canvas, f):
    px = int(num(f, "size_px", 22 + 2 * num(f, "size_enum", 0)))
    text = f.get("text", "")
    face = font(max(6, px))
    draw = ImageDraw.Draw(canvas)
    width = draw.textlength(text, font=face)
    x = num(f, "x", 0) - {0: 0, 1: width / 2, 2: width}[int(num(f, "alignment_enum", 0))]
    y = H - num(f, "y", 0) - {0: px, 1: px / 2, 2: 0}[int(num(f, "vertical_alignment_enum", 2))]
    y += px * (1 - INK) / 2  # the letters sit in the middle of their line
    fill = tuple(int(num(f, c, 0)) for c in "rgb") + (int(num(f, "a", 255)),)
    draw.text((x, y), text, font=face, fill=fill)


def paint(name, out_dir):
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    with open(f"logs/shot_{name}.txt", encoding="utf-8") as lines:
        for line in lines:
            parts = line.rstrip("\n").split("\t")
            fields = dict(p.split("=", 1) for p in parts[1:] if "=" in p)
            (paint_sprite if parts[0] == "S" else paint_label)(canvas, fields)
    path = os.path.join(out_dir, f"{name}.png")
    canvas.convert("RGB").save(path)
    print(path)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "logs"
    names = sys.argv[2:] or [os.path.basename(p)[5:-4] for p in sorted(glob.glob("logs/shot_*.txt"))
                             if not p.endswith("shot_only.txt")]
    os.makedirs(out, exist_ok=True)
    for name in names:
        paint(name, out)
