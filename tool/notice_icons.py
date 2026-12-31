"""Draws the notices' small icons (android/.../drawable-*/ic_stat_*.png).

Android keeps only their shape: white in the status bar, in the notice's color
(or white on it) in the shade. So each world has a shape of its own, told
apart without color.

What belongs to both has a picture too, beside its words: only there can two
colors stand together.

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


def star(x, y, r, wide=None, waist=0.13):
    """Four points with curved sides."""
    wide = wide or r
    tips = [(0, -r), (wide, 0), (0, r), (-wide, 0)]
    points = []
    for i in range(4):
        (x0, y0), (x1, y1) = tips[i], tips[(i + 1) % 4]
        cx, cy = (x0 + x1) * waist, (y0 + y1) * waist
        for j in range(24):
            t = j / 24
            a, b, c = (1 - t) ** 2, 2 * t * (1 - t), t * t
            points.append(((x + a * x0 + b * cx + c * x1) * K, (y + a * y0 + b * cy + c * y1) * K))
    m = layer()
    ImageDraw.Draw(m).polygon(points, fill=255)
    return m


def around(x, y, r, turn):
    """The point at [turn] (of a whole one, from the top) round (x, y)."""
    a = (turn - 0.25) * 2 * math.pi
    return x + r * math.cos(a), y + r * math.sin(a)


def crescent(x, y, r, bx, by, br):
    return ImageChops.subtract(disc(x, y, r), disc(bx, by, br))


def hollow(x, y, r, bx, by, br, w=1.5):
    """A crescent's outline."""
    return ImageChops.subtract(
        crescent(x, y, r, bx, by, br), crescent(x, y, r - w, bx, by, br + w)
    )


def shared_moon():
    """The moon that shares its place with the sun."""
    return hollow(10.4, 13.6, 10, 14.6, 10, 9)


def orbited_sun():
    """A ball, and three stars on the ring round it."""
    ring = ImageChops.subtract(disc(12, 12, 9.3), disc(12, 12, 8.2))
    stars = [(0.12, 3.6), (0.477, 2.7), (0.788, 2.2)]
    for turn, r in stars:
        # The ring stops short of each star.
        ring = ImageChops.subtract(ring, disc(*around(12, 12, 8.75, turn), r + 0.3))
    return together(
        ring, disc(12, 12, 4.7), *[star(*around(12, 12, 8.75, t), r) for t, r in stars]
    )


def crowned_sun(x, y, k):
    """A ball in a crown of stars: the sun when it's drawn small."""
    crown = [
        star(*around(x, y, 8.9 * k, i / 8), (1.9 if i % 2 else 2.9) * k, waist=0.16)
        for i in range(8)
    ]
    return together(disc(x, y, 4.7 * k), *crown)


ICONS = {
    # The moon and two stars: Tsuki's.
    "ic_stat_tsuki": lambda: together(
        hollow(11.2, 12.8, 10.2, 15.5, 9.4, 8.9),
        star(16.4, 7.6, 5.2, wide=4.2, waist=0.1),
        star(20.9, 13, 2.5),
    ),
    # The sun and the stars that go round it: Sunny's.
    "ic_stat_sunny": orbited_sun,
    # Both: what belongs to the whole app.
    "ic_stat_constelar": lambda: together(shared_moon(), crowned_sun(16, 8, 0.62)),
}

for name, draw in ICONS.items():
    shape = draw()
    for density, side in SIZES.items():
        icon = Image.new("RGBA", (side, side), (255, 255, 255, 0))
        icon.putalpha(shape.resize((side, side), Image.LANCZOS))
        icon.save(RES / f"drawable-{density}" / f"{name}.png", optimize=True)

SIDE = 256
picture = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
for shape, color in [
    (shared_moon(), (0x5B, 0xC2, 0xFF)),
    (crowned_sun(16, 8, 0.62), (0xFF, 0xC4, 0x54)),
]:
    one = Image.new("RGBA", (SIDE, SIDE), (*color, 0))
    one.putalpha(shape.resize((SIDE, SIDE), Image.LANCZOS))
    picture.alpha_composite(one)
(RES / "drawable-nodpi").mkdir(exist_ok=True)
picture.save(RES / "drawable-nodpi/notice_constelar.png", optimize=True)
