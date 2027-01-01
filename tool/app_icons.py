"""Draws the app's own icons, as a font: ConstelarIcons (lib/core/theme).

The worlds' marks, as in the notices (notice_icons.py), but with a heavier
line and the moon filled: in the app they stand small, beside Material's.

    python3 tool/app_icons.py      (needs fonttools and skia-pathops)
"""

import math
import pathlib

import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen

OUT = pathlib.Path(__file__).parent.parent / "assets/fonts/ConstelarIcons.ttf"
# A grid of 24, as Material's.
K = 40
EM = 24 * K


def disc(x, y, r):
    p = pathops.Path()
    k = r * 0.5522847498
    pen = p.getPen()
    pen.moveTo((x + r, y))
    pen.curveTo((x + r, y + k), (x + k, y + r), (x, y + r))
    pen.curveTo((x - k, y + r), (x - r, y + k), (x - r, y))
    pen.curveTo((x - r, y - k), (x - k, y - r), (x, y - r))
    pen.curveTo((x + k, y - r), (x + r, y - k), (x + r, y))
    pen.closePath()
    return p


def star(x, y, r, wide=None, waist=0.13):
    """Four points with curved sides."""
    wide = wide or r
    tips = [(0, -r), (wide, 0), (0, r), (-wide, 0)]
    p = pathops.Path()
    pen = p.getPen()
    pen.moveTo((x + tips[0][0], y + tips[0][1]))
    for i in range(4):
        (x0, y0), (x1, y1) = tips[i], tips[(i + 1) % 4]
        cx, cy = (x0 + x1) * waist, (y0 + y1) * waist
        pen.qCurveTo((x + cx, y + cy), (x + x1, y + y1))
    pen.closePath()
    return p


def less(a, *rest):
    for b in rest:
        a = pathops.op(a, b, pathops.PathOp.DIFFERENCE)
    return a


def together(a, *rest):
    for b in rest:
        a = pathops.op(a, b, pathops.PathOp.UNION)
    return a


def around(x, y, r, turn):
    a = (turn - 0.25) * 2 * math.pi
    return x + r * math.cos(a), y + r * math.sin(a)


def moon():
    """The moon and two stars."""
    return together(
        less(disc(11, 13, 9.9), disc(15.4, 9.5, 8.7)),
        star(16.6, 7.5, 5, wide=4.2),
        star(21.2, 13.3, 2.5, waist=0.16),
    )


def sun():
    """A ball, and three stars on the ring round it."""
    c, far = (12, 12), 9.1
    ring = less(disc(*c, 9.9), disc(*c, 8.3))
    stars = [(0.125, 3.9), (0.475, 3.0), (0.79, 2.7)]
    for turn, r in stars:
        ring = less(ring, disc(*around(*c, far, turn), r + 0.2))
    return together(
        ring, disc(*c, 5), *[star(*around(*c, far, t), r, waist=0.16) for t, r in stars]
    )


# The codes that ConstelarIcons gives.
ICONS = {0xE900: ("moon", moon()), 0xE901: ("sun", sun())}


def glyph(path):
    pen = TTGlyphPen(None)

    class Flip:
        """From the grid (down) to the font (up)."""

        def __init__(self, to):
            self.to = to

        def __getattr__(self, name):
            draw = getattr(self.to, name)
            return lambda *pts: draw(*[(p[0] * K, EM - p[1] * K) for p in pts])

    path.draw(Flip(Cu2QuPen(pen, 0.5, reverse_direction=False)))
    return pen.glyph()


names = [".notdef"] + [n for n, _ in ICONS.values()]
font = FontBuilder(EM, isTTF=True)
font.setupGlyphOrder(names)
font.setupCharacterMap({code: n for code, (n, _) in ICONS.items()})
font.setupGlyf({".notdef": TTGlyphPen(None).glyph(), **{n: glyph(p) for n, p in ICONS.values()}})
font.setupHorizontalMetrics({n: (EM, 0) for n in names})
font.setupHorizontalHeader(ascent=EM, descent=0)
font.setupNameTable({"familyName": "ConstelarIcons", "styleName": "Regular"})
font.setupOS2(sTypoAscender=EM, sTypoDescender=0, usWinAscent=EM, usWinDescent=0)
font.setupPost()
OUT.parent.mkdir(parents=True, exist_ok=True)
font.save(OUT)
print(OUT, OUT.stat().st_size, "bytes")
