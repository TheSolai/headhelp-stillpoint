#!/usr/bin/env python3
"""Build Stillpoint's promo video from the real showcase screenshots.

The frames are assembled with Pillow and piped straight into ffmpeg, so every pixel of the
video comes from a genuine screenshot of the running app. Nothing here is mocked up.

Usage:
    python3 Scripts/make-promo-video.py <screenshots-dir> <output.mp4> [--fps 30]
"""

import math
import os
import shutil
import subprocess
import sys

try:
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
except ImportError:
    print("make-promo-video: Pillow is required (pip install Pillow)", file=sys.stderr)
    sys.exit(2)

# ─────────────────────────────────────────────────────────────
# Palette — matches site/style.css
# ─────────────────────────────────────────────────────────────
INK = (10, 16, 28)
INK_2 = (16, 26, 43)
INK_3 = (22, 34, 58)
PAPER = (246, 247, 245)
TEAL = (22, 163, 148)
TEAL_LITE = (63, 208, 189)
SAND = (216, 178, 115)
TEXT_LITE = (207, 216, 230)
TEXT_LITE_DIM = (139, 154, 178)

WIDTH = 1920
HEIGHT = 1240
FPS = 30

REGULAR_FONT = "/System/Library/Fonts/HelveticaNeue.ttc"
DISPLAY_FONT = "/System/Library/Fonts/Avenir Next.ttc"
MONO_FONT = "/System/Library/Fonts/Menlo.ttc"


def font(path: str, size: int, index: int = 0) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size, index=index)


# ─────────────────────────────────────────────────────────────
# Scenes
# ─────────────────────────────────────────────────────────────

SLIDES = [
    ("01-today-dashboard.png", "Today", "Mood, check-ins, and what to do next"),
    ("02-courses-catalog.png", "Courses", "10 courses · 45 modules · 721 minutes"),
    ("12-free-library.png", "Free library", "17 public-domain and openly-licensed titles"),
    ("03-book-reader.png", "Reader", "William James, read on your own Mac"),
    ("04-therapeutic-companion.png", "Companion", "Answers grounded in your own library"),
    ("05-encrypted-journal.png", "Journal", "Passphrase-encrypted, on your disk only"),
    ("06-writing-studio.png", "Writing", "12 templates · 6 creative forms"),
    ("07-self-discovery.png", "Discover", "12 self-discovery assessments"),
    ("08-homework-tracker.png", "Homework", "Track what you practised between sessions"),
    ("09-knowledge-library.png", "Library", "Your books, indexed and embedded locally"),
    ("10-progress-analytics.png", "Progress", "Charts that stay on your Mac"),
]


def vertical_gradient(width: int, height: int, top: tuple, bottom: tuple) -> Image.Image:
    """A vertical gradient, built small and upscaled — cheap and smooth."""
    strip = Image.new("RGB", (1, height))
    for y in range(height):
        t = y / max(1, height - 1)
        strip.putpixel(
            (0, y),
            (
                int(top[0] + (bottom[0] - top[0]) * t),
                int(top[1] + (bottom[1] - top[1]) * t),
                int(top[2] + (bottom[2] - top[2]) * t),
            ),
        )
    return strip.resize((width, height), Image.BILINEAR)


def background() -> Image.Image:
    """The shared backdrop: a deep ink gradient with a soft teal glow."""
    base = vertical_gradient(WIDTH, HEIGHT, INK_2, INK)
    glow = Image.new("RGB", (WIDTH, HEIGHT), (0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((WIDTH * 0.1, -HEIGHT * 0.55, WIDTH * 0.9, HEIGHT * 0.45), fill=(9, 46, 44))
    glow = glow.filter(ImageFilter.GaussianBlur(190))
    return Image.blend(base, Image.blend(base, glow, 0.55), 0.45)


def centred(draw: ImageDraw.ImageDraw, text: str, y: int, f: ImageFont.FreeTypeFont, fill) -> None:
    left, top, right, bottom = draw.textbbox((0, 0), text, font=f)
    draw.text(((WIDTH - (right - left)) / 2 - left, y), text, font=f, fill=fill)


def rule(draw: ImageDraw.ImageDraw, y: int, width: int = 160) -> None:
    x0 = (WIDTH - width) // 2
    draw.rounded_rectangle((x0, y, x0 + width, y + 5), radius=2, fill=TEAL)


def title_card() -> Image.Image:
    img = background()
    draw = ImageDraw.Draw(img)

    centred(draw, "A NATIVE MACOS APP", 250, font(REGULAR_FONT, 30, 1), TEAL_LITE)
    centred(draw, "Stillpoint", 305, font(DISPLAY_FONT, 168), PAPER)

    rule(draw, 520)

    centred(
        draw,
        "A private mental-health workbook studio",
        566,
        font(REGULAR_FONT, 46),
        TEXT_LITE,
    )
    centred(
        draw,
        "that runs entirely on your Mac.",
        626,
        font(REGULAR_FONT, 46),
        TEXT_LITE,
    )

    centred(
        draw,
        "10 courses  ·  45 modules  ·  721 minutes  ·  encrypted vault",
        740,
        font(REGULAR_FONT, 30),
        TEXT_LITE_DIM,
    )
    centred(
        draw,
        "and 17 free public-domain books to read",
        788,
        font(REGULAR_FONT, 30),
        TEXT_LITE_DIM,
    )
    return img


def slide_card(image_path: str, label: str, caption: str, index: int, total: int) -> Image.Image:
    img = background()
    draw = ImageDraw.Draw(img)

    shot = Image.open(image_path).convert("RGB")

    # The window sits on a raised panel, with a soft drop shadow. The panel is kept clear of
    # the caption line at the bottom so the two never overlap.
    panel_top = 132
    panel_bottom = HEIGHT - 148
    panel_w = WIDTH - 200
    panel_h = panel_bottom - panel_top

    scale = min(panel_w / shot.width, panel_h / shot.height)
    shot = shot.resize((int(shot.width * scale), int(shot.height * scale)), Image.LANCZOS)

    px = (WIDTH - shot.width) // 2
    py = panel_top + (panel_h - shot.height) // 2

    shadow = Image.new("RGBA", (shot.width + 80, shot.height + 80), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (40, 40, 40 + shot.width, 40 + shot.height), radius=18, fill=(0, 0, 0, 190)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    img.paste(shadow, (px - 40, py - 40 + 14), shadow)

    frame = Image.new("RGBA", (shot.width, shot.height), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        (0, 0, shot.width - 1, shot.height - 1), radius=16, outline=(70, 92, 124, 200), width=2
    )
    img.paste(shot, (px, py))
    img.paste(frame, (px, py), frame)

    # The label pill, top left.
    label_font = font(DISPLAY_FONT, 34)
    left, top, right, bottom = draw.textbbox((0, 0), label.upper(), font=label_font)
    pad_x, pad_y = 22, 12
    pill_w, pill_h = (right - left) + pad_x * 2, (bottom - top) + pad_y * 2
    draw.rounded_rectangle((72, 52, 72 + pill_w, 52 + pill_h), radius=pill_h // 2, fill=TEAL)
    draw.text((72 + pad_x - left, 52 + pad_y - top), label.upper(), font=label_font, fill=INK)

    draw.text(
        (WIDTH - 128, 66),
        f"{index:02d} / {total:02d}",
        font=font(MONO_FONT, 26),
        fill=TEXT_LITE_DIM,
    )

    draw.text(
        (76, HEIGHT - 96),
        caption,
        font=font(REGULAR_FONT, 34),
        fill=TEXT_LITE,
    )
    return img


def outro_card() -> Image.Image:
    img = background()
    draw = ImageDraw.Draw(img)

    centred(draw, "Stillpoint", 210, font(DISPLAY_FONT, 132), PAPER)
    rule(draw, 400, width=140)
    centred(draw, "Free.  Private.  Yours.", 452, font(REGULAR_FONT, 52), TEAL_LITE)

    rows = [
        ("GET IT", "£5 on Gumroad  ·  the source is public"),
        ("READ IT", "github.com/TheSolAI/headhelp-stillpoint  ·  MIT"),
        ("SUPPORT IT", "monzo.me/annemarielee"),
    ]
    y = 600
    for label, value in rows:
        label_font = font(DISPLAY_FONT, 26)
        draw.rounded_rectangle((540, y, 540 + 196, y + 42), radius=21, fill=(30, 52, 78))
        draw.text((556, y + 8), label, font=label_font, fill=TEAL_LITE)
        draw.text((768, y + 6), value, font=font(MONO_FONT, 28), fill=TEXT_LITE)
        y += 74

    centred(
        draw,
        "thesolai.github.io/headhelp-stillpoint",
        872,
        font(MONO_FONT, 28),
        TEAL_LITE,
    )

    centred(
        draw,
        "Not a medical device. It does not diagnose, and it does not replace care.",
        930,
        font(REGULAR_FONT, 26),
        TEXT_LITE_DIM,
    )
    centred(
        draw,
        "Stillpoint is released under the MIT licence.",
        974,
        font(REGULAR_FONT, 26),
        TEXT_LITE_DIM,
    )
    return img


# ─────────────────────────────────────────────────────────────
# Rendering
# ─────────────────────────────────────────────────────────────

def crossfade(a: Image.Image, b: Image.Image, progress: float) -> Image.Image:
    return Image.blend(a, b, progress)


def ease(t: float) -> float:
    return t * t * (3 - 2 * t)


def render(screenshots_dir: str, output_path: str, fps: int) -> None:
    scenes: list[tuple[Image.Image, float]] = [(title_card(), 4.0)]

    for i, (filename, label, caption) in enumerate(SLIDES):
        path = os.path.join(screenshots_dir, filename)
        if not os.path.exists(path):
            print(f"make-promo-video: missing {path}, skipping", file=sys.stderr)
            continue
        scenes.append((slide_card(path, label, caption, i + 1, len(SLIDES)), 4.0))

    scenes.append((outro_card(), 5.0))

    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        print("make-promo-video: ffmpeg is required (brew install ffmpeg)", file=sys.stderr)
        sys.exit(2)

    os.makedirs(os.path.dirname(os.path.abspath(output_path)) or ".", exist_ok=True)

    command = [
        ffmpeg,
        "-y",
        "-f", "rawvideo",
        "-pix_fmt", "rgb24",
        "-s", f"{WIDTH}x{HEIGHT}",
        "-r", str(fps),
        "-i", "-",
        "-c:v", "libx264",
        "-preset", "slow",
        "-crf", "19",
        "-pix_fmt", "yuv420p",
        "-movflags", "+faststart",
        output_path,
    ]
    process = subprocess.Popen(command, stdin=subprocess.PIPE, stderr=subprocess.PIPE)

    transition = 0.55  # seconds of crossfade between scenes
    written = 0

    def emit(frame: Image.Image) -> None:
        nonlocal written
        process.stdin.write(frame.tobytes())
        written += 1

    for index, (scene, duration) in enumerate(scenes):
        frames = int(duration * fps)
        for f in range(frames):
            emit(scene)

        # Crossfade into the next scene.
        if index + 1 < len(scenes):
            nxt = scenes[index + 1][0]
            fade_frames = int(transition * fps)
            for f in range(fade_frames):
                t = ease((f + 1) / (fade_frames + 1))
                emit(crossfade(scene, nxt, t))

    process.stdin.close()
    process.wait()

    if process.returncode != 0:
        err = process.stderr.read().decode("utf-8", "replace")
        print("make-promo-video: ffmpeg failed\n" + err[-2000:], file=sys.stderr)
        sys.exit(1)

    print(f"wrote {output_path} ({written} frames, {written / fps:.1f}s)")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    fps = FPS
    for a in sys.argv[1:]:
        if a.startswith("--fps"):
            fps = int(a.split("=")[1]) if "=" in a else FPS
    if len(args) < 2:
        print(__doc__.strip())
        sys.exit(1)
    render(args[0], args[1], fps)
