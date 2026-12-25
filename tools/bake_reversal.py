"""Draws REVERSAL in Strive's own lettering, one to one with the screen.

    python tools/bake_reversal.py "Impact - Strive.otf"

Writes GearHUD/art/reversal.webp. Whole pixels only, like the rest of the art. The font is not in
the repository.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art", "reversal.webp")
SIZE = (177, 35)  # as big as in Strive, on this screen
FINE = 8  # drawn this much larger first
SOLID = 165  # how full a pixel must be, high enough to keep the cracks

font = ImageFont.truetype(sys.argv[1], 60 * FINE)
box = font.getbbox("REVERSAL")
big = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
ImageDraw.Draw(big).text((-box[0], -box[1]), "REVERSAL", font=font, fill=255)
big = big.crop(big.getbbox()).resize((SIZE[0] * FINE, SIZE[1] * FINE), Image.LANCZOS)
mask = big.resize(SIZE, Image.BOX).point(lambda v: 255 if v >= SOLID else 0)
img = Image.new("RGBA", SIZE, (255, 255, 255, 0))
img.putalpha(mask)
img.save(OUT, lossless=True, quality=100, method=6)
print(img.size, os.path.getsize(OUT), "bytes", mask.getcolors())
