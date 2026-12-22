#!/usr/bin/env python3
"""Holds two sets of tools/terrain_probe.rb pictures against each other.

    python3 tools/terrain_diff.py <before_dir> <after_dir> [diff_dir]

For each picture in both: how many pixels differ at all, how many by more than
a shade (two levels in any channel), and the largest difference. With a
diff_dir, the pictures that differ are written there with the changed pixels
in red over the faded original.
"""
import glob
import os
import sys

from PIL import Image, ImageChops

before, after = sys.argv[1], sys.argv[2]
out = sys.argv[3] if len(sys.argv) > 3 else None
if out:
    os.makedirs(out, exist_ok=True)
worst = 0
for path in sorted(glob.glob(os.path.join(before, "terrain_*.png"))):
    name = os.path.basename(path)
    other = os.path.join(after, name)
    if not os.path.exists(other):
        print(f"{name}: missing after")
        continue
    a, b = Image.open(path).convert("RGB"), Image.open(other).convert("RGB")
    diff = ImageChops.difference(a, b)
    grey = diff.convert("L").point(lambda v: 255 if v else 0)
    any_px = sum(1 for v in grey.getdata() if v)
    peak = max(max(band.getextrema()) for band in diff.split())
    loud = diff.point(lambda v: 255 if v > 2 else 0).convert("L")
    loud_px = sum(1 for v in loud.getdata() if v)
    worst = max(worst, loud_px)
    print(f"{name[8:-4]:22s} differ {any_px:7d}  by more than a shade {loud_px:7d}  largest {peak:3d}")
    if out and loud_px:
        faded = Image.blend(a, Image.new("RGB", a.size, (255, 255, 255)), 0.6)
        faded.paste((255, 0, 0), mask=loud)
        faded.save(os.path.join(out, name))
print("identical but for a shade" if worst == 0 else f"worst picture: {worst} pixels")
