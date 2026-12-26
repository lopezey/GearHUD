import os
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H, K = 640, 360, 4
RAMP = [(8, 8, 11), (22, 5, 9), (42, 7, 13), (68, 9, 17), (98, 11, 20), (132, 13, 23), (168, 15, 27), (204, 18, 32), (232, 32, 42)]
WHITE, GOLD = (255, 255, 255), (255, 212, 21)
yy, xx = np.mgrid[0:H, 0:W].astype(float)
light = np.zeros((H, W))
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def cover(points):
    im = Image.new("L", (W * K, H * K))
    ImageDraw.Draw(im).polygon([(x * K, y * K) for x, y in points], fill=255)
    return np.asarray(im.resize((W, H), Image.BOX)) > 127


def between(a, b, at_a, at_b, bend=1.0):
    t = ((xx - a[0]) * (b[0] - a[0]) + (yy - a[1]) * (b[1] - a[1])) / ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2)
    return at_a + (at_b - at_a) * np.clip(t, 0, 1) ** bend


def glow(x, y, reach, bright, flat=1.0):
    return bright * np.clip(1 - np.hypot(xx - x, (yy - y) * flat) / reach, 0, 1) ** 1.4


def face(points, shade):
    global light
    light = np.where(cover(points), shade, light)


def shadow(points, keep):
    global light
    light = np.where(cover(points), light * keep, light)


def edge(a, b, bright, wide=1.2):
    d = np.hypot(b[0] - a[0], b[1] - a[1])
    n = (-(b[1] - a[1]) / d * wide, (b[0] - a[0]) / d * wide)
    face([a, b, (b[0] + n[0], b[1] + n[1]), (a[0] + n[0], a[1] + n[1])], bright)


light = np.maximum(glow(150, 20, 230, 3.6, 0.9), glow(520, 10, 170, 3.0, 1.1)) * (yy < 190)
face([(70, 0), (150, 0), (96, 200), (20, 200)], between((60, 0), (60, 170), 3.6, 1.2))
face([(150, 0), (232, 0), (150, 200), (96, 200)], between((150, 0), (190, 170), 1.6, 0.4))
face([(182, 0), (232, 0), (206, 70), (160, 92)], between((230, 0), (170, 90), 4.6, 2.2))
face([(0, 120), (200, 96), (200, 118), (0, 160)], between((0, 0), (200, 0), 0.4, 2.4))

face([(214, 40), (252, 12), (338, 10), (322, 44), (246, 66)], between((338, 10), (214, 60), 7.0, 4.8))
face([(338, 10), (352, 26), (398, 32), (386, 62), (322, 44)], between((338, 10), (390, 60), 6.2, 7.4))
face([(398, 32), (466, 74), (404, 96), (386, 62)], between((466, 74), (390, 50), 8.4, 6.6))
face([(214, 40), (246, 66), (262, 118), (222, 146), (200, 92)], between((246, 66), (205, 140), 4.4, 1.6))
face([(246, 66), (322, 44), (386, 62), (372, 108), (262, 118)], between((386, 62), (262, 118), 6.6, 3.4))
face([(386, 62), (404, 96), (466, 74), (396, 134), (372, 108)], between((440, 90), (380, 130), 5.6, 2.6))
face([(262, 118), (372, 108), (396, 134), (300, 172), (222, 146)], between((330, 108), (300, 170), 3.6, 0.8))
shadow([(292, 0), (314, 0), (250, 180), (222, 180)], 0.45)
for a, b, v in (((214, 40), (252, 12), 7.6), ((252, 12), (338, 10), 8), ((352, 26), (398, 32), 8), ((398, 32), (466, 74), 8.4), ((246, 66), (322, 44), 7.4), ((322, 44), (386, 62), 7.8), ((386, 62), (404, 96), 7.4)):
    edge(a, b, v)

low = yy > 176
light = np.where(low & (light > 0) & (yy > 200), 0, light)
face([(176, 314), (262, 226), (330, 196), (640, 130), (640, 360), (300, 360)], between((200, 322), (560, 210), 8.0, 2.2, 0.8))
face([(262, 226), (330, 196), (640, 130), (640, 214), (430, 238), (300, 246)], between((262, 240), (560, 190), 4.4, 0.6, 0.7))
face([(430, 238), (640, 214), (640, 360), (470, 360)], between((440, 350), (610, 230), 5.4, 1.6))
shadow([(384, 180), (424, 180), (344, 360), (290, 360)], 0.3)
shadow([(424, 180), (432, 180), (356, 360), (344, 360)], 0.62)
shadow([(520, 160), (540, 160), (494, 360), (468, 360)], 0.42)
shadow([(414, 300), (640, 262), (640, 278), (408, 318)], 0.5)
for a, b, v in (((176, 314), (262, 226), 8.4), ((300, 246), (384, 241), 6.4), ((432, 238), (516, 228), 5.2)):
    edge(a, b, v)
edge((300, 360), (176, 314), 3.0)

light *= np.clip((xx + 6) / 70, 0, 1) * np.clip((W + 4 - xx) / 60, 0, 1)
step = np.clip(np.floor(light + 0.5 + BAYER[yy.astype(int) % 4, xx.astype(int) % 4] * 0.55), 0, len(RAMP) - 1).astype(int)
art = np.array(RAMP, np.uint8)[step]

im = Image.fromarray(art)
draw = ImageDraw.Draw(im)
for line in ((355, 0, 640, 62), (410, 0, 478, 130), (0, 318, 150, 360), (110, 250, 170, 360), (54, 20, 10, 200), (632, 160, 586, 348)):
    draw.line(line, fill=WHITE)
for x, y in ((312, 88), (348, 258)):
    c, s = np.cos(-0.2), np.sin(-0.2)
    at = lambda u, v: (x + u * c - v * s, y + u * s + v * c)
    draw.polygon([at(-90, -32), at(-14, -32), at(-18, -17), at(-94, -17)], fill=RAMP[0])
    draw.line([at(-92, -17), at(-18, -17), at(-13, -34)], fill=GOLD)
ink = np.asarray(Image.open(sys.argv[1]).convert("LA"))[..., 1] > 0
art = np.array(im)
art[ink] = 255
Image.fromarray(art).quantize(16, dither=0).save(sys.argv[2], optimize=True)
print(os.path.getsize(sys.argv[2]))
