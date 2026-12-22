"""Shrinks the source art to the size the game draws it (640x360 screen).

    python tools/bake_art.py <folder with the source PNGs>

Writes GearHUD/art/*.webp.
"""
import os, sys
import numpy as np
from PIL import Image, ImageChops, ImageFilter

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "GearHUD", "art")
SCREEN = (640, 360)
RISE = 0.17  # how steeply KO words climb to the right; matches KoMoment.gd


def load(name):
    return Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")


def fit(img, width):
    return img.resize((width, round(width * img.height / img.width)), Image.LANCZOS)


# x' = x + lean * y, y' = y - RISE * x, around the middle of a screen-sized canvas.
def tilt(img, width, lean):
    img = fit(img, width)
    d = 1 + lean * RISE
    a, b, c, e = 1 / d, -lean / d, RISE / d, 1 / d
    cx, cy = SCREEN[0] / 2, SCREEN[1] / 2
    return img.transform(SCREEN, Image.AFFINE, (
        a, b, img.width / 2 - a * cx - b * cy, c, e, img.height / 2 - c * cx - e * cy), Image.BICUBIC)


# Lossless WebP, a good deal smaller than PNG. First, hidden colour is cleared and shades
# are rounded by at most 4 in 255. Empty margins go too, evenly, so the middle stays put.
def save(name, img):
    px = np.asarray(img.convert("RGBA")).astype(int)
    px = np.minimum(255, (px + 4) // 8 * 8 + (px >= 252) * 7)
    px[px[..., 3] == 0] = 0
    img = Image.fromarray(px.astype("uint8"), "RGBA")
    if name.startswith("ko_") and name != "ko_time_ring":
        x0, y0, x1, y1 = img.getbbox()
        x, y = min(x0, img.width - x1), min(y0, img.height - y1)
        img = img.crop((x, y, img.width - x, img.height - y))
    img.save(os.path.join(OUT, name + ".webp"), lossless=True, quality=100, method=6)


# Whole pixels only: soft edges read as blur once the game stretches its small screen.
# Every colour goes to full strength or ink. Wide soft shadows become one flat shade.
def crisp(img):
    px = np.asarray(img.convert("RGBA")).astype(float)
    rgb, a = px[..., :3], px[..., 3]
    top = rgb.max(axis=2)
    bright = top >= 128
    out = np.zeros(px.shape)
    out[..., :3] = np.where(bright[..., None], np.minimum(255, rgb * 255 / np.maximum(top, 1)[..., None]), 8)
    soft = Image.fromarray(((a > 48) & (a <= 150) & ~bright).astype("uint8") * 255)
    soft = np.asarray(soft.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))) > 0
    out[..., 3] = np.where(a > 128, 255, 0)
    out[soft & (a <= 150)] = (8, 8, 8, 96)
    img = Image.fromarray(out.round().astype("uint8"), "RGBA")
    even = Image.new("RGBA", (img.width + img.width % 2, img.height + img.height % 2))  # so its middle is a whole pixel
    even.paste(img)
    return even


def black(img):
    out = Image.new("RGBA", img.size)
    out.paste((0, 0, 0, 255), (0, 0), img.getchannel("A").point(lambda v: 255 if v > 110 else 0))
    return out.crop(out.getbbox())


# The numbers are see-through in the source, fading towards the top. Drawn solid instead,
# with the fade as shading, so their shape holds at every size.
def solid(img):
    px = np.asarray(img).astype(float)
    a, bright = px[..., 3], px[..., :3].max(axis=2) >= 128
    shade = np.where(bright, 140 + 115 * np.minimum(1, a / 170), 16) // 8 * 8
    out = np.dstack([shade] * 3 + [np.where(np.where(bright, a > 44, a > 150), 255, 0)])
    return Image.fromarray(out.astype("uint8"), "RGBA")


for name, word, cut, lean in [("slash", "TXT_SLASH01", "TXT_SLASH02", -0.19), ("perfect", "TXT_PERFECT_00", "TXT_PERFECT_01", 0.45),
                              ("draw", "TXT_DRAW_00", None, -0.19)]:
    save("ko_" + name, crisp(tilt(load(word), 500, lean)))
    if cut:
        save("ko_" + name + "_cut", crisp(tilt(load(cut), 500, lean)))
# TIME'S UP stands upright, with a coral U. Its ring art is one quarter of the circle.
time_up = load("TXT_TIMEUP_00")
u = load("TXT_TIMEUP_02")
top, bottom = u.getbbox()[1], u.getbbox()[3]
coral = Image.new("RGBA", u.size)
for y in range(top, bottom):
    t = (y - top) / (bottom - top)
    coral.paste(tuple(round(a + (b - a) * t) for a, b in zip((255, 152, 134), (255, 219, 205))) + (255,), (0, y, u.width, y + 1))
save("ko_time", crisp(fit(time_up, 480)))
save("ko_time_u", crisp(fit(Image.composite(ImageChops.multiply(u, coral), Image.new("RGBA", u.size), u.getchannel("A")), 480)))
save("ko_time_ring", crisp(fit(load("TXT_TIMEUP_01"), 360)))
save("splatter", crisp(fit(load("SLASH_Eff01"), 400)))
save("duel", crisp(fit(load("TXT_DUEL"), 420)))
save("rock", crisp(fit(load("TXT_LetsRock_RocK"), 370)))
save("lets", crisp(fit(load("TXT_LetsRock_Lets"), 160)))
for i, width in enumerate([165, 330, 330, 330], 1):
    save("zap%d" % i, crisp(fit(load("SLASH_Eff02_%02d" % i), width)))
for name, src, width in [("gear_duel", "Battle_Eff_00", 300), ("gear_rock", "Battle_Eff_01", 330), ("gear_vs", "BattleDemo_HorH_01", 190),
                         ("gear_vs_broken", "BattleDemo_HorH_00", 190), ("vs", "BattleDemo_HorH_02", 105)]:
    save(name, crisp(fit(load(src), width)))
for name, src, width in [("hud_clock", "Gauge_BG_Top", 208), ("hud_bar", "Gauge_BG_Top02", 130), ("hud_wing", "Gauge_BG_Top_03", 60)]:
    save(name, black(fit(load(src), width)))
# Strive turns this gear so its long spike points down.
save("hud_portrait", black(fit(load("Gauge_BG_Bottom"), 84).rotate(90)))
for sheet, prefix in [("Battle_Num_Beat02", "num"), ("Battle_Num_Beat", "num_word")]:
    grid = load(sheet)
    for n in range(10):
        x, y = n % 4 * 500, n // 4 * 683
        cell = grid.crop((x, y, x + 500, y + 683))
        cell = cell.crop(cell.getbbox())
        save("%s%d" % (prefix, n), solid(cell.resize((round(236 * cell.width / cell.height), 236), Image.LANCZOS)))
