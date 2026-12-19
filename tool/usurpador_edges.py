#!/usr/bin/env python3
"""Takes the pale rim off the Usurpadores' full-body art.

    python3 -m venv .venv && .venv/bin/pip install pillow numpy scipy
    .venv/bin/python tool/usurpador_edges.py [id,id...]

tool/import_usurpador.dart cuts the white away by colour, from the edge of
the picture in. It stops at the greys the JPEG leaves beside every black
outline, and those stayed, a dotted pale line around the figure on the dark
sky. Here, only right outside a black outline, the pale and grey pixels
between it and the clear are taken away, and the outline's own soft edge
gets the outline's colour: smoke, fire, clouds and sparks, which have no
outline, stay as they were.
Run after the importer, on assets/usurpadores/<id>.webp, in place.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "assets/usurpadores"

REACH = 3  # px from an outline a rim can be
DISK = nd.generate_binary_structure(2, 1)


def clean(im):
    px = np.asarray(im.convert("RGBA")).astype(np.float32)
    rgb, a = px[..., :3], px[..., 3]
    lum = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    chroma = rgb.max(axis=2) - rgb.min(axis=2)

    clear = a < 12
    outline = (lum < 72) & (a > 200)
    near = nd.binary_dilation(outline, DISK, iterations=REACH)
    # Pale or grey, not a colour: what's left of the white and its JPEG.
    rim = near & ~outline & (chroma < 70) & ((lum > 78) | (a < 200))
    # Peeled from the clear in, so nothing inside the figure is touched.
    for _ in range(REACH + 1):
        edge = rim & nd.binary_dilation(clear, DISK) & ~clear
        if not edge.any():
            break
        clear |= edge
    a = np.where(clear, 0, a)

    # The outline's soft edge, against the clear: its colour is the
    # outline's, a little transparent, so the line ends smooth.
    border = ~clear & nd.binary_dilation(clear, DISK) & near
    dark = nd.grey_erosion(np.where(outline[..., None], rgb, 255), size=(5, 5, 1))
    rgb = np.where(border[..., None] & (lum[..., None] > 72), dark, rgb)
    a = np.where(border, np.minimum(a, 190), a)

    out = np.dstack([rgb, a]).clip(0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return Image.fromarray(out, "RGBA")


def main():
    ids = sys.argv[1].split(",") if len(sys.argv) > 1 else sorted(
        p.stem for p in DIR.glob("*.webp") if not p.stem.endswith("_avatar"))
    for uid in ids:
        path = DIR / f"{uid}.webp"
        clean(Image.open(path)).save(path, lossless=True, quality=100, method=6, exact=True)
        print(uid)


if __name__ == "__main__":
    main()
