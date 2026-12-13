#!/usr/bin/env python3
"""The Usurpadores' avatars: each face, cut square from its portrait.

    python3 tool/usurpador_avatars.py

Reads tool/usurpador_rostros/<id>_rostro.webp (510x637, transparent, from
`dart run tool/import_usurpador.dart <image> <id> rostro`) and writes
assets/usurpadores/<id>_avatar.webp: 320x320, the head in the middle, ready
for the round avatar (84 pt at most, on any screen). Needs Pillow.

Each head was measured by eye on a grid: HEADS holds its box (left, right,
top, bottom) as parts of the portrait's width and height, hood, helmet and
horns included. The square around it is 12 % wider; where it runs past the
portrait, the edge is transparent and the avatar's night shows through.
A new Usurpador needs its line here.
"""
from pathlib import Path

from PIL import Image

HEADS = {
'akane':(.24,.70,.05,.50),'amaya':(.38,.72,.07,.40),'anselmo':(.32,.74,.15,.58),'ares_x':(.40,.78,.02,.36),
'astraeus':(.33,.67,.28,.60),'aurelia':(.36,.64,.20,.55),'caelum':(.32,.63,.15,.52),'celes':(.24,.78,.15,.85),
'gorgoroth':(.24,.58,.03,.45),'ignis_umbra':(.30,.76,.12,.60),'ignis_vrak':(.25,.75,.18,.80),'ironclad':(.25,.80,.18,.78),
'jadkar':(.28,.75,.40,.88),'kael':(.42,.78,.12,.62),'kaelen':(.24,.70,.08,.70),'kaida':(.30,.70,.10,.65),
'kargoth':(.30,.70,.05,.45),'khora':(.32,.68,.07,.55),'kitsune':(.32,.78,.12,.58),'kurogane':(.27,.67,.17,.65),
'lilith':(.30,.66,.03,.40),'lyra':(.32,.70,.10,.57),'malakor':(.30,.72,.22,.72),'midas':(.38,.84,.22,.70),
'nekros':(.28,.62,.27,.66),'nerida':(.32,.70,.15,.62),'pyros':(.33,.67,.10,.52),'ragnar':(.05,.47,.30,.75),
'ren':(.25,.75,.20,.70),'sora':(.32,.68,.07,.55),'tatsu':(.40,.80,.12,.62),'thanatos':(.17,.57,.06,.44),
'vaelor':(.40,.78,.33,.72),'valkan':(.30,.70,.33,.78),'valthor':(.30,.70,.30,.70),'vanguard':(.27,.70,.07,.55),
'vectron':(.12,.52,.10,.52),'vespera':(.30,.70,.10,.58),'vulkan':(.35,.78,.12,.58),
}

SIZE = 320
ROOT = Path(__file__).resolve().parent.parent


def main():
    for uid, (x0, x1, y0, y1) in HEADS.items():
        im = Image.open(ROOT / f"tool/usurpador_rostros/{uid}_rostro.webp").convert("RGBA")
        w, h = im.size
        cx, cy = (x0 + x1) / 2 * w, (y0 + y1) / 2 * h
        s = max((x1 - x0) * w, (y1 - y0) * h) * 1.12
        box = tuple(round(v) for v in (cx - s / 2, cy - s / 2, cx + s / 2, cy + s / 2))
        out = im.crop(box).resize((SIZE, SIZE), Image.LANCZOS)
        out.save(ROOT / f"assets/usurpadores/{uid}_avatar.webp", quality=90, method=6)
        print(uid)


if __name__ == "__main__":
    main()
