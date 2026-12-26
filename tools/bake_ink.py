import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

W, H, K = 640, 360, 4
yy, xx = np.mgrid[0:H * K, 0:W * K] / float(K)


def noise(seed, size):
    r = np.random.RandomState(seed)
    small = r.rand(int(H / size) + 4, int(W / size) + 4)
    big = nd.zoom(small, size * K, order=3)[:H * K, :W * K]
    return (big - big.mean()) / big.std()


def dab(field, x, y, long, wide, turn, weight=1.0):
    a = np.radians(turn)
    u = (xx - x) * np.cos(a) + (yy - y) * np.sin(a)
    v = -(xx - x) * np.sin(a) + (yy - y) * np.cos(a)
    field += weight * np.exp(-((u / long) ** 2 + (v / wide) ** 2))


def paint(dabs, solid, seed, rough=1.0):
    field = np.zeros((H * K, W * K))
    for d in dabs:
        dab(field, *d)
    bend_x = 3.2 * noise(seed, 13) + 1.3 * noise(seed + 1, 5)
    bend_y = 3.2 * noise(seed + 2, 13) + 1.3 * noise(seed + 3, 5)
    at = [(yy + bend_y * rough) * K, (xx + bend_x * rough) * K]
    field = nd.map_coordinates(field, at, order=1, mode="nearest")
    field += 0.07 * noise(seed + 4, 4) + 0.05 * noise(seed + 5, 2.2)
    wet = field > 0.5
    wet |= solid(nd.map_coordinates(xx, at, order=1, mode="nearest"), nd.map_coordinates(yy, at, order=1, mode="nearest"))
    return wet


def needles(wet, lines):
    for x0, y0, x1, y1, w in lines:
        d = np.hypot(x1 - x0, y1 - y0)
        t = ((xx - x0) * (x1 - x0) + (yy - y0) * (y1 - y0)) / d ** 2
        off = np.abs((xx - x0) * (y1 - y0) - (yy - y0) * (x1 - x0)) / d
        wet |= (t > 0) & (t < 1) & (off < w * (1 - t) + 0.35)
    return wet


def pixels(wet):
    out = wet.reshape(H, K, W, K).mean(axis=(1, 3)) > 0.5
    for keep, least in ((out, 5), (~out, 4)):
        marks, n = nd.label(keep)
        sizes = nd.sum(keep, marks, range(1, n + 1))
        for i, size in enumerate(sizes):
            if size < least:
                out[marks == i + 1] = not out[marks == i + 1][0]
    return out


def strip(side):
    t = np.linspace(-1.3, 1.3, 400)
    x = 320 + 324 * (0.74 * t + 0.26 * t ** 3)
    half = 34 * (1 + 0.7 * t * t)
    return np.interp(xx, x + side * half * 0.2, 177 - (x - 320) * 0.2 + side * half)


above = yy < strip(-1) + 5
below = yy > strip(1) - 5

left = needles(paint([
    (12, 134, 26, 17, 12), (38, 150, 24, 17, 25), (52, 164, 22, 12, 0),
    (58, 134, 6, 14, 20), (66, 117, 10, 12, 35, 1.1), (76, 106, 7, 7, 0, 1.1), (84, 98, 5, 6, 30, 1.0),
    (52, 116, 4, 10, -10, 0.9), (80, 122, 7, 4, -30, 0.9),
    (84, 161, 16, 5, -8), (104, 154, 11, 9, -15, 1.2), (118, 150, 6, 6, 0, 1.0),
    (106, 128, 6, 4, -25, 1.0), (72, 113, 3.4, 2.2, 40, -1.6), (64, 127, 2, 3.4, 15, -1.3), (28, 124, 7, 2.4, 20, -1.2)],
    lambda x, y: (y > 124 + 0.42 * x) & (x < 58), 11, 0.8) & above,
    [(50, 138, 61, 84, 1.5), (62, 146, 99, 138, 1.1)])

top = needles(paint([
    (610, 42, 26, 18, -35), (590, 62, 18, 11, -30),
    (572, 36, 13, 7, 35), (558, 28, 6, 6, 20, 1.0),
    (564, 62, 14, 8, 15), (546, 55, 7, 7, 0, 1.1), (566, 76, 13, 4, -15), (530, 74, 6, 4, -14, 0.9)],
    lambda x, y: (x > 598) & (y > 34 - 0.5 * (x - 598)), 41, 0.8) & above & (yy > 21), [])

right = needles(paint([
    (616, 204, 26, 26, 10), (590, 188, 30, 13, 8),
    (556, 186, 20, 5, 4), (536, 185, 8, 5, 0, 0.9),
    (566, 205, 14, 7, 8), (548, 208, 5, 5, 0, 0.9),
    (590, 226, 14, 8, -35, 1.1), (576, 238, 11, 6, -20, 1.2), (564, 243, 6, 5, 0, 1.0),
    (602, 238, 4, 10, 15, 0.9), (546, 224, 7, 5, -20, 1.1),
    (630, 230, 12, 10, 0), (612, 246, 5, 5, 0, -1.0)],
    lambda x, y: (x > 600) & (y < 222) | (x > 584) & (y < 192), 77, 0.8) & below & (yy < 280),
    [(604, 214, 562, 219, 1.2)])

wet = pixels(left | top | right)
art = np.zeros((H, W, 4), np.uint8)
art[wet] = 255
Image.fromarray(art).convert("LA").save(sys.argv[1], optimize=True)
