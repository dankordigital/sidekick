#!/usr/bin/env python3
"""Draws the Mac .dmg window's background (macos/packaging/dmg-background.png
and @2x). Run from the repo root: python3 app/tool/make_dmg_background.py

The owner's design (design/dmg/background-source.png: the gradient, the
header and the first-launch hint) with Sidekick drawn over it: a phone and a
laptop at the edges, a dashed transfer arc between them carrying a file, a
photo and a link with a lock in the middle, frosted tiles under the two
icons and chevrons pointing at Applications.

The window is 640 × 453 (build.yml's create-dmg): Applications at (233, 293),
Sidekick.app at (417, 293), icons 112. Finder writes their names under them
in black (light mode) or white (dark mode) and the background can't change
that, so each tile is tuned to a luminance both read on (~4.5:1 each way).
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "app/macos/packaging"
SOURCE = ROOT / "design/dmg/background-source.png"

W, H = 640, 453
APPS, APP = (233, 293), (417, 293)
TILE_W, TILE_TOP, TILE_BOTTOM = 132, 210, 384
TARGET_LUM = 0.179  # black and white text both ≈ 4.5:1
FOOTER = (1335, 1380)  # the hint's rows in the source
FOOTER_TO = 1262  # moved up: the window's title bar hides the bottom ~28 pt


def lum(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (ch(v) for v in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def toward_white(c, a):
    return tuple(round(x + (255 - x) * a) for x in c[:3])


def tile_alpha(bg):
    """How much white over bg reaches TARGET_LUM (bisection)."""
    lo, hi = 0.0, 1.0
    for _ in range(30):
        mid = (lo + hi) / 2
        if lum(toward_white(bg, mid)) < TARGET_LUM:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def base(k):
    """The owner's design at W*k × H*k, hint moved up."""
    src = Image.open(SOURCE).convert("RGB")
    strip = src.crop((0, FOOTER[0], src.width, FOOTER[1]))
    clean = src.crop((0, 700, src.width, 700 + strip.height))  # gradient only
    src.paste(clean, (0, FOOTER[0]))
    src.paste(strip, (0, FOOTER_TO))
    return src.resize((W * k, H * k), Image.LANCZOS).convert("RGBA")


def bezier(p0, c, p2, t):
    return tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t**2 * d for a, b, d in zip(p0, c, p2))


def dashed(d, pts, color, width, on, off):
    dense = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(bx - ax, by - ay)))
        dense += [(ax + (bx - ax) * j / n, ay + (by - ay) * j / n) for j in range(n)]
    seg = []
    for i, p in enumerate(dense):
        if i % (on + off) < on:
            seg.append(p)
        elif seg:
            d.line(seg, fill=color, width=width)
            seg = []
    if seg:
        d.line(seg, fill=color, width=width)


def rounded_dashes(d, box, r, color, width, on, off):
    x0, y0, x1, y1 = box
    pts = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        pts += [(cx + r * math.cos(math.radians(a0 + 90 * i / 24)), cy + r * math.sin(math.radians(a0 + 90 * i / 24)))
                for i in range(25)]
    dashed(d, pts + [pts[0]], color, width, on, off)


def draw(s):
    k = s * 2  # drawn at twice the size, then shrunk
    img = base(k)
    bg = img.copy()
    art = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(art)
    P = lambda x, y: (x * k, y * k)  # noqa: E731
    line = (255, 255, 255, 70)
    faint = (255, 255, 255, 38)

    # A phone on the left edge.
    d.rounded_rectangle([*P(22, 236), *P(92, 372)], radius=14 * k, outline=line, width=int(2 * k))
    d.rounded_rectangle([*P(46, 244), *P(68, 250)], radius=3 * k, fill=line)
    for y in (272, 290, 308):  # a chat on its screen
        d.rounded_rectangle([*P(32, y), *P(70 if y != 290 else 58, y + 10)], radius=5 * k, fill=faint)
    d.rounded_rectangle([*P(46, 326), *P(82, 336)], radius=5 * k, fill=(255, 255, 255, 60))

    # A laptop on the right edge.
    d.rounded_rectangle([*P(552, 240), *P(672, 330)], radius=8 * k, outline=line, width=int(2 * k))
    d.rounded_rectangle([*P(538, 334), *P(690, 342)], radius=4 * k, fill=line)
    for y, w in ((256, 70), (272, 50), (288, 62)):
        d.rounded_rectangle([*P(566, y), *P(566 + w, y + 8)], radius=4 * k, fill=faint)
    # The remote touchpad's pointer on its screen.
    cx, cy = 604, 304
    d.polygon([P(cx, cy), P(cx, cy + 16), P(cx + 4, cy + 12), P(cx + 8, cy + 19), P(cx + 10, cy + 18),
               P(cx + 6, cy + 11), P(cx + 11, cy + 11)], fill=(255, 255, 255, 90))

    # The transfer arc from the phone to the laptop.
    p0, c, p2 = (58, 230), (320, 50), (610, 232)
    pts = [P(*bezier(p0, c, p2, i / 200)) for i in range(201)]
    dashed(d, pts, (255, 255, 255, 80), int(1.6 * k), int(6 * k), int(6 * k))

    def chip(t, glyph):
        x, y = bezier(p0, c, p2, t)
        r = 13
        d.rounded_rectangle([*P(x - r, y - r), *P(x + r, y + r)], radius=8 * k, fill=(255, 255, 255, 46),
                            outline=(255, 255, 255, 110), width=int(1.2 * k))
        g = (255, 255, 255, 220)
        w = int(1.6 * k)
        if glyph == "file":
            d.line([P(x - 4, y - 7), P(x + 2, y - 7), P(x + 5, y - 4), P(x + 5, y + 7), P(x - 4, y + 7), P(x - 4, y - 7)],
                   fill=g, width=w, joint="curve")
            d.line([P(x - 1, y), P(x + 3, y)], fill=g, width=w)
        elif glyph == "photo":
            d.rounded_rectangle([*P(x - 6, y - 5), *P(x + 6, y + 6)], radius=2 * k, outline=g, width=w)
            d.line([P(x - 5, y + 5), P(x - 1, y), P(x + 2, y + 3), P(x + 3, y + 2), P(x + 6, y + 5)], fill=g, width=w)
            d.ellipse([*P(x + 1.5, y - 3.5), *P(x + 4, y - 1)], fill=g)
        elif glyph == "link":
            for dx in (-2.6, 2.6):
                d.rounded_rectangle([*P(x + dx - 4, y - 2.6), *P(x + dx + 4, y + 2.6)], radius=2.6 * k,
                                    outline=g, width=w)
        elif glyph == "lock":
            d.rounded_rectangle([*P(x - 5.5, y - 1), *P(x + 5.5, y + 7)], radius=2 * k, fill=g)
            d.arc([*P(x - 3.6, y - 7.5), *P(x + 3.6, y + 1)], 180, 360, fill=g, width=w)
            d.line([P(x - 3.6, y - 3.2), P(x - 3.6, y - 0.5)], fill=g, width=w)
            d.line([P(x + 3.6, y - 3.2), P(x + 3.6, y - 0.5)], fill=g, width=w)

    for t, glyph in ((0.22, "photo"), (0.38, "file"), (0.5, "lock"), (0.62, "link"), (0.78, "file")):
        chip(t, glyph)

    img.alpha_composite(art)
    d = ImageDraw.Draw(img)

    # Frosted tiles under the icons, each tuned to TARGET_LUM over its own
    # stretch of gradient (sampled at its centre).
    for (cx, cy), dashed_edge in ((APP, False), (APPS, True)):
        under = bg.getpixel((int(cx * k), int(cy * k)))
        fill = toward_white(under, tile_alpha(under))
        box = [*P(cx - TILE_W / 2, TILE_TOP), *P(cx + TILE_W / 2, TILE_BOTTOM)]
        d.rounded_rectangle(box, radius=24 * k, fill=fill + (255,))
        if dashed_edge:
            rounded_dashes(d, box, 24 * k, (255, 255, 255, 200), int(2 * k), int(8 * k), int(6 * k))
        else:
            d.rounded_rectangle(box, radius=24 * k, outline=(255, 255, 255, 120), width=int(1.4 * k))

    # Chevrons between the tiles, pointing at Applications.
    mid = (APPS[0] + APP[0]) / 2
    for i, a in zip((-1, 0, 1), (255, 175, 95)):
        x, y = (mid + i * 12) * k, APP[1] * k
        d.line([(x + 5 * k, y - 8 * k), (x - 5 * k, y), (x + 5 * k, y + 8 * k)], fill=(255, 255, 255, a),
               width=int(2.4 * k), joint="curve")

    return img.resize((W * s, H * s), Image.LANCZOS).convert("RGB")


if __name__ == "__main__":
    draw(1).save(OUT / "dmg-background.png", optimize=True)
    draw(2).save(OUT / "dmg-background@2x.png", optimize=True)
    print("written", OUT / "dmg-background.png", "and @2x")
