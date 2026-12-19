#!/usr/bin/env python3
"""Draws the Mac .dmg window's background (macos/packaging/dmg-background.png
and @2x). Run from the repo root: python3 app/tool/make_dmg_background.py

The window is 640 × 453 (build.yml's create-dmg): Applications sits at
(233, 293), Sidekick.app at (417, 293), icons 112. Finder writes their names
under them in black (light mode) or white (dark mode) and the background
can't change that, so the two panels behind the icons are one flat colour
both are readable on (~4.6:1 each way); the rest is the Dusk gradient with
white text.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "app/macos/packaging"
FONTS = ROOT / "app/assets/fonts"
ICON = ROOT / "design/logo-sk/1-ink.png"

W, H = 640, 453
APPS, APP, ICON_Y = (233, 293), (417, 293), 293
PANEL = (118, 102, 206)  # luminance ≈ 0.18: black and white text both ≈ 4.6:1
STOPS = [(0.0, (34, 26, 78)), (0.55, (74, 52, 150)), (1.0, (196, 112, 120))]


def lum(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (ch(v) for v in c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def gradient(w, h):
    """35° linear gradient through STOPS."""
    img = Image.new("RGB", (w, h))
    px = img.load()
    import math

    ax, ay = math.cos(math.radians(35)), math.sin(math.radians(35))
    span = w * ax + h * ay
    for y in range(h):
        for x in range(w):
            t = (x * ax + (h - y) * ay) / span
            for (t0, c0), (t1, c1) in zip(STOPS, STOPS[1:]):
                if t <= t1:
                    px[x, y] = mix(c0, c1, (t - t0) / (t1 - t0))
                    break
    return img


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"Inter-{weight}.otf"), size)


def draw(s):
    """The background at scale s (1 or 2), drawn 2× larger and shrunk."""
    k = s * 2
    img = gradient(W * k, H * k).convert("RGBA")

    # A soft dot grid, fading out towards the bottom.
    dots = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(dots)
    step = 20 * k
    for y in range(step // 2, H * k, step):
        a = max(0, int(34 * (1 - y / (H * k * 0.8))))
        for x in range(step // 2, W * k, step):
            r = 1.1 * k
            d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, a))
    img.alpha_composite(dots)

    d = ImageDraw.Draw(img)
    white = (255, 255, 255, 255)

    # Header: the Ink icon, the title and what to do.
    icon = Image.open(ICON).convert("RGBA").resize((44 * k, 44 * k), Image.LANCZOS)
    title_f, sub_f = font("SemiBold", 24 * k), font("Regular", 13 * k)
    title, sub = "Install Sidekick", "Drag Sidekick onto Applications"
    tw = d.textlength(title, font=title_f)
    gap = 14 * k
    x0 = (W * k - (icon.width + gap + tw)) / 2
    img.alpha_composite(icon, (int(x0), 74 * k))
    d.text((x0 + icon.width + gap, 78 * k), title, font=title_f, fill=white)
    d.text((x0 + icon.width + gap, 108 * k), sub, font=sub_f, fill=(255, 255, 255, 200))

    # The two panels: Sidekick's solid, Applications' with a dashed
    # outline (where it goes).
    pw, top, bottom = 132, 206, 388
    for (cx, _), dashed in ((APP, False), (APPS, True)):
        box = [(cx - pw / 2) * k, top * k, (cx + pw / 2) * k, bottom * k]
        d.rounded_rectangle(box, radius=22 * k, fill=PANEL + (255,))
        if dashed:
            dash(d, box, 22 * k, (255, 255, 255, 150), 2 * k, 8 * k, 6 * k)
        else:
            d.rounded_rectangle(box, radius=22 * k, outline=(255, 255, 255, 60), width=1 * k)

    # Small step numbers on the panels' top corners.
    num_f = font("SemiBold", 11 * k)
    for (cx, _), n in ((APP, "1"), (APPS, "2")):
        x, y = (cx - pw / 2 + 14) * k, (top + 14) * k
        r = 10 * k
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 235))
        d.text((x, y), n, font=num_f, fill=PANEL + (255,), anchor="mm")

    # Three chevrons between the panels, pointing at Applications, brighter
    # towards it.
    mid = (APPS[0] + pw / 2 + APP[0] - pw / 2) / 2
    for i, a in zip((-1, 0, 1), (255, 175, 95)):
        cx = (mid + i * 12) * k
        cy, h2, w2 = ICON_Y * k, 8 * k, 5 * k
        d.line([(cx + w2, cy - h2), (cx - w2, cy), (cx + w2, cy + h2)],
               fill=(255, 255, 255, a), width=int(2.4 * k), joint="curve")

    # Footer: the first-launch hint (the app is signed ad hoc).
    foot_f = font("Medium", 11 * k)
    foot = "Blocked the first time? System Settings › Privacy & Security › Open Anyway"
    d.text((W * k / 2, 412 * k), foot, font=foot_f, fill=(255, 255, 255, 190), anchor="mm")

    return img.resize((W * s, H * s), Image.LANCZOS).convert("RGB")


def dash(d, box, r, color, width, on, off):
    """A dashed rounded rectangle: dashes along its outline."""
    import math

    x0, y0, x1, y1 = box
    pts = []
    # Walk the outline in small steps.
    def arc(cx, cy, a0, a1):
        for i in range(25):
            a = math.radians(a0 + (a1 - a0) * i / 24)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))

    arc(x1 - r, y0 + r, -90, 0)
    arc(x1 - r, y1 - r, 0, 90)
    arc(x0 + r, y1 - r, 90, 180)
    arc(x0 + r, y0 + r, 180, 270)
    pts.append(pts[0])
    dense = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(bx - ax, by - ay)))
        dense += [(ax + (bx - ax) * j / n, ay + (by - ay) * j / n) for j in range(n)]
    period = on + off
    seg = []
    for i, p in enumerate(dense):
        if i % period < on:
            seg.append(p)
        elif seg:
            d.line(seg, fill=color, width=width)
            seg = []
    if seg:
        d.line(seg, fill=color, width=width)


if __name__ == "__main__":
    l = lum(PANEL)
    print(f"panel: white {1.05 / (l + 0.05):.2f}:1, black {(l + 0.05) / 0.05:.2f}:1")
    draw(1).save(OUT / "dmg-background.png", optimize=True)
    draw(2).save(OUT / "dmg-background@2x.png", optimize=True)
    print("written", OUT / "dmg-background.png", "and @2x")
