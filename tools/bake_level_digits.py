"""Bakes the Strive look's super level digits: the combo numerals redrawn at 16 pixels.

    python tools/bake_level_digits.py

One strip, a 24x23 cell for each digit, the size of the Level nodes in Hud.tscn.
"""
from PIL import Image

ART = "GearHUD/art/"
TALL, CELL = 16, (24, 23)
TOP = 5  # puts the middle of the digit on the middle of the bar

strip = Image.new("RGBA", (CELL[0] * 10, CELL[1]))
out = strip.load()
for n in range(10):
    art = Image.open(ART + "num%d.webp" % n).convert("RGBA")
    art = art.crop(art.getchannel("A").getbbox())
    wide = round(art.width * TALL / art.height)
    solid = art.getchannel("A").resize((wide, TALL), Image.BOX).load()
    shade = art.convert("L").resize((wide, TALL), Image.BOX).load()
    left = n * CELL[0] + (CELL[0] - wide) // 2
    ink = [(x, y) for y in range(TALL) for x in range(wide) if solid[x, y] >= 128]
    for x, y in ink:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                out[left + x + dx, TOP + y + dy] = (0, 0, 0, 255)
    for x, y in ink:
        out[left + x, TOP + y] = (201, 198, 196, 255) if y < TALL * 0.42 else (246, 244, 240, 255)
strip.save(ART + "level_digits.webp", lossless=True, quality=100, method=6)
