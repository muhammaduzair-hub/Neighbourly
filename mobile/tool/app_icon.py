"""Draws the app icon and the start screen pictures for iOS and Android.

Change the drawing or the colours here, then run from mobile/ (needs Pillow):
    python3 tool/app_icon.py

The icon is an N: two neighbouring houses and the path between them, with the sun in the gap.
The drawing is 1024x1024, like the iOS icon. Android cuts its icon into different shapes, so
everything stays within 469 of the middle.
"""

import json
from pathlib import Path

from PIL import Image, ImageCms, ImageDraw

SRGB = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()  # without it iOS shows other colours
SS = 3  # drawn this much larger, then scaled down for smooth edges
IOS = Path("ios/Runner/Assets.xcassets")
RES = Path("android/app/src/main/res")

SUN = (512, 322, 84)
ROUND = 40  # stroke with round joins around the shapes, softens the corners
SHAPES = [  # the path first, the houses stand in front of it
    ("path", [(370, 356), (654, 716), (654, 810), (562, 810), (370, 566)]),
    ("house", [(200, 810), (200, 326), (290, 236), (380, 326), (380, 810)]),
    ("house", [(644, 810), (644, 326), (734, 236), (824, 326), (824, 810)]),
]

APP_SKY = [(0, "#A9D0EA"), (.46, "#D6E7F0"), (1, "#F7E2C9")]  # AppColors.light.sky
LIGHT = dict(sky=["#0B3F6E", "#1B6FAA", "#5FA8D6"], sun=["#FFF3C9", "#FFC44D"], house="#FFFFFF", path="#C5DEF0")
DARK = dict(sky=["#081227", "#152B54", "#2E4C80"], sun=["#FFF3D6", "#FFCB66"], house="#DCE9F8", path="#8FAFD6")
TINTED = dict(sky=["#101010", "#1C1C1C", "#2A2A2A"], sun=["#FFFFFF", "#FFFFFF"], house="#D0D0D0", path="#8C8C8C")
START = dict(sun=["#FFD98A", "#FFB938"], house="#0D4F86", path="#6FA5CC")  # on the light APP_SKY


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(rgb(a), rgb(b)))


def gradient(size, colors):
    """Top to bottom. Colours without a place are spread evenly."""
    if isinstance(colors[0], str):
        colors = [(i / (len(colors) - 1), c) for i, c in enumerate(colors)]
    line = Image.new("RGB", (1, size[1]))
    for y in range(size[1]):
        t = y / (size[1] - 1)
        (t0, a), (t1, b) = next(p for p in zip(colors, colors[1:]) if t <= p[1][0])
        line.putpixel((0, y), mix(a, b, (t - t0) / (t1 - t0)))
    return line.resize(size)


def draw(c):
    """The drawing as 1024x1024, clear behind the shapes if [c] has no sky."""
    n = 1024 * SS
    img = Image.new("RGBA", (n, n))
    if "sky" in c:
        img.paste(gradient((n, n), c["sky"]))
    x, y, r = (v * SS for v in SUN)
    disc = Image.new("L", (n, n))
    ImageDraw.Draw(disc).ellipse((x - r, y - r, x + r - 1, y + r - 1), fill=255)
    fill = Image.new("RGB", (n, n))
    fill.paste(gradient((2 * r, 2 * r), c["sun"]), (x - r, y - r))
    img.paste(fill, (0, 0), disc)

    d = ImageDraw.Draw(img)
    k = ROUND * SS // 2
    for name, points in SHAPES:
        p = [(a * SS, b * SS) for a, b in points]
        d.polygon(p, fill=c[name])
        d.line(p + p[:1], fill=c[name], width=2 * k)
        for a, b in p:
            d.ellipse((a - k, b - k, a + k, b + k), fill=c[name])
    return img.resize((1024, 1024), Image.LANCZOS)


def save(img, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, optimize=True, icc_profile=SRGB)


def rounded(img):
    mask = Image.new("L", (1024 * SS, 1024 * SS))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 1024 * SS - 1, 1024 * SS - 1), 230 * SS, fill=255)
    img.putalpha(mask.resize((1024, 1024), Image.LANCZOS))
    return img


def vector(c, dp, scale):
    """An Android vector: dp x dp with the drawing in its middle, 1024 becoming [scale] dp.

    [c] None gives the one-colour icon.
    """
    span = 1024 * dp / scale
    x, y, r = SUN
    circle = f"M{x - r},{y}a{r},{r} 0 1,1 {2 * r},0a{r},{r} 0 1,1 {-2 * r},0z"
    out = [
        '<?xml version="1.0" encoding="utf-8"?>',
        "<!-- Written by tool/app_icon.py -->",
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
        '    xmlns:aapt="http://schemas.android.com/aapt"',
        f'    android:width="{dp}dp" android:height="{dp}dp"',
        f'    android:viewportWidth="{span:g}" android:viewportHeight="{span:g}">',
        f'  <group android:translateX="{(span - 1024) / 2:g}" android:translateY="{(span - 1024) / 2:g}">',
    ]

    def shape(points, color):
        path = "M" + "L".join(f"{a},{b}" for a, b in points) + "z"
        return (f'    <path android:fillColor="{color}" android:strokeColor="{color}" android:strokeWidth="{ROUND}"'
                f' android:strokeLineJoin="round" android:pathData="{path}"/>')

    if c is None:
        out.append(f'    <path android:fillColor="#FFF" android:pathData="{circle}"/>')
        out += [shape(points, "#FFF") for _, points in SHAPES]
        return "\n".join(out + ["  </group>", "</vector>", ""])

    out += [
        f'    <path android:pathData="{circle}">',
        '      <aapt:attr name="android:fillColor">',
        f'        <gradient android:type="linear" android:startX="{x}" android:startY="{y - r}"',
        f'            android:endX="{x}" android:endY="{y + r}"',
        f'            android:startColor="{c["sun"][0]}" android:endColor="{c["sun"][1]}"/>',
        "      </aapt:attr>",
        "    </path>",
    ]
    out += [shape(points, c[name]) for name, points in SHAPES]
    return "\n".join(out + ["  </group>", "</vector>", ""])


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def main():
    # iOS: one large picture per look, Xcode makes the sizes.
    images = []
    for name, c in (("", LIGHT), ("dark", DARK), ("tinted", TINTED)):
        file = f"AppIcon{'-' + name if name else ''}.png"
        save(draw(c).convert("RGB"), IOS / "AppIcon.appiconset" / file, 1024)
        look = {"appearances": [{"appearance": "luminosity", "value": name}]} if name else {}
        images.append({**look, "filename": file, "idiom": "universal", "platform": "ios", "size": "1024x1024"})
    info = {"author": "xcode", "version": 1}
    write(IOS / "AppIcon.appiconset/Contents.json", json.dumps({"images": images, "info": info}, indent=2) + "\n")

    # iOS start screen: the mark in front of the app's own sky.
    mark = draw(START)
    for scale in (1, 2, 3):
        save(mark, IOS / "LaunchImage.imageset" / f"LaunchImage{f'@{scale}x' if scale > 1 else ''}.png", 200 * scale)
    sky = IOS / "LaunchSky.imageset"
    sky.mkdir(exist_ok=True)
    gradient((8, 1200), APP_SKY).save(sky / "LaunchSky.png", optimize=True, icc_profile=SRGB)
    write(sky / "Contents.json", json.dumps(
        {"images": [{"filename": "LaunchSky.png", "idiom": "universal"}], "info": info}, indent=2) + "\n")

    # Android: layers from version 8 on, pictures before.
    write(RES / "drawable/ic_launcher_foreground.xml", vector(LIGHT, 108, 72))
    write(RES / "drawable/ic_launcher_monochrome.xml", vector(None, 108, 72))
    write(RES / "drawable/launch_mark.xml", vector(START, 288, 168))
    old = rounded(draw(LIGHT))
    for name, size in dict(mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
        save(old, RES / f"mipmap-{name}" / "ic_launcher.png", size)


if __name__ == "__main__":
    main()
