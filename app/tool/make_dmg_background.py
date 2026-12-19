#!/usr/bin/env python3
"""Draws the Mac .dmg window's background (macos/packaging/dmg-background.png
and @2x). Run from the repo root: python3 app/tool/make_dmg_background.py

The owner's design (design/dmg/background-source.png: the gradient and the
header) with Sidekick itself as the picture: a laptop and a phone showing
the real app (design/dmg/screen-*.png, CI renders), rising from the bottom
edge. Above them, one frosted shelf holds the two icons with a thin arrow
from Sidekick to Applications, and the first-launch hint sits under it.

The window is 640 × 453 (build.yml's create-dmg; the title bar covers the
bottom ~28 pt): Sidekick.app at (SIDEKICK), Applications at (APPLICATIONS),
icons 112. Keep build.yml in step. Finder writes their names in black
(light mode) or white (dark mode) and the background can't change that, so
the shelf is the gradient lightened to a luminance both read on (~4.5:1).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "app/macos/packaging"
DESIGN = ROOT / "design/dmg"
FONT = ROOT / "app/assets/fonts/Inter-Medium.otf"

W, H = 640, 453
SIDEKICK, APPLICATIONS = (200, 176), (440, 176)
SHELF = (96, 108, 544, 262)  # x0, y0, x1, y1
TARGET_LUM = 0.179  # black and white text both ≈ 4.5:1
HINT = "Blocked the first time? System Settings › Privacy & Security › Open Anyway"


def lum(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (ch(v) for v in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def lighten(c):
    """c mixed with white until it reaches TARGET_LUM."""
    lo, hi = 0.0, 1.0
    for _ in range(24):
        a = (lo + hi) / 2
        m = tuple(round(x + (255 - x) * a) for x in c[:3])
        lo, hi = (a, hi) if lum(m) < TARGET_LUM else (lo, a)
    return tuple(round(x + (255 - x) * hi) for x in c[:3])


def base(k):
    """The gradient (one row of the source, stretched) with its header."""
    src = Image.open(DESIGN / "background-source.png").convert("RGB")
    row = src.crop((0, 700, src.width, 701)).resize((W * k, 1), Image.LANCZOS)
    img = row.resize((W * k, H * k), Image.NEAREST)
    header = src.crop((0, 60, src.width, 240)).resize((W * k, round(180 * W * k / src.width)), Image.LANCZOS)
    img.paste(header, (0, round(60 * W * k / src.width) - 6 * k))
    return img.convert("RGBA"), row


def shadow(size, box, radius, blur, alpha):
    s = Image.new("L", size, 0)
    ImageDraw.Draw(s).rounded_rectangle(box, radius=radius, fill=alpha)
    return s.filter(ImageFilter.GaussianBlur(blur))


def rounded(img, radius):
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius=radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(m)
    return out


def draw(s):
    k = s * 3  # drawn at three times the size, then shrunk
    img, row = base(k)
    P = lambda v: round(v * k)  # noqa: E731

    # The devices, rising from the bottom edge.
    lx0, ly0, lw = 214, 300, 336  # laptop screen's outer edge
    lh = lw * 0.70
    px0, py0, pw = 152, 322, 104  # phone
    ph = pw * 2.1
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    for box, r in (((lx0, ly0, lx0 + lw, ly0 + lh), 14), ((px0, py0, px0 + pw, py0 + ph), 20)):
        m = shadow(img.size, [P(box[0]), P(box[1] + 10), P(box[2]), P(box[3] + 10)], P(r), P(14), 80)
        sh.alpha_composite(Image.merge("RGBA", (*[Image.new("L", img.size, 14)] * 3, m)))
    img.alpha_composite(sh)

    d = ImageDraw.Draw(img)
    # Laptop: black lid, thin bezel, the app on screen, a camera dot.
    d.rounded_rectangle([P(lx0), P(ly0), P(lx0 + lw), P(ly0 + lh)], radius=P(14), fill=(12, 12, 14, 255),
                        outline=(70, 70, 78, 255), width=max(1, P(0.6)))
    bez = 9
    sw, shh = lw - 2 * bez, round((lw - 2 * bez) * 0.75)
    screen = Image.open(DESIGN / "screen-computer.png").convert("RGB").resize((P(sw), P(shh)), Image.LANCZOS)
    img.alpha_composite(rounded(screen, P(5)), (P(lx0 + bez), P(ly0 + bez)))
    d.ellipse([P(lx0 + lw / 2 - 1.4), P(ly0 + 3.4), P(lx0 + lw / 2 + 1.4), P(ly0 + 6.2)], fill=(40, 40, 46, 255))

    # Phone: black body, the Sending screen, the island.
    d.rounded_rectangle([P(px0), P(py0), P(px0 + pw), P(py0 + ph)], radius=P(20), fill=(10, 10, 12, 255),
                        outline=(88, 88, 96, 255), width=max(1, P(0.8)))
    b = 4.5
    pscreen = Image.open(DESIGN / "screen-phone.png").convert("RGB").resize((P(pw - 2 * b), P((pw - 2 * b) * 844 / 390)),
                                                                         Image.LANCZOS)
    # The screen starts under a status-bar strip (the render has none), so
    # the island never covers its title.
    top = Image.new("RGB", (pscreen.width, P(14)), pscreen.getpixel((P(4), P(4))))
    full = Image.new("RGB", (pscreen.width, pscreen.height + top.height))
    full.paste(top, (0, 0))
    full.paste(pscreen, (0, top.height))
    img.alpha_composite(rounded(full, P(16)), (P(px0 + b), P(py0 + b)))
    d.rounded_rectangle([P(px0 + pw / 2 - 11), P(py0 + 8), P(px0 + pw / 2 + 11), P(py0 + 15)], radius=P(3.5),
                        fill=(0, 0, 0, 255))

    # The shelf: the gradient under it, lightened column by column.
    x0, y0, x1, y1 = SHELF
    cols = row.load()
    band = Image.new("RGB", (P(x1 - x0), 1))
    bp = band.load()
    for i in range(band.width):
        bp[i, 0] = lighten(cols[P(x0) + i, 0])
    band = band.resize((band.width, P(y1 - y0)), Image.NEAREST)
    mask = Image.new("L", band.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, band.width - 1, band.height - 1], radius=P(26), fill=255)
    img.paste(band, (P(x0), P(y0)), mask)
    d.rounded_rectangle([P(x0), P(y0), P(x1), P(y1)], radius=P(26), outline=(255, 255, 255, 70), width=max(1, P(1)))

    # One thin arrow, Sidekick → Applications.
    ay = SIDEKICK[1]
    ax0, ax1 = SIDEKICK[0] + 72, APPLICATIONS[0] - 72
    white = (255, 255, 255, 235)
    d.line([P(ax0), P(ay), P(ax1), P(ay)], fill=white, width=P(2))
    d.line([P(ax1 - 9), P(ay - 8), P(ax1), P(ay), P(ax1 - 9), P(ay + 8)], fill=white, width=P(2), joint="curve")

    # The first-launch hint under the shelf.
    f = ImageFont.truetype(str(FONT), P(10.5))
    d.text((P(W / 2), P(y1 + 18)), HINT, font=f, fill=(255, 255, 255, 215), anchor="mm")

    return img.resize((W * s, H * s), Image.LANCZOS).convert("RGB")


if __name__ == "__main__":
    draw(1).save(OUT / "dmg-background.png", optimize=True)
    draw(2).save(OUT / "dmg-background@2x.png", optimize=True)
    print("written", OUT / "dmg-background.png", "and @2x")
