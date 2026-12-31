#!/usr/bin/env python3
"""The Usurpadores' avatars: each face, cut square from its original art.

    python3 -m venv .venv && .venv/bin/pip install "rembg[cpu]" pillow numpy
    .venv/bin/python tool/usurpador_avatars.py [id,id...]

Reads the original illustration (Usurpadores/<rareza>/<Name>, ....jpg, on
white; Celes' face from tool/usurpador_sources/celes_rostro.jpg) and writes
assets/usurpadores/<id>_avatar.webp: 320x320, transparent around the figure,
ready for the round avatar (84 pt at most, on any screen).

Framed by the face: FACES holds, in the original's pixels, the middle of the
face across, the line of the eyes and the chin (or the bottom of the mask or
helmet), and a zoom (above 1 shows more around it). The eyes land at 40 % of
the avatar and the chin at 72 %, so every face sits the same way in its
circle. The white around the figure is taken out by a matting model
(rembg, isnet-anime; see MODELS), not by colour, so the white caught between hair,
hoops and horns goes too; then the white left in the soft edge is taken
out of its colour, so no pale rim shows on the dark circle.
A new Usurpador needs its line here.
"""
import glob
import re
import sys
import unicodedata
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from rembg import new_session, remove

FACES = {
    'afelio': (869, 378, 519, 1.0),
    'akane': (911, 425, 592, 1.0),
    'amaya': (937, 392, 559, 1.0),
    'anselmo': (979, 465, 644, 1.0),
    'ares_x': (905, 308, 424, 1.08),
    'astraeus': (896, 402, 501, 1.0),
    'aurelia': (894, 419, 523, 1.0),
    'caelum': (922, 314, 439, 1.0),
    'celes': (891, 1049, 1743, 1.1),
    'gorgoroth': (914, 318, 520, 0.88),
    'ignis_umbra': (904, 538, 647, 1.3),
    'ignis_vrak': (586, 863, 1044, 1.0),
    'ironclad': (902, 454, 600, 1.0),
    'jadkar': (953, 489, 601, 1.0),
    'kael': (881, 388, 530, 1.0),
    'kaelen': (576, 460, 571, 1.25),
    'kaida': (910, 421, 543, 1.0),
    'kargoth': (928, 404, 512, 1.0),
    'khora': (930, 556, 708, 1.0),
    'kitsune': (1001, 501, 613, 1.0),
    'kurogane': (984, 517, 671, 1.0),
    'lilith': (911, 451, 558, 1.0),
    'lyra': (879, 386, 491, 1.0),
    'malakor': (901, 398, 508, 1.0),
    'midas': (1020, 342, 503, 1.0),
    'nekros': (901, 415, 505, 1.0),
    'nerida': (904, 494, 645, 1.0),
    'pyros': (942, 308, 468, 1.0),
    'ragnar': (810, 576, 705, 1.0),
    'ren': (936, 466, 597, 1.0),
    'sora': (944, 318, 460, 1.0),
    'tatsu': (979, 587, 711, 1.0),
    'thanatos': (862, 485, 620, 1.0),
    'vaelor': (839, 446, 536, 1.0),
    'valkan': (898, 480, 610, 1.0),
    'valthor': (918, 488, 614, 1.0),
    'vanguard': (917, 335, 451, 1.0),
    'vectron': (903, 342, 452, 1.0),
    'vespera': (909, 374, 521, 1.0),
    'vulkan': (964, 407, 559, 1.0),
}

# Celes is a face alone, which the anime model doesn't take for a figure;
# the general one sees it, but faintly: its mask is firmed up.
MODELS = {"celes": "isnet-general-use"}
FIRM = {"celes": 4.0}

SIZE = 320
EYES, CHIN = 0.40, 0.72
SMALLEST = 340  # px of the original: a small face isn't blown up past this
ROOT = Path(__file__).resolve().parent.parent


def _key(name):
    s = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


def originals():
    found = {_key(Path(f).name.split(",")[0].rsplit(".", 1)[0]): f
             for f in glob.glob(str(ROOT / "Usurpadores/*/*.jpg"))}
    found["celes"] = str(ROOT / "tool/usurpador_sources/celes_rostro.jpg")
    return found


def white_padded(im, box):
    """[box] of [im], white where it runs past the picture."""
    out = Image.new("RGB", (box[2] - box[0], box[3] - box[1]), (255, 255, 255))
    out.paste(im, (-box[0], -box[1]))
    return out


def cut(uid, path, session):
    session = MODELS.get(uid) and new_session(MODELS[uid]) or session
    x, eyes, chin, zoom = FACES[uid]
    side = max((chin - eyes) / (CHIN - EYES), SMALLEST) * zoom
    cy = eyes + (0.5 - EYES) * side
    im = Image.open(path).convert("RGB")
    # The model sees some room around the square, for the silhouette's sake.
    m = side * 0.2
    box = tuple(round(v) for v in (x - side / 2 - m, cy - side / 2 - m, x + side / 2 + m, cy + side / 2 + m))
    src = white_padded(im, box)
    alpha = np.asarray(remove(src, session=session, only_mask=True), dtype=np.float32) / 255
    if uid in FIRM:
        alpha = np.clip(alpha * FIRM[uid], 0, 1)
    rgb = np.asarray(src, dtype=np.float32)
    # Near the edge, pure white is background whatever the model said.
    inside = Image.fromarray((alpha > 0.5).astype(np.uint8) * 255)
    deep = np.asarray(inside.filter(ImageFilter.MinFilter(9)), dtype=np.float32) / 255
    whiteness = np.clip((rgb.min(axis=2) - 232) / 20, 0, 1)
    alpha = np.where(deep > 0, alpha, alpha * (1 - whiteness))
    # The soft edge was mixed with white: take the white back out.
    a = alpha[..., None]
    rgb = np.where(a > 0.02, (rgb - (1 - a) * 255) / np.maximum(a, 0.02), 0)
    rgba = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    k = round(m)
    out = out.crop((k, k, out.width - k, out.height - k))
    # Scaled with the colour weighted by its alpha, so no dark rim either.
    out = out.convert("RGBa").resize((SIZE, SIZE), Image.LANCZOS).convert("RGBA")
    out.save(ROOT / f"assets/usurpadores/{uid}_avatar.webp", quality=90, method=6)


def main():
    only = sys.argv[1].split(",") if len(sys.argv) > 1 else list(FACES)
    session = new_session("isnet-anime")
    files = originals()
    for uid in only:
        cut(uid, files[uid], session)
        print(uid)


if __name__ == "__main__":
    main()
