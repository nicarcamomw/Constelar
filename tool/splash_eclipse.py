"""The eclipse of Android's launch screen (12 and up), arriving.

Writes android/app/src/main/res/drawable-v31/splash_eclipse.xml, an animated
vector, with the numbers of lib/presentation/navigation/eclipse_mark.dart,
which carries it on once the app draws: change one, change the other.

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
    long, w = r * 3.6, r * 0.32
    points = [
        (x, y - long), (x + w, y - w), (x + long, y), (x + w, y + w),
        (x, y + long), (x - w, y + w), (x - long, y), (x - w, y - w),
    ]
    return "M" + "L".join(f"{a:.2f},{b:.2f}" for a, b in points) + "z"


def light(name, at, r, colors):
    items = "\n".join(
        f'                            <item android:offset="{o}" android:color="#{c}" />'
        for o, c in colors
    )
    return f"""                <path
                    android:name="{name}"
                    android:fillAlpha="0"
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


def move(prop, a, b, start, end, curve):
    return f"""                <objectAnimator
                    android:propertyName="{prop}"
                    android:valueFrom="{a}"
                    android:valueTo="{b}"
                    android:valueType="floatType"
                    android:startOffset="{start}"
                    android:duration="{end - start}"
                    android:interpolator="@interpolator/splash_{curve}" />"""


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
    f"""                <path
                    android:name="star{i}"
                    android:fillAlpha="0"
                    android:fillColor="#E2EAFF"
                    android:pathData="{disc((x, y), r)}{rays(x, y, r) if ray else ''}" />"""
    for i, (x, y, r, ray) in enumerate(STARS)
)
targets = "\n".join(
    [
        target("moon", move("rotation", TURNED, 0, 0, 900, "glide")),
        target(
            "sun",
            move("translateX", BEHIND[0], 0, 60, 950, "glide"),
            move("translateY", BEHIND[1], 0, 60, 950, "glide"),
            move("scaleX", SMALL, 1, 60, 950, "glide"),
            move("scaleY", SMALL, 1, 60, 950, "glide"),
        ),
        target("moonlight", move("fillAlpha", 0, LIT, 250, 950, "kindle")),
        target("sunlight", move("fillAlpha", 0, LIT, 250, 950, "kindle")),
    ]
    + [
        target(f"star{i}", move("fillAlpha", 0, 0.85, 330 + i * 20, 610 + i * 20, "kindle"))
        for i in range(len(STARS))
    ]
)

OUT.write_text(
    f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Made by tool/splash_eclipse.py. The eclipse as the app opens: the sun comes out
     from behind the crescent, the crescent turns into place, and their light and the
     stars come on. The app carries it on from there (EclipseMark). -->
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
{stars}
                <group
                    android:name="sun"
                    android:pivotX="{SUN[0]}"
                    android:pivotY="{SUN[1]}"
                    android:scaleX="{SMALL}"
                    android:scaleY="{SMALL}"
                    android:translateX="{BEHIND[0]}"
                    android:translateY="{BEHIND[1]}">
{light("sunlight", SUN, 64, stops("_sunLight"))}
{body(disc(SUN, SUN_R), (52, -46), (-2, 9), [(0, "FFFFCD5E"), (0.45, "FFFABC54"), (1, "FFE78F2C")])}
                </group>
                <group
                    android:name="moon"
                    android:pivotX="{MOON[0]}"
                    android:pivotY="{MOON[1]}"
                    android:rotation="{TURNED}">
{body(crescent, (-10, -60), (-26, 62), [(0, "FFFDFDFC"), (0.55, "FFDCDAE2"), (1, "FFC0C8D2")])}
                </group>
            </group>
        </vector>
    </aapt:attr>
{targets}
</animated-vector>
"""
)
