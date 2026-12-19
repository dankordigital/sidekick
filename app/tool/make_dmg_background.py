#!/usr/bin/env python3
"""Draws the Mac .dmg window's background (macos/packaging/dmg-background.png
and @2x). Run from the repo root: python3 app/tool/make_dmg_background.py

The owner's design (design/dmg/background-source.png: a blue → violet
gradient, the icon, a bar, "Install Sidekick", "Drag Sidekick into
Applications") made quiet: the gradient keeps its hues but every column has
the same luminance, the one where Finder's icon names read in black (light
mode) and white (dark mode) alike (~4.5:1 each; the background can't change
their colour), so nothing needs a panel behind it. Below: Sidekick → a thin
arrow → Applications, then the real app on a laptop and a phone
(design/dmg/screen-*.png, CI renders) rising from the bottom edge.

The window is 640 × 453 (build.yml's create-dmg; the title bar covers the
bottom ~28 pt). Icon spots SIDEKICK and APPLICATIONS must match build.yml.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "app/macos/packaging"
DESIGN = ROOT / "design/dmg"
FONTS = ROOT / "app/assets/fonts"
ICON = ROOT / "design/logo-sk/1-ink.png"

W, H = 640, 453
SIDEKICK, APPLICATIONS = (210, 168), (430, 168)
LEFT, RIGHT = (0, 74, 173), (200, 108, 230)  # the owner's gradient ends
TARGET_LUM = 0.179  # black and white text both ≈ 4.5:1
HINT = "Blocked the first time? System Settings › Privacy & Security › Open Anyway"


def lum(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (ch(v) for v in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def at_target(c):
    """c mixed with white or black until it reaches TARGET_LUM."""
    toward = (255, 255, 255) if lum(c) < TARGET_LUM else (0, 0, 0)
    lo, hi = 0.0, 1.0
    for _ in range(24):
        a = (lo + hi) / 2
        m = tuple(x + (t - x) * a for x, t in zip(c, toward))
        if (lum(m) < TARGET_LUM) == (toward[0] == 255):
            lo = a
        else:
            hi = a
    return tuple(round(x + (t - x) * hi) for x, t in zip(c, toward))


def gradient(w, h):
    row = Image.new("RGB", (w, 1))
    px = row.load()
    for x in range(w):
        t = x / (w - 1)
        px[x, 0] = at_target(tuple(a + (b - a) * t for a, b in zip(LEFT, RIGHT)))
    return row.resize((w, h), Image.NEAREST)


def rounded(img, radius):
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius=radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(m)
    return out


def draw(s):
    k = s * 3  # drawn at three times the size, then shrunk
    P = lambda v: round(v * k)  # noqa: E731
    img = gradient(W * k, H * k).convert("RGBA")
    d = ImageDraw.Draw(img)
    white = (255, 255, 255, 255)

    # Header: icon, bar, title and subtitle, centred as a group.
    title_f = ImageFont.truetype(str(FONTS / "Inter-SemiBold.otf"), P(22))
    sub_f = ImageFont.truetype(str(FONTS / "Inter-Regular.otf"), P(13))
    title, sub = "Install Sidekick", "Drag Sidekick into Applications"
    icon = Image.open(ICON).convert("RGBA").resize((P(40), P(40)), Image.LANCZOS)
    text_w = max(d.textlength(title, font=title_f), d.textlength(sub, font=sub_f))
    gap = P(14)
    x = (W * k - (icon.width + gap + P(2) + gap + text_w)) / 2
    top = P(34)
    img.alpha_composite(icon, (round(x), top))
    x += icon.width + gap
    d.rectangle([round(x), top + P(5), round(x) + P(2) - 1, top + P(35)], fill=(255, 255, 255, 200))
    x += P(2) + gap
    d.text((x, top + P(1)), title, font=title_f, fill=white)
    d.text((x, top + P(26)), sub, font=sub_f, fill=(255, 255, 255, 215))

    # One thin arrow, Sidekick → Applications.
    y = P(SIDEKICK[1])
    x0, x1 = P(SIDEKICK[0] + 74), P(APPLICATIONS[0] - 74)
    arrow = (255, 255, 255, 220)
    d.line([x0, y, x1, y], fill=arrow, width=P(1.5))
    d.line([x1 - P(7), y - P(6), x1, y, x1 - P(7), y + P(6)], fill=arrow, width=P(1.5), joint="curve")

    # The devices, rising from the bottom edge, with one soft shadow.
    lx, ly, lw = 220, 292, 316
    lh = lw * 0.7
    px, py, pw = 168, 318, 96
    ph = pw * 2.1
    m = Image.new("L", img.size, 0)
    md = ImageDraw.Draw(m)
    md.rounded_rectangle([P(lx), P(ly + 8), P(lx + lw), P(ly + lh)], radius=P(14), fill=70)
    md.rounded_rectangle([P(px), P(py + 8), P(px + pw), P(py + ph)], radius=P(20), fill=70)
    m = m.filter(ImageFilter.GaussianBlur(P(12)))
    img.alpha_composite(Image.merge("RGBA", (*[Image.new("L", img.size, 20)] * 3, m)))

    d.rounded_rectangle([P(lx), P(ly), P(lx + lw), P(ly + lh)], radius=P(13), fill=(14, 14, 16, 255))
    bez = 8
    sw = lw - 2 * bez
    screen = Image.open(DESIGN / "screen-computer.png").convert("RGB").resize((P(sw), P(sw * 0.75)), Image.LANCZOS)
    img.alpha_composite(rounded(screen, P(5)), (P(lx + bez), P(ly + bez)))

    d.rounded_rectangle([P(px), P(py), P(px + pw), P(py + ph)], radius=P(19), fill=(14, 14, 16, 255))
    b = 4
    shot = Image.open(DESIGN / "screen-phone.png").convert("RGB")
    shot = shot.resize((P(pw - 2 * b), round(P(pw - 2 * b) * shot.height / shot.width)), Image.LANCZOS)
    bar = Image.new("RGB", (shot.width, P(13)), shot.getpixel((P(3), P(3))))
    full = Image.new("RGB", (shot.width, shot.height + bar.height))
    full.paste(bar, (0, 0))
    full.paste(shot, (0, bar.height))
    img.alpha_composite(rounded(full, P(15)), (P(px + b), P(py + b)))
    d.rounded_rectangle([P(px + pw / 2 - 10), P(py + 8), P(px + pw / 2 + 10), P(py + 14)], radius=P(3),
                        fill=(0, 0, 0, 255))

    # The first-launch hint, quiet, between the icons and the devices.
    f = ImageFont.truetype(str(FONTS / "Inter-Regular.otf"), P(10))
    d.text((P(W / 2), P(262)), HINT, font=f, fill=(255, 255, 255, 190), anchor="mm")

    return img.resize((W * s, H * s), Image.LANCZOS).convert("RGB")


if __name__ == "__main__":
    print(f"gradient: {at_target(LEFT)} → {at_target(RIGHT)}, black and white ≈ 4.5:1")
    draw(1).save(OUT / "dmg-background.png", optimize=True)
    draw(2).save(OUT / "dmg-background@2x.png", optimize=True)
    print("written", OUT / "dmg-background.png", "and @2x")
