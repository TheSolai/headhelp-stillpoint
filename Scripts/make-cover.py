#!/usr/bin/env python3
"""Render Stillpoint's product cover — 1200×630, the Open Graph standard.

The cover is a real screenshot of the running app on a dark slate panel, with the
product name and the one-line promise over it. It matches the promo video and the
showcase site, so the listing, the video and the page all look like the same product.

Usage: make-cover.py <screenshot.png> <output.png>
"""

import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
except ImportError:
    print("make-cover: Pillow is required (pip install Pillow)", file=sys.stderr)
    sys.exit(2)

WIDTH, HEIGHT = 1200, 630
INK = (10, 16, 28)
TEAL = (22, 163, 148)
TEAL_LITE = (63, 208, 189)
PAPER = (246, 247, 245)
TEXT_DIM = (139, 154, 178)

DISPLAY_FONT = "/System/Library/Fonts/Avenir Next.ttc"
REGULAR_FONT = "/System/Library/Fonts/HelveticaNeue.ttc"


def font(path: str, size: int, index: int = 0) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size, index=index)


def centred(draw: ImageDraw.ImageDraw, text: str, y: int, f: ImageFont.FreeTypeFont, fill) -> None:
    left, top, right, bottom = draw.textbbox((0, 0), text, font=f)
    draw.text(((WIDTH - (right - left)) / 2 - left, y), text, font=f, fill=fill)


def render(screenshot_path: str, output_path: str) -> None:
    base = Image.new("RGB", (WIDTH, HEIGHT), INK)
    draw = ImageDraw.Draw(base)

    # The app screenshot sits as a raised panel on the right.
    shot = Image.open(screenshot_path).convert("RGB")
    panel_w, panel_h = 570, 400
    scale = max(panel_w / shot.width, panel_h / shot.height)
    shot = shot.resize((int(shot.width * scale), int(shot.height * scale)), Image.LANCZOS)
    shot = shot.crop((0, 0, min(shot.width, int(panel_w / scale)), min(shot.height, int(panel_h / scale))))

    px, py = WIDTH - shot.width - 60, 165
    shadow = Image.new("RGBA", (shot.width + 70, shot.height + 70), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (35, 35, 35 + shot.width, 35 + shot.height), radius=16, fill=(0, 0, 0, 200)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(20))
    base.paste(shadow, (px - 35, py - 35 + 12), shadow)

    frame = Image.new("RGBA", (shot.width, shot.height), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        (0, 0, shot.width - 1, shot.height - 1), radius=14, outline=(64, 86, 118, 210), width=2
    )
    base.paste(shot, (px, py))
    base.paste(frame, (px, py), frame)

    # The wordmark, on the left.
    draw.text((70, 168), "A NATIVE MACOS APP", font=font(REGULAR_FONT, 19, 1), fill=TEAL_LITE)
    draw.text((64, 205), "Stillpoint", font=font(DISPLAY_FONT, 84), fill=PAPER)
    draw.rounded_rectangle((70, 318, 200, 323), radius=2, fill=TEAL)
    draw.text(
        (70, 352),
        "A private mental-health\nworkbook studio that runs\nentirely on your Mac.",
        font=font(REGULAR_FONT, 25),
        fill=(226, 233, 244),
        spacing=10,
    )
    draw.text(
        (70, 520),
        "£5  ·  MIT licensed  ·  17 free public-domain books",
        font=font(REGULAR_FONT, 20),
        fill=TEXT_DIM,
    )

    os.makedirs(os.path.dirname(os.path.abspath(output_path)) or ".", exist_ok=True)
    base.save(output_path)
    print(f"wrote {output_path} ({WIDTH}x{HEIGHT})")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__.strip())
        sys.exit(1)
    render(sys.argv[1], sys.argv[2])
