#!/usr/bin/env python3
"""Draws the Mac .dmg window's background (macos/packaging/dmg-background.png
and @2x). Run from the repo root: python3 app/tool/make_dmg_background.py

In Sidekick's own colours (4.0: the #121212 page, white text, K.muted):
the owner's header (icon, a bar, "Install Sidekick", "Drag Sidekick into
Applications"), one long rounded shelf behind both icons with a thin arrow
between them, the first-launch hint, and the real app on
a laptop and a phone (design/dmg/screen-*.png, CI renders) rising from the
bottom edge. The shelf is mid grey because Finder writes the icon names in
black (light mode) or white (dark mode) and the background can't change
that; on this grey both read (~4.5:1 each).

The window is 640 × 453 (build.yml's create-dmg; the title bar covers the
bottom ~28 pt). Icon spots SIDEKICK and APPLICATIONS must match build.yml.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "app/macos/packaging"
DESIGN = ROOT / "design/dmg"
FONTS = ROOT / "app/assets/fonts"
ICON = ROOT / "design/logo-sk/1-ink.png"

W, H = 640, 453
SIDEKICK, APPLICATIONS = (210, 178), (430, 178)
PAGE = (18, 18, 18)  # Sidekick 4.0's page (ui/kit.dart K.page)
MUTED = (161, 161, 166)  # K.muted
TILE = (118, 118, 122)  # the shelf, mid grey: black and white names both ≈ 4.5:1
TILE_W, TILE_TOP, TILE_BOTTOM = 140, 110, 262
HINT = "Blocked the first time? System Settings › Privacy & Security › Open Anyway"


def lum(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = (ch(v) for v in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def rounded(img, radius):
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius=radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(m)
    return out


def draw(s):
    k = s * 3  # drawn at three times the size, then shrunk
    P = lambda v: round(v * k)  # noqa: E731
    img = Image.new("RGBA", (W * k, H * k), PAGE + (255,))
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
    # A hairline (K.line) so the dark icon doesn't melt into the page.
    d.rounded_rectangle([round(x), top, round(x) + icon.width - 1, top + icon.height - 1], radius=P(9.5),
                        outline=(255, 255, 255, 22), width=max(1, P(0.5)))
    x += icon.width + gap
    d.rectangle([round(x), top + P(5), round(x) + P(2) - 1, top + P(35)], fill=(255, 255, 255, 200))
    x += P(2) + gap
    d.text((x, top + P(1)), title, font=title_f, fill=white)
    d.text((x, top + P(26)), sub, font=sub_f, fill=MUTED + (255,))

    # One long rounded shelf behind both icons.
    d.rounded_rectangle([P(SIDEKICK[0] - TILE_W / 2), P(TILE_TOP), P(APPLICATIONS[0] + TILE_W / 2), P(TILE_BOTTOM)],
                        radius=P(28), fill=TILE + (255,))

    # One thin arrow, Sidekick → Applications.
    y = P(SIDEKICK[1])
    x0, x1 = P(SIDEKICK[0] + TILE_W / 2 + 12), P(APPLICATIONS[0] - TILE_W / 2 - 12)
    arrow = (255, 255, 255, 220)
    d.line([x0, y, x1, y], fill=arrow, width=P(1.5))
    d.line([x1 - P(7), y - P(6), x1, y, x1 - P(7), y + P(6)], fill=arrow, width=P(1.5), joint="curve")

    # The devices, rising from the bottom edge, with one soft shadow.
    lx, ly, lw = 220, 310, 316
    lh = lw * 0.7
    px, py, pw = 168, 336, 96
    ph = pw * 2.1
    d.rounded_rectangle([P(lx), P(ly), P(lx + lw), P(ly + lh)], radius=P(13), fill=(8, 8, 9, 255),
                        outline=(58, 58, 62, 255), width=P(1))
    bez = 8
    sw = lw - 2 * bez
    screen = Image.open(DESIGN / "screen-computer.png").convert("RGB").resize((P(sw), P(sw * 0.75)), Image.LANCZOS)
    img.alpha_composite(rounded(screen, P(5)), (P(lx + bez), P(ly + bez)))

    d.rounded_rectangle([P(px), P(py), P(px + pw), P(py + ph)], radius=P(19), fill=(8, 8, 9, 255),
                        outline=(70, 70, 76, 255), width=P(1))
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
    d.text((P(W / 2), P(284)), HINT, font=f, fill=MUTED + (255,), anchor="mm")

    return img.resize((W * s, H * s), Image.LANCZOS).convert("RGB")


if __name__ == "__main__":
    t = lum(TILE)
    print(f"shelf: white {1.05 / (t + 0.05):.2f}:1, black {(t + 0.05) / 0.05:.2f}:1")
    draw(1).save(OUT / "dmg-background.png", optimize=True)
    draw(2).save(OUT / "dmg-background@2x.png", optimize=True)
    print("written", OUT / "dmg-background.png", "and @2x")
