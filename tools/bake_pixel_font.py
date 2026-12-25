"""Redraws the Strive font on the game's pixel grid, one font per small text size.

    python tools/bake_pixel_font.py <the full strive.otf>        (needs pillow, numpy, fonttools)

At these sizes the font's hairline cracks and soft edges blur, so the cracks are closed
and every glyph becomes whole pixels. Writes GearHUD/art/strive_<size>.ttf. Each is only
sharp at the size in its name.
"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

ART = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art")
SIZES = {12: 9, 13: 8, 20: 16, 24: 19, 29: 23, 32: 26}  # font size: height of a capital in pixels
CHARS = [chr(c) for c in range(33, 127)]
SS = 8          # supersampling
UNIT = 64        # font units per pixel
# At these sizes letters lose the gaps that tell them apart, so they are drawn by hand.
# The last row sits on the baseline. 12 is narrow, for captions and long lines. 13 has
# Strive's own proportions and spacing, for capitals where there is room.
BY_HAND = {9: {
    "!": "## ## ## ## ## ## #. .. ## ##",
    "0": ".####. ##..## ##..## ##.### ##.### ###.## ###.## ##..## ##..## .####.",
    "8": ".####. ##..## ##..## ##..## .####. ##..## ##..## ##..## ##..## .####.",
    "6": ".####. ##..## ##.... ##.... #####. ##..## ##..## ##..## ##..## .####.",
    "9": ".####. ##..## ##..## ##..## ##..## .##### ....## ....## ##..## .####.",
    "A": "..##.. ..##.. .####. .####. .#..#. ##..## ##..## ###### ##..## ##..##",
    "B": "#####. ##..## ##..## ##..## #####. ##..## ##..## ##..## ##..## #####.",
    "D": "#####. ##..## ##..## ##..## ##..## ##..## ##..## ##..## ##..## #####.",
    "O": ".####. ##..## ##..## ##.### ##.### ###.## ###.## ##..## ##..## .####.",
    "P": "#####. ##..## ##..## ##..## ##..## #####. ##.... ##.... ##.... ##....",
    "Q": ".####. ##..## ##..## ##..## ##..## ##..## ##..## ##.### ##..## .###.#",
    "R": "#####. ##..## ##..## ##..## #####. ##..## ##..## ##..## ##..## ##..#.",
    "a": ".###. #..## ...## .#### ##.## ##.## .####",
    "e": ".###. ##.## ##.## ##### ##... ##.## .###.",
    "g": ".#### ##.## ##.## ##.## ##.## ##.## .#### ...## ####.",
    "o": ".###. ##.## ##.## ##.## ##.## ##.## .###.",
    "l": "## ## ## ## ## ## ## ## ## ##",
    "t": ".##. .##. #### .##. .##. .##. .##. .##. .###",
    "L": "##... ##... ##... ##... ##... ##... ##... ##... ##### #####",
    "3": ".####. ##..## ....## ....## ..###. ....## ....## ##..## ##..## .####.",
    "E": "##### ##### ##... ##... ####. ##... ##... ##... ##### #####",
    "F": "##### ##### ##... ##... ####. ##... ##... ##... ##... ##...",
    "M": "##...## ##...## ###.### ###.### ####### ##.#.## ##.#.## ##...## ##...## ##...##",
    "b": "##... ##... ##... ####. ##.## ##.## ##.## ##.## ##.## ####.",
    "c": ".###. ##.## ##... ##... ##... ##.## .###.",
    "d": "...## ...## ...## .#### ##.## ##.## ##.## ##.## ##.## .####",
    "f": ".### ##.. ##.. #### ##.. ##.. ##.. ##.. ##.. ##..",
    "h": "##... ##... ##... ####. ##.## ##.## ##.## ##.## ##.## ##.##",
    "i": "## ## .. ## ## ## ## ## ## ##",
    "k": "##... ##... ##... ##.## ##.## ####. ###.. ####. ##.## ##.##",
    "m": "######. ##.#.## ##.#.## ##.#.## ##.#.## ##.#.## ##.#.##",
    "n": "####. ##.## ##.## ##.## ##.## ##.## ##.##",
    "p": "####. ##.## ##.## ##.## ##.## ##.## ####. ##... ##...",
    "q": ".#### ##.## ##.## ##.## ##.## ##.## .#### ...## ...##",
    "r": "##.# #### ##.. ##.. ##.. ##.. ##..",
    "s": ".#### ##... ##... .###. ...## ...## ####.",
    "u": "##.## ##.## ##.## ##.## ##.## ##.## .####",
    "v": "##.## ##.## ##.## ##.## ##.## .###. ..#..",
    "w": "##.#.## ##.#.## ##.#.## ##.#.## ##.#.## ####### .##.##.",
    "x": "##.## ##.## .###. ..#.. .###. ##.## ##.##",
    "y": "##.## ##.## ##.## ##.## ##.## ##.## .#### ...## ####.",
    "z": "##### ...## ..##. ..#.. .##.. ##... #####",
}, 8: {
    "A": "..####. ..####. .##.##. .##.### ###.### ###.##. ###..## ###..##",
    "B": "######. ###..## ###..## ######. ###..## ###..## ###..## ######.",
    "C": ".#####. ###..## ###.... ###.... ###.... ###.... ###..## .#####.",
    "D": "######. ###..## ###..## ###..## ###..## ###..## ###..## ######.",
    "E": "###### ###... ###... #####. ###... ###... ###... ######",
    "F": "###### ###... ###... #####. ###... ###... ###... ###...",
    "G": ".#####. ###.### ###.... ###.... ###.### ###..## ###..## .#####.",
    "H": "###..## ###..## ###..## ####### ###..## ###..## ###..## ###..##",
    "I": "### ### ### ### ### ### ### ###",
    "J": "....## ....## ....## ....## ....## ###.## ###.## .####.",
    "K": "###..## ###.##. #####.. ####... ####... #####.. ###.##. ###..##",
    "L": "###... ###... ###... ###... ###... ###... ###... ######",
    "M": "###...### ####.#### ######### ###.#.### ###...### ###...### ###...### ###...###",
    "N": "###..## ####.## ####.## ####### ###.### ###.### ###..## ###..##",
    "O": ".#####. ###..## ###.### ####.## ####.## ###..## ###..## .#####.",
    "P": "######. ###..## ###..## ###..## ######. ###.... ###.... ###....",
    "Q": ".#####. ###..## ###..## ###..## ###..## ####.## ###.##. .###.##",
    "R": "######. ###..## ###..## ######. ###..## ###..## ###..## ###..#.",
    "S": ".#####. ###..## ###.... .#####. ....### ....### ###..## .#####.",
    "T": "######## ..###... ..###... ..###... ..###... ..###... ..###... ..###...",
    "U": "###..## ###..## ###..## ###..## ###..## ###..## ###..## .#####.",
    "V": "###..## ###..## ###..## ###..## .##.##. .#####. ..###.. ...#...",
    "W": "###...### ###...### ###...### ###.#.### ######### ######### ####.#### ###...###",
    "X": "###..## ###..## .#####. ..###.. ..###.. .#####. ###..## ###..##",
    "Y": "###..### ###..### .##..##. .######. ..####.. ..###... ..###... ..###...",
    "Z": "####### ....### ...###. ...##.. ..##... .###... ###.... #######",
    "0": ".#####. ###..## ###.### ####.## ####.## ###..## ###..## .#####.",
    "1": ".### #### .### .### .### .### .### .###",
    "2": ".#####. ###..## ....### ....##. ..###.. .##.... ###.... #######",
    "3": ".#####. ###..## ....### ..####. ....### ....### ###..## .#####.",
    "4": "....##. ...###. ..####. .##.##. ###.##. ####### ....##. ....##.",
    "5": "####### ###.... ###.... ######. ....### ....### ###..## .#####.",
    "6": ".#####. ###..## ###.... ######. ###..## ###..## ###..## .#####.",
    "7": "####### ....### ....##. ....##. ...##.. ...##.. ..##... ..##...",
    "8": ".#####. ###..## ###..## .#####. ###..## ###..## ###..## .#####.",
    "9": ".#####. ###..## ###..## ###..## .###### ....### ###..## .#####.",
    "!": "### ### ### ### .#. ... ### ###",
    "#": ".##.##. .##.##. ####### .##.##. .##.##. ####### .##.##. .##.##.",
    "%": "##...## ##..##. ...##.. ...##.. ..##... ..##... .##..## ##...##",
    ".": "## ##",
    "-": "#### ####",
    "/": "....## ....## ...##. ...##. ..##.. ..##.. .##... .##...",
}}
DROP = {"g": 2, "p": 2, "q": 2, "y": 2}  # rows below the baseline


def glyph(ch, cap):
    """Best whole-pixel version of one character: rows of booleans, and the baseline row."""
    drawn = BY_HAND.get(cap, {}).get(ch)
    if drawn:
        rows = [[c == "#" for c in row] for row in drawn.split()]
        if len(rows) == cap + 1:  # drawn one row taller: drop the first repeated row
            del rows[next(i for i in range(2, len(rows)) if rows[i] == rows[i - 1])]
        return np.array(rows), len(rows) - (DROP.get(ch, 0) if cap == 9 else 0)
    if ch == "R":
        return strive_r(cap), cap
    face = ImageFont.truetype(sys.argv[1], round(cap * SS / 0.8))
    pad = SS * 4
    w, h = int(face.getlength(ch)) + pad * 2, (cap * 2) * SS
    base = (cap + cap // 2) * SS
    big = Image.new("L", (w, h))
    ImageDraw.Draw(big).text((pad, base), ch, font=face, fill=255, anchor="ls")
    crack = 3 if cap < 10 else 5 if cap <= 16 else 7  # close gaps thinner than this
    if ch not in "%@#&":
        big = big.filter(ImageFilter.MaxFilter(crack)).filter(ImageFilter.MinFilter(crack))
    best = None
    box = big.getbbox()
    crop = big.crop((box[0], 0, box[2], h))
    ideal = crop.width / SS
    # Try small shifts and widths; keep the one whose pixels are most nearly full or empty.
    for width in {max(1, int(ideal)), max(1, round(ideal)), int(ideal) + 1}:
        for shift in range(0, SS, 2):
            canvas = Image.new("L", ((width + 1) * SS, h))
            canvas.paste(crop.resize((width * SS, h), Image.BILINEAR), (shift, 0))
            cover = np.asarray(canvas, float).reshape(h // SS, SS, width + 1, SS).mean((1, 3)) / 255
            blur = np.minimum(cover, 1 - cover).sum() / max(1.0, cover.sum()) + abs(width - ideal) * 0.04
            if best is None or blur < best[0]:
                best = (blur, cover > 0.5)
    rows = best[1]
    cols = np.where(rows.any(0))[0]
    rows = rows[:, cols[0]:cols[-1] + 1]
    return rows, cap + cap // 2


# Strive's R without its cracks, in the font's own units: left edge 35, slit 241 to 303, right edge 493.
R_SHAPE = [(35, 791), (270, 791), (380, 785), (440, 757), (475, 710), (490, 640), (493, 570), (488, 500), (472, 455),
    (440, 428), (380, 413), (445, 388), (485, 340), (493, 270), (493, 185), (303, 0), (303, 310), (285, 350), (241, 357), (241, 0), (35, 0)]
R_HOLE = [(241, 656), (285, 648), (303, 610), (303, 490), (241, 417)]


def strive_r(cap):
    """The R traced on whole pixels, so that its slit is never lost or smeared."""
    each = cap / 791
    slit = max(1, round(62 * each))
    ends = [0, round(206 * each)]
    ends += [ends[1] + slit, ends[1] + slit + round(190 * each)]
    big = Image.new("L", (ends[3] * SS, cap * SS))
    for shape, tone in ((R_SHAPE, 255), (R_HOLE, 0)):
        ImageDraw.Draw(big).polygon([(np.interp(x, [35, 241, 303, 493], ends) * SS, (791 - y) * each * SS) for x, y in shape], fill=tone)
    return np.asarray(big, float).reshape(cap, SS, ends[3], SS).mean((1, 3)) > 127


def outline(rows, base):
    """The pixels as whole shapes: every edge between ink and paper, followed around."""
    ink = {(x, y) for y, row in enumerate(rows) for x, on in enumerate(row) if on}
    steps = {}  # corner: the corners its edges lead to, ink always on the same hand
    for x, y in ink:
        for beside, a, b in (((x, y - 1), (x, y), (x + 1, y)), ((x + 1, y), (x + 1, y), (x + 1, y + 1)),
                             ((x, y + 1), (x + 1, y + 1), (x, y + 1)), ((x - 1, y), (x, y + 1), (x, y))):
            if beside not in ink:
                steps.setdefault(a, []).append(b)
    pen = TTGlyphPen(None)
    while steps:
        start = at = min(steps)
        way, corners = None, []
        while True:
            ahead = steps[at]
            # Where two pixels touch by a corner, turn right to stay on the same one.
            to = ahead[0] if len(ahead) == 1 else next(b for b in ahead if (b[0] - at[0], b[1] - at[1]) == (-way[1], way[0]))
            ahead.remove(to)
            if not ahead:
                del steps[at]
            now = (to[0] - at[0], to[1] - at[1])
            if now != way:
                corners.append(at)
            way, at = now, to
            if at == start:
                break
        points = [(x * UNIT, (base - y) * UNIT) for x, y in corners]
        pen.moveTo(points[0])
        for p in points[1:]:
            pen.lineTo(p)
        pen.closePath()
    return pen.glyph()


def build(item):
    size, cap = item
    gap = 1 if cap < 19 and size != 13 else 2
    names = [".notdef", "space"] + ["u%04X" % ord(c) for c in CHARS]
    glyphs = {n: TTGlyphPen(None).glyph() for n in names[:2]}
    metrics = {n: ((4 if size == 13 else max(3, round(cap * 0.32))) * UNIT, 0) for n in names[:2]}
    for c, n in zip(CHARS, names[2:]):
        rows, base = glyph(c, cap)
        glyphs[n] = outline(rows, base)
        metrics[n] = ((rows.shape[1] + gap) * UNIT, 0)
    fb = FontBuilder(size * UNIT, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap(dict([(32, "space"), (0xA0, "space")] + [(ord(c), n) for c, n in zip(CHARS, names[2:])]))
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    up, down = (cap + 2) * UNIT, -2 * UNIT
    fb.setupHorizontalHeader(ascent=up, descent=down)
    fb.setupNameTable({"familyName": "Strive Pixel %d" % size, "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=up, sTypoDescender=down, usWinAscent=up, usWinDescent=-down)
    fb.setupPost()
    fb.save(os.path.join(ART, "strive_%d.ttf" % size))


if __name__ == "__main__":
    with ProcessPoolExecutor(5) as pool:
        list(pool.map(build, SIZES.items()))
