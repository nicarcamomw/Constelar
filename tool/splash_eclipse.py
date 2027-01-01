"""The eclipse of Android's launch screen (12 and up), arriving.

Writes android/app/src/main/res/drawable-v31/splash_eclipse.xml, an animated
vector, with the numbers of lib/presentation/navigation/eclipse_mark.dart,
which carries it on once the app draws: change one, change the other
(test/presentation/launch_mark_test.dart compares the two). Once in its place
it goes on living, for longer than any phone takes to open the app: its lights
breathe, its stars twinkle and a light runs along the crescent.

    python3 tool/splash_eclipse.py
"""

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
DART = (ROOT / "lib/presentation/navigation/eclipse_mark.dart").read_text()
OUT = ROOT / "android/app/src/main/res/drawable-v31/splash_eclipse.xml"

BOX = 288
MOON, MOON_R, BITE_R = (-0.85, -0.12), 64.88, 58.99
SUN, SUN_R = (24.96, -18.54), 41.27
TOP, END = (-13.53, -63.75), (55.89, 31.35)
BEHIND, SMALL, TURNED = (-35.5, 25.9), 0.72, -50
LIT = 0.8

# How long it lives, and from when: the waves go to and fro until then. The
# same in LaunchTheme's windowSplashScreenAnimationDuration.
LASTS, SETTLED = 12000, 1000
SUN_HALF, MOON_HALF, SWAY_HALF, SWAY = 1500, 1960, 3500, 3

# The stars whirl out of its middle; a light opens out as the sun fits in.
WHIRL, NEAR, SKY_HALF, SKY_SWAY = -132, 0.25, 5500, 3
RING_FROM = 0.53


def star_half(i):
    return 700 + i * 271 % 900


RUNS, RUN_LASTS, AROUND, EDGE = (1150, 4550, 7950), 950, -229.7, (-13, -61.5)
LIES, LONG, THIN = -11.2, 1.7, 0.66
GLEAM_UP, GLEAM_LASTS = 200, 720
GLEAMS = {"top": (TOP, (760, 4350, 7750)), "end": (END, (1950, 5350, 8750))}

STARS = [
    (float(x), float(y), float(r), rays == "true")
    for x, y, r, rays in re.findall(
        r"\((-?[\d.]+), (-?[\d.]+), ([\d.]+), (true|false)\)", DART
    )
]
assert len(STARS) == 18


def stops(name):
    """The colors of one of the Dart gradients, [(where, #AARRGGBB)]."""
    body = re.search(name + r"\s*=\s*_lit\((.*?)\]\)", DART, re.S).group(1)
    return re.findall(r"\(([\d.]+), 0x([0-9A-F]{8})\)", body)


def disc(at, r):
    x, y = at
    return (
        f"M{x - r:.2f},{y}a{r},{r} 0 1,1 {2 * r:.2f},0"
        f"a{r},{r} 0 1,1 {-2 * r:.2f},0z"
    )


def rays(x, y, r):
    return cross(x, y, r * 3.6, r * 0.32)


def cross(x, y, long, w):
    points = [
        (x, y - long), (x + w, y - w), (x + long, y), (x + w, y + w),
        (x, y + long), (x - w, y + w), (x - long, y), (x - w, y - w),
    ]
    return "M" + "L".join(f"{a:.3f},{b:.3f}" for a, b in points) + "z"


def light(name, at, r, colors, alpha=0):
    items = "\n".join(
        f'                            <item android:offset="{o}" android:color="#{c}" />'
        for o, c in colors
    )
    return f"""                <path
                    android:name="{name}"
                    android:fillAlpha="{alpha}"
                    android:pathData="{disc(at, r)}">
                    <aapt:attr name="android:fillColor">
                        <gradient
                            android:type="radial"
                            android:centerX="{at[0]}"
                            android:centerY="{at[1]}"
                            android:gradientRadius="{r}">
{items}
                        </gradient>
                    </aapt:attr>
                </path>"""


def body(data, start, end, colors):
    items = "\n".join(
        f'                            <item android:offset="{o}" android:color="#{c}" />'
        for o, c in colors
    )
    return f"""                <path android:pathData="{data}">
                    <aapt:attr name="android:fillColor">
                        <gradient
                            android:type="linear"
                            android:startX="{start[0]}"
                            android:startY="{start[1]}"
                            android:endX="{end[0]}"
                            android:endY="{end[1]}">
{items}
                        </gradient>
                    </aapt:attr>
                </path>"""


CURVES = {
    "line": "@android:interpolator/linear",
    **{c: f"@interpolator/splash_{c}" for c in ("glide", "kindle", "run", "open")},
}


def move(prop, a, b, start, end, curve):
    return f"""                <objectAnimator
                    android:propertyName="{prop}"
                    android:valueFrom="{a}"
                    android:valueTo="{b}"
                    android:valueType="floatType"
                    android:startOffset="{start}"
                    android:duration="{end - start}"
                    android:interpolator="{CURVES[curve]}" />"""


def wave(prop, a, b, half):
    """To and fro from SETTLED on: the curve of Android's own default,
    (1 - cos(pi t)) / 2."""
    times = (LASTS - SETTLED) // half
    return f"""                <objectAnimator
                    android:propertyName="{prop}"
                    android:valueFrom="{a}"
                    android:valueTo="{b}"
                    android:valueType="floatType"
                    android:startOffset="{SETTLED}"
                    android:duration="{half}"
                    android:repeatCount="{times - 1}"
                    android:repeatMode="reverse"
                    android:interpolator="@android:interpolator/accelerate_decelerate" />"""


def gleam(name, at):
    return f"""                    <group
                        android:name="{name}"
                        android:scaleX="0"
                        android:scaleY="0"
                        android:translateX="{at[0]}"
                        android:translateY="{at[1]}">
{light(name + "glow", (0, 0), 13, stops("_gleamGlow"), 1)}
                        <path
                            android:fillColor="#FFFFFF"
                            android:pathData="{cross(0, 0, 17, 1.05)}" />
                    </group>"""


def run(name, r, colors):
    return f"""                    <group
                        android:name="{name}run"
                        android:pivotX="{MOON[0]}"
                        android:pivotY="{MOON[1]}">
                        <group
                            android:pivotX="{EDGE[0]}"
                            android:pivotY="{EDGE[1]}"
                            android:rotation="{LIES}"
                            android:scaleX="{LONG}"
                            android:scaleY="{THIN}">
{light(name, EDGE, r, colors)}
                        </group>
                    </group>"""


def target(name, *moves):
    return f"""    <target android:name="{name}">
        <aapt:attr name="android:animation">
            <set>
{chr(10).join(moves)}
            </set>
        </aapt:attr>
    </target>"""


crescent = (
    f"M{TOP[0]},{TOP[1]}A{MOON_R},{MOON_R} 0 1,0 {END[0]},{END[1]}"
    f"A{BITE_R},{BITE_R} 0 0,1 {TOP[0]},{TOP[1]}z"
)
stars = "\n".join(
    f"""                    <group
                        android:name="twinkle{i}"
                        android:translateX="{x}"
                        android:translateY="{y}">
                        <path
                            android:name="star{i}"
                            android:fillAlpha="0"
                            android:fillColor="#E2EAFF"
                            android:pathData="{disc((0, 0), r)}{rays(0, 0, r) if ray else ''}" />
                    </group>"""
    for i, (x, y, r, ray) in enumerate(STARS)
)


def both(make):
    return [make("scaleX"), make("scaleY")]


targets = "\n".join(
    [
        target(
            "moon",
            move("rotation", TURNED, 0, 0, 900, "glide"),
            wave("rotation", 0, SWAY, SWAY_HALF),
        ),
        target(
            "sun",
            move("translateX", BEHIND[0], 0, 60, 950, "glide"),
            move("translateY", BEHIND[1], 0, 60, 950, "glide"),
            *both(lambda p: move(p, SMALL, 1, 60, 950, "glide")),
        ),
        target(
            "moonlight",
            move("fillAlpha", 0, LIT, 250, 950, "kindle"),
            wave("fillAlpha", LIT, 1, MOON_HALF),
        ),
        target(
            "sunlight",
            move("fillAlpha", 0, LIT, 250, 950, "kindle"),
            wave("fillAlpha", LIT, 1, SUN_HALF),
        ),
        target("sunbreath", *both(lambda p: wave(p, 1, 1.05, SUN_HALF))),
        target("skysway", wave("rotation", 0, SKY_SWAY, SKY_HALF)),
        target(
            "sky",
            move("rotation", WHIRL, 0, 100, 1500, "open"),
            *both(lambda p: move(p, NEAR, 1, 100, 1250, "open")),
        ),
        target("ring", *both(lambda p: move(p, RING_FROM, 1, 430, 1130, "glide"))),
        target(
            "ringgold",
            move("fillAlpha", 0, 1, 400, 460, "kindle"),
            move("fillAlpha", 1, 0, 460, 700, "kindle"),
        ),
        target(
            "ringblue",
            move("fillAlpha", 0, 0.5, 430, 560, "kindle"),
            move("fillAlpha", 0.5, 0, 560, 1130, "kindle"),
        ),
        *(
            target(
                name,
                move("fillAlpha", 0, most, 300, 520, "kindle"),
                move("fillAlpha", most, 0, 520, 1150, "kindle"),
            )
            for name, most in (("sunhot", 1), ("sunwhite", 0.62))
        ),
    ]
    + [
        target(
            f"star{i}",
            move("fillAlpha", 0, 0.95, 120 + i * 18, 360 + i * 18, "kindle"),
            wave("fillAlpha", 0.95, 0.2375, star_half(i)),
        )
        for i in range(len(STARS))
    ]
    + [
        target(f"twinkle{i}", *both(lambda p, i=i: wave(p, 1, 0.7, star_half(i))))
        for i in range(len(STARS))
    ]
    + [
        target(
            f"{name}run",
            *(move("rotation", 0, AROUND, at, at + RUN_LASTS, "run") for at in RUNS),
        )
        for name in ("edge", "white")
    ]
    + [
        target(
            name,
            *(
                m
                for at in RUNS
                for m in (
                    move("fillAlpha", 0, 1, at, at + 190, "line"),
                    move("fillAlpha", 1, 0, at + RUN_LASTS - 190, at + RUN_LASTS, "line"),
                )
            ),
        )
        for name in ("edge", "white")
    ]
    + [
        target(
            name,
            *(
                m
                for at in when
                for a, b, start, end in (
                    (0, 1, at, at + GLEAM_UP),
                    (1, 0, at + GLEAM_UP, at + GLEAM_LASTS),
                )
                for m in both(lambda p: move(p, a, b, start, end, "kindle"))
            ),
        )
        for name, (_, when) in GLEAMS.items()
    ]
)

OUT.write_text(
    f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Made by tool/splash_eclipse.py. The eclipse as the app opens: the sun comes out
     from behind the crescent and lights up as it fits in, a light opening out from it;
     the crescent turns into place and the stars whirl out to theirs; then they twinkle and breathe until the app carries it on from
     that very moment (EclipseMark). -->
<animated-vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt">
    <aapt:attr name="android:drawable">
        <vector
            android:width="{BOX}dp"
            android:height="{BOX}dp"
            android:viewportWidth="{BOX}"
            android:viewportHeight="{BOX}">
            <group android:translateX="{BOX // 2}" android:translateY="{BOX // 2}">
{light("moonlight", MOON, 94, stops("_moonLight"))}
                <group android:name="skysway">
                    <group
                        android:name="sky"
                        android:rotation="{WHIRL}"
                        android:scaleX="{NEAR}"
                        android:scaleY="{NEAR}">
{stars}
                    </group>
                </group>
                <group
                    android:name="ring"
                    android:pivotX="{MOON[0]}"
                    android:pivotY="{MOON[1]}"
                    android:scaleX="{RING_FROM}"
                    android:scaleY="{RING_FROM}">
{light("ringgold", MOON, 94, stops("_ringGold"))}
{light("ringblue", MOON, 94, stops("_ringBlue"))}
                </group>
                <group
                    android:name="sun"
                    android:pivotX="{SUN[0]}"
                    android:pivotY="{SUN[1]}"
                    android:scaleX="{SMALL}"
                    android:scaleY="{SMALL}"
                    android:translateX="{BEHIND[0]}"
                    android:translateY="{BEHIND[1]}">
                    <group
                        android:name="sunbreath"
                        android:pivotX="{SUN[0]}"
                        android:pivotY="{SUN[1]}">
{light("sunlight", SUN, 64, stops("_sunLight"))}
                    </group>
{body(disc(SUN, SUN_R), (52, -46), (-2, 9), [(0, "FFFFCD5E"), (0.45, "FFFABC54"), (1, "FFE78F2C")])}
{light("sunhot", SUN, 66, stops("_sunHot"))}
                    <path
                        android:name="sunwhite"
                        android:fillAlpha="0"
                        android:fillColor="#FFF8E4"
                        android:pathData="{disc(SUN, SUN_R)}" />
                </group>
                <group
                    android:name="moon"
                    android:pivotX="{MOON[0]}"
                    android:pivotY="{MOON[1]}"
                    android:rotation="{TURNED}">
{run("edge", 30, stops("_edgeGlow"))}
{body(crescent, (-10, -60), (-26, 62), [(0, "FFFDFDFC"), (0.55, "FFDCDAE2"), (1, "FFC0C8D2")])}
                    <group>
                        <clip-path android:pathData="{crescent}" />
{run("white", 26, stops("_edgeWhite"))}
                    </group>
{gleam("top", TOP)}
{gleam("end", END)}
                </group>
            </group>
        </vector>
    </aapt:attr>
{targets}
</animated-vector>
"""
)
