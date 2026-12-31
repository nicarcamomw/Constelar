"""Draws the notices' small icons (android/.../drawable-*/ic_stat_*.png).

Android keeps only their shape: white in the status bar, in the notice's color
(or white on it) in the shade. So each world has a shape of its own, told
apart without color, and none is a disc held by a crescent.

    python3 tool/notice_icons.py      (needs pillow)
"""

import math
import pathlib

from PIL import Image, ImageChops, ImageDraw

RES = pathlib.Path(__file__).parent.parent / "android/app/src/main/res"
SIZES = {"mdpi": 24, "hdpi": 36, "xhdpi": 48, "xxhdpi": 72, "xxxhdpi": 96}

# Drawn on a grid of 24, large, and brought down.
K = 80
N = 24 * K


def layer():
    return Image.new("L", (N, N), 0)


def disc(x, y, r):
    m = layer()
    box = [(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K]
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m


def together(first, *rest):
    for m in rest:
        first = ImageChops.lighter(first, m)
    return first


def star(x, y, r, waist):
    """Four points."""
    m = layer()
    points = []
    for i in range(8):
        a = math.pi * i / 4 - math.pi / 2
        q = r if i % 2 == 0 else r * waist
        points.append(((x + q * math.cos(a)) * K, (y + q * math.sin(a)) * K))
    ImageDraw.Draw(m).polygon(points, fill=255)
    return m


def ray(x0, y0, x1, y1, w):
    """A line with round ends."""
    m = layer()
    a = math.atan2(y1 - y0, x1 - x0)
    dx, dy = -math.sin(a) * w / 2, math.cos(a) * w / 2
    corners = [(x0 + dx, y0 + dy), (x1 + dx, y1 + dy), (x1 - dx, y1 - dy), (x0 - dx, y0 - dy)]
    ImageDraw.Draw(m).polygon([(x * K, y * K) for x, y in corners], fill=255)
    return together(m, disc(x0, y0, w / 2), disc(x1, y1, w / 2))


def crescent(x, y, r, bx, by, br):
    return ImageChops.subtract(disc(x, y, r), disc(bx, by, br))


def sun(x, y, r, near, far, w):
    m = disc(x, y, r)
    for i in range(8):
        c, s = math.cos(math.pi * i / 4), math.sin(math.pi * i / 4)
        m = together(m, ray(x + near * c, y + near * s, x + far * c, y + far * s, w))
    return m


ICONS = {
    # The moon and a star: Tsuki's.
    "ic_stat_tsuki": lambda: together(
        crescent(11, 13, 9, 15.4, 9.4, 7.9), star(17.6, 7.2, 4.6, 0.27)
    ),
    # The sun and its rays: Sunny's.
    "ic_stat_sunny": lambda: sun(12, 12, 4.6, 7.3, 10.2, 1.9),
    # Both: what belongs to the whole app.
    "ic_stat_constelar": lambda: together(
        crescent(10.6, 13.4, 9.4, 14.6, 9.4, 9.0), sun(15.9, 8.1, 2.9, 4.7, 6.6, 1.45)
    ),
}

for name, draw in ICONS.items():
    shape = draw()
    for density, side in SIZES.items():
        icon = Image.new("RGBA", (side, side), (255, 255, 255, 0))
        icon.putalpha(shape.resize((side, side), Image.LANCZOS))
        icon.save(RES / f"drawable-{density}" / f"{name}.png", optimize=True)
