"""Bakes the BURST logo, Beat lettering and gauge at the size the game draws them.

    python tools/bake_extra.py <folder with TXT_Burst_Full, TXT_Battle_Beat, Bottom_Tension_Gauge>

Writes GearHUD/art/burst_small, burst_low, burst_big, num_beat and hud_gauge.webp. Edges are whole
pixels: soft ones read as blur once the game stretches its small screen.
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art")
CREAM, TEAL, GLOW, INK = (244, 255, 226), (0, 92, 112), (126, 236, 255), (8, 20, 34)


def load(name):
    return Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")


def save(name, px):
    img = Image.fromarray(px.astype("uint8"), "RGBA")
    img = img.crop(img.getbbox())
    img.save(os.path.join(OUT, name + ".webp"), lossless=True, quality=100, method=6)
    print(name, img.size)


def grow(mask, by):
    img = Image.fromarray(mask.astype("uint8") * 255)
    for _ in range(by):
        img = img.filter(ImageFilter.MaxFilter(3))
    return np.asarray(img) > 0


def shrink(mask, size, level):
    img = Image.fromarray(mask.astype("uint8") * 255).resize(size, Image.LANCZOS)
    return np.asarray(img) > level


# The letters are found by colour, so the soft glow can be swapped for a hard rim.
def burst(name, scale, rim, halo):
    src = load("TXT_Burst_Full")
    px = np.asarray(src).astype(int)
    r, g, b, a = [px[..., i] for i in range(4)]
    big_b = (a > 200) & (r > 200) & (g > 225)
    small = (a > 200) & (r < 60) & (g < 175)
    pad = 8
    size = (round(src.width * scale), round(src.height * scale))
    b_mask = np.pad(shrink(big_b, size, 110), pad)
    s_mask = np.pad(shrink(small, size, 90), pad)
    out = np.zeros(b_mask.shape + (4,), int)
    letters = b_mask | s_mask
    if halo:
        out[grow(letters, rim + halo)] = GLOW + (96,)
    out[grow(letters, rim)] = GLOW + (255,)
    out[s_mask] = TEAL + (255,)
    edge = grow(b_mask, 1) & ~b_mask & ~s_mask
    out[edge] = (20, 120, 190, 255)
    out[b_mask] = CREAM + (255,)
    save(name, out)


# At bar height the art's thin letters fall apart, so these four are drawn by hand.
URST = ["#..#.###...##.###", "#..#.#..#.#....#.", "#..#.#..#.#....#.", "#..#.###...#...#.", "#..#.#.#....#..#.",
        "#..#.#..#...#..#.", ".##..#..#.##...#."]


def burst_small():
    src = load("TXT_Burst_Full")
    px = np.asarray(src).astype(int)
    big_b = (px[..., 3] > 200) & (px[..., 0] > 200) & (px[..., 1] > 225)
    size = (round(src.width * 0.155), round(src.height * 0.155))
    b_mask = np.pad(shrink(big_b, size, 110), 8)
    ys, xs = np.nonzero(b_mask)
    b_mask = b_mask[ys.min() - 2:ys.max() + 3, xs.min() - 2:]
    s_mask = np.zeros(b_mask.shape, bool)
    left, top = xs.max() - xs.min() + 1, ys.max() - ys.min() - 6
    for y, row in enumerate(URST):
        for x, dot in enumerate(row):
            s_mask[top + y, left + x] = dot == "#"
    out = np.zeros(b_mask.shape + (4,), int)
    out[grow(s_mask, 1)] = GLOW + (255,)
    out[s_mask] = (0, 58, 84, 255)
    out[grow(b_mask, 1)] = (14, 84, 150, 255)
    out[b_mask] = CREAM + (255,)
    save("burst_small", out)


# The plain word on a burst bar that is still filling up. White, so the game can tint it.
LOW = ["###..#..#.###...###.#####", "#..#.#..#.#..#.#......#..", "###..#..#.#..#.#......#..", "#..#.#..#.###...##....#..",
       "#..#.#..#.#.#.....#...#..", "#..#.#..#.#..#....#...#..", "###...##..#..#.###....#.."]


def burst_low():
    out = np.zeros((len(LOW), len(LOW[0]), 4), int)
    out[np.array([[dot == "#" for dot in row] for row in LOW])] = 255
    save("burst_low", out)


def beat():
    src = load("TXT_Battle_Beat")
    src = src.crop(src.getbbox())
    src = src.resize((round(src.width * 96 / src.height), 96), Image.LANCZOS)
    px = np.asarray(src).astype(int)
    a, bright = px[..., 3], px[..., :3].max(axis=2)
    out = np.zeros(px.shape, int)
    out[a > 90] = (248, 240, 104, 255)
    out[(a > 128) & (bright < 128)] = (10, 11, 14, 255)
    save("num_beat", out)


def gauge():
    src = load("Bottom_Tension_Gauge")
    a = np.asarray(src.crop(src.getbbox()).resize((220, 10), Image.BOX))[..., 3]
    out = np.full(a.shape + (4,), 255)
    out[..., 3] = np.where(a > 200, 255, 0)
    print(out[..., 3][:3, :4] // 255)
    save("hud_gauge", out)


burst_small()
burst_low()
burst("burst_big", 0.46, 1, 2)
beat()
gauge()
