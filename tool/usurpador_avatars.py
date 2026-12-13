#!/usr/bin/env python3
"""The Usurpadores' avatars: each face, cut square from its portrait.

    python3 tool/usurpador_avatars.py

Reads tool/usurpador_rostros/<id>_rostro.webp (510x637, transparent, from
`dart run tool/import_usurpador.dart <image> <id> rostro`) and writes
assets/usurpadores/<id>_avatar.webp: 320x320, ready for the round avatar
(84 pt at most, on any screen). Needs Pillow.

Framed by the face, not the head: FACES holds, for each one, the middle of
the face across, the line of the eyes and the chin (or the bottom of the
mask or helmet), as % of the portrait's width and height, measured by eye
on a grid and checked on the result. The eyes land at 40 % of the avatar
and the chin at 72 %, so every face sits the same way in its circle; horns,
hoods and crests may leave it. Where the square runs past the portrait, the
edge is transparent and the avatar's night shows through. A new Usurpador
needs its line here.
"""
from pathlib import Path

from PIL import Image

FACES = {
'akane':(47,37,58),'amaya':(50,33,54),'anselmo':(54,48,70),'ares_x':(61,25,39),'astraeus':(52,45,57),'aurelia':(49,42,56),
'caelum':(45,34,49),'celes':(50,45,73),'gorgoroth':(38,28,53),'ignis_umbra':(40,49,63),'ignis_vrak':(51,53,79),'ironclad':(58,56,76),
'jadkar':(48,65,82),'kael':(61,37,54),'kaelen':(41,43,60),'kaida':(56,41,56),'kargoth':(51,25,37),'khora':(56,44,64),
'kitsune':(55,46,60),'kurogane':(32,54,73),'lilith':(47,27,39),'lyra':(49,38,51),'malakor':(67,59,75),'midas':(59,38,57),
'nekros':(39,49,60),'nerida':(56,46,65),'pyros':(51,28,48),'ragnar':(19,58,74),'ren':(46,47,63),'sora':(52,30,47),
'tatsu':(58,45,62),'thanatos':(35,23,38),'vaelor':(58,60,72),'valkan':(50,52,71),'valthor':(51,53,68),'vanguard':(40,33,47),
'vectron':(30,37,50),'vespera':(49,34,52),'vulkan':(55,35,54),
}

SIZE = 320
EYES, CHIN = 0.40, 0.72
SMALLEST = 270  # px of the portrait: a small face isn't blown up past this
ROOT = Path(__file__).resolve().parent.parent


def main():
    for uid, (x, eyes, chin) in FACES.items():
        im = Image.open(ROOT / f"tool/usurpador_rostros/{uid}_rostro.webp").convert("RGBA")
        w, h = im.size
        side = max((chin - eyes) / 100 * h / (CHIN - EYES), SMALLEST)
        cx = x / 100 * w
        cy = eyes / 100 * h + (0.5 - EYES) * side
        box = tuple(round(v) for v in (cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2))
        out = im.crop(box).resize((SIZE, SIZE), Image.LANCZOS)
        out.save(ROOT / f"assets/usurpadores/{uid}_avatar.webp", quality=90, method=6)
        print(uid)


if __name__ == "__main__":
    main()
