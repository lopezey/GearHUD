"""Bakes the black paint stroke behind Strive's pop-ups at each size the game draws it.

    python tools/bake_brush.py <picture of the stroke, black on clear>

Writes GearHUD/art/brush_*.webp, drawn one to one. Every pixel is either ink or clear: soft edges
read as blur once the game stretches its small screen. The ragged end is on the left.
"""
import os, sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art")
SIZES = {"counter": (184, 22), "punish": (134, 18), "word": (170, 14), "line": (170, 8), "move": (124, 14)}

src = Image.open(sys.argv[1]).convert("RGBA").split()[3]
px = np.asarray(src).copy()
px[:, 455:][:58] = 0  # a stray hair over the square end
src = Image.fromarray(px)
src = src.crop(src.getbbox())
for name, size in SIZES.items():
    ink = np.asarray(src.resize(size, Image.LANCZOS)) > 120
    out = np.zeros(ink.shape + (4,), "uint8")
    out[..., 3] = ink * 255
    path = os.path.join(OUT, "brush_%s.webp" % name)
    Image.fromarray(out, "RGBA").save(path, lossless=True, quality=100, method=6)
    print(name, size, os.path.getsize(path), "bytes, alpha", sorted(set(out[..., 3].flat)))
