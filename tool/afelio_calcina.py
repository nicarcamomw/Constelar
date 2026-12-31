#!/usr/bin/env python3
"""Afelio's power over his own drawing: what's near him calcines.

    python3 tool/afelio_calcina.py <cut-out.webp> <out.webp>

His art came with pale, gentle fire. His isn't fire: it unmakes matter, black
at the heart with gold and violet edges (docs/DISENOS_NUEVOS.md). Over the
750x1000 cut-out of tool/import_usurpador.dart and tool/usurpador_edges.py
this puts the eclipse in his chest and in his palms, gives the pale swirls
its colours, and eats the hem of the cloak and the ground into flakes of
glowing ash that rise. Same picture every time (a fixed seed). Needs pillow,
numpy and scipy.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

W, H = 750, 1000
rnd = random.Random(11)
rng = np.random.default_rng(11)
GOLD, HOT = np.array([255, 178, 58.0]), np.array([255, 236, 170.0])
VIOLET, DEEP = np.array([142, 70, 224.0]), np.array([58, 22, 104.0])
CHAR = np.array([20, 13, 18.0])
ASH = [(74, 60, 62), (56, 45, 52), (92, 76, 68), (42, 32, 42)]

# The middle of each eclipse and its radius.
CHEST = (347, 331, 21)
PALMS = [(121, 477, 13), (553, 512, 13)]

# Where his fire runs, off his skin and his clothes.
FLAMES = [
    [(20, 330), (105, 215), (215, 195), (262, 205), (262, 262), (212, 262), (200, 330), (170, 440), (212, 470), (232, 490), (205, 545), (168, 575), (142, 612), (90, 612), (20, 560)],
    [(478, 470), (530, 440), (556, 420), (610, 400), (562, 372), (545, 300), (640, 300), (700, 380), (690, 470), (640, 520), (640, 612), (540, 612), (478, 580)],
    [(205, 25), (375, 25), (372, 60), (330, 82), (290, 95), (290, 190), (205, 190)],
    [(385, 20), (570, 20), (570, 330), (512, 270), (470, 232), (425, 215), (422, 95), (385, 75)],
    [(505, 215), (590, 215), (590, 320), (545, 320), (540, 262)],
]


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(*cells):
    """Value noise, 0..1, of cells that many pixels wide."""
    out = np.zeros((H, W))
    for k, c in enumerate(cells):
        g = rng.random((H // c + 3, W // c + 3))
        out += nd.zoom(g, c, order=3)[:H, :W] / 2**k
    return (out - out.min()) / (out.max() - out.min())


def over(base, top):
    """[top] over [base], both float RGBA with straight alpha, 0..255."""
    at, ab = top[..., 3:] / 255, base[..., 3:] / 255
    a = at + ab * (1 - at)
    rgb = (top[..., :3] * at + base[..., :3] * ab * (1 - at)) / np.maximum(a, 1e-4)
    return np.dstack([rgb, a * 255])


def down(im, size):
    return im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def heat(h):
    """0 at the tip of a flame, 1 at its heart: violet, gold, white-hot."""
    stops = [(0.0, DEEP), (0.3, VIOLET), (0.52, VIOLET * 0.45 + np.array([255, 96, 90.0]) * 0.55), (0.7, GOLD), (1.0, HOT)]
    x = [s for s, _ in stops]
    return np.dstack([np.interp(h, x, [c[i] for _, c in stops]) for i in range(3)])


def eclipse(cx, cy, r, crown, seed):
    """A black heart with a hot rim and, past it, a [crown] of uneven rays
    that fades, longer upward. Drawn large and brought down."""
    z, m = 4, int(r + crown * 2.4)
    v, u = np.mgrid[-m * z : m * z, -m * z : m * z].astype(float) / z
    g = np.random.default_rng(seed)
    flat, an = np.hypot(u, v), np.arctan2(v, u)
    rays = sum(np.cos(an * f + g.uniform(0, 6.28)) for f in (5, 9, 14, 23)) / 4
    up = np.clip(-v / np.maximum(flat, 1), 0, 1)
    h = np.clip(1 - (flat - r) / (crown * (0.75 + 0.45 * rays + 0.8 * up**2)), 0, 1)
    out = np.dstack([heat(h), smooth(h, 0.0, 0.55) * 255])
    out[flat < r + 1.6] = (*HOT, 255)
    out[flat < r] = (*(CHAR * 0.4), 255)
    page = Image.new("RGBA", (W, H))
    page.paste(down(Image.fromarray(out.astype(np.uint8), "RGBA"), (2 * m, 2 * m)), (int(cx) - m, int(cy) - m))
    return np.asarray(page).astype(float)


def main(src, dst):
    im = np.asarray(Image.open(src).convert("RGBA")).astype(float)
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    rgb, a = im[..., :3].copy(), im[..., 3].copy()
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    chroma = rgb.max(2) - rgb.min(2)

    # The pale swirls, in the fire's own colours: violet where they were
    # lilac or thin out, gold to white-hot where they were lit.
    where = Image.new("L", (W, H))
    for p in FLAMES:
        ImageDraw.Draw(where).polygon(p, fill=255)
    where = np.asarray(where.filter(ImageFilter.GaussianBlur(3))) / 255
    warm = rgb[..., 0] - rgb[..., 2]
    pale = where * smooth(lum, 118, 150) * smooth(a, 20, 120)
    h = np.clip(0.18 + 0.5 * smooth(warm, 8, 70) + 0.45 * smooth(lum, 205, 252) - 0.12 * smooth(lum, 190, 130), 0, 1)
    h = nd.gaussian_filter(h, 0.7)
    rgb += (heat(h) * (0.62 + 0.38 * smooth(lum, 110, 215))[..., None] - rgb) * (pale * 0.94)[..., None]
    # The smoke at his feet is ash, not steam.
    low = (yy > 762) & (yy < 885) & (lum > 110) & (chroma < 75) & ((xx < 195) | (xx > 505) | (yy > 805))
    ash = nd.gaussian_filter(low.astype(float), 1.2)[..., None]
    rgb += (rgb * 0.42 + DEEP * 0.3 - rgb) * ash * 0.85

    # What's being unmade: the cloak's hem and the ground's rim.
    eaten = np.maximum.reduce([
        smooth(xx, 215, 70) * smooth(yy, 570, 760),
        smooth(xx, 545, 640) * smooth(yy, 590, 735),
        smooth(np.abs(xx - 350), 195, 300) * smooth(yy, 850, 885),
        smooth(yy, 915, 990) * 0.8,
    ])
    edge = noise(40, 14, 5) - eaten * 0.72 + 0.02  # below 0 is gone
    touched, solid = eaten > 0.02, a > 40
    burn = np.where(touched & solid, edge, 1.0)
    rgb += (CHAR - rgb) * ((1 - smooth(burn, 0.05, 0.16)) * 0.88)[..., None]
    for color, lo, hi in ((DEEP, 0.045, 0.075), (VIOLET, 0.026, 0.05), (GOLD, 0.006, 0.026)):
        rgb += (color - rgb) * (1 - smooth(burn, lo, hi))[..., None]
    a = np.where(touched, a * smooth(edge, -0.008, 0.004), a)
    # Crumbs too small to read are dust, not cloth.
    marks, count = nd.label(a > 60)
    sizes = nd.sum_labels(np.ones_like(a), marks, np.arange(count + 1))
    a = np.where(touched & (sizes[marks] < 40) & (marks > 0), 0, a)
    base = np.dstack([rgb, a])

    # The flakes: leaves of ash off every eaten place, small as they rise.
    s = 4
    behind, front = (Image.new("RGBA", (W * s, H * s)) for _ in range(2))
    ys, xs = np.nonzero(touched & (im[..., 3] > 40) & (edge < 0.02) & (edge > -0.12))
    glow = np.zeros((H, W))
    for _ in range(260):
        j = rnd.randrange(len(xs))
        x, y = float(xs[j]), float(ys[j])
        t = rnd.random() ** 1.35
        side = -1 if x < 350 else 1
        rise = t * (300 if y < 830 else 210)
        x += side * (rise * 0.1 + 20 * t * math.sin(y * 0.03 + t * 8)) + rnd.gauss(0, 9)
        y -= rise - rnd.gauss(0, 6)
        size = (1 - t) ** 1.2 * rnd.uniform(2.0, 8.0) + 1.1
        if not (8 < x < W - 8 and 8 < y < H - 8):
            continue
        d = ImageDraw.Draw(front if rnd.random() < 0.2 else behind)
        lit = rnd.random()
        rim = GOLD if lit < 0.6 else VIOLET
        if size < 2.5:
            c = HOT if lit < 0.25 else rim
            d.ellipse([(x - size * 0.6) * s, (y - size * 0.8) * s, (x + size * 0.6) * s, (y + size * 0.8) * s], fill=(*map(int, c), 255))
            glow[int(y), int(x)] += size * 1.5
            continue
        # A torn leaf: a long blob with a ragged outline, glowing where it's
        # still being eaten.
        turn, thin = rnd.uniform(0, math.tau), rnd.uniform(0.35, 0.7)
        n = rnd.randint(8, 11)
        rough = [rnd.uniform(0.62, 1.12) for _ in range(n)]

        def shape(k, ox=0.0, oy=0.0):
            pts = []
            for q in range(n):
                an = math.tau * q / n
                px, py = math.cos(an) * size * rough[q] * k + ox, math.sin(an) * size * rough[q] * thin * k + oy
                pts.append(((x + px * math.cos(turn) - py * math.sin(turn)) * s, (y + px * math.sin(turn) + py * math.cos(turn)) * s))
            return pts

        d.polygon(shape(1.25), fill=(*map(int, CHAR), 255))
        d.polygon(shape(1.0), fill=(*map(int, rim), 255))
        d.polygon(shape(0.96, -size * 0.2, -size * 0.12), fill=(*rnd.choice(ASH), 255))
        glow[int(y), int(x)] += size * 0.6

    halo = nd.gaussian_filter(glow, 8) * 2.4
    for cx, cy, r in PALMS:
        halo += np.exp(-((np.hypot(xx - cx, yy - cy + 14) / (r * 4)) ** 2)) * 0.36
    out = np.dstack([np.broadcast_to(VIOLET * 0.8, (H, W, 3)), np.clip(halo, 0, 0.3) * 255])
    leaves = [np.asarray(down(p, (W, H))).astype(float) for p in (behind, front)]
    out = over(over(out, leaves[0]), base)
    for i, (cx, cy, r) in enumerate(PALMS):
        out = over(out, eclipse(cx, cy, r, 10, 5 + i))
    out = over(out, eclipse(*CHEST, 6, 9))
    out = over(out, leaves[1]).clip(0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    Image.fromarray(out, "RGBA").save(dst, lossless=True, quality=100, method=6, exact=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
