#!/usr/bin/env python3
"""Compose Stillpoint's showcase screenshots.

The capture harness writes two images per screen:

  raw-<name>-window.png   the live app window (the detail pane renders perfectly)
  raw-<name>-sidebar.png  the navigation sidebar, rendered on its own

They are pasted together here, in plain image space, because a SwiftUI `List` inside a
`NavigationSplitView` does not paint when the view hierarchy is rasterised outside a real
display. See Sources/Stillpoint/Capture/StillpointCapture.swift for the details.

Usage:  python3 Scripts/compose-screenshots.py <input-dir> <output-dir>
"""

import os
import sys

try:
    from PIL import Image
except ImportError:
    print("compose-screenshots: Pillow is required (pip install Pillow)", file=sys.stderr)
    sys.exit(2)

# The sidebar column, in pixels, at the 2x backing scale used by the capture.
# The capture renders the plain sidebar window at exactly the live column's size, so the
# two images line up one-to-one and the sidebar can simply be pasted over the window's
# left edge. It must NOT be resized — that would stretch the column across the window.
SIDEBAR_WIDTH_PX = 450


def compose(input_dir: str, output_dir: str) -> int:
    os.makedirs(output_dir, exist_ok=True)
    written = 0

    for filename in sorted(os.listdir(input_dir)):
        if not filename.startswith("raw-") or not filename.endswith("-window.png"):
            continue

        # "raw-01-today-dashboard-window.png" -> "01-today-dashboard"
        name = filename[len("raw-"): -len("-window.png")]
        window_path = os.path.join(input_dir, filename)
        sidebar_path = os.path.join(input_dir, f"raw-{name}-sidebar.png")

        window = Image.open(window_path).convert("RGBA")
        if not os.path.exists(sidebar_path):
            window.convert("RGB").save(os.path.join(output_dir, f"{name}.png"))
            written += 1
            continue

        sidebar = Image.open(sidebar_path).convert("RGBA")

        # The sidebar list is drawn over a translucent material, and a material with no
        # backdrop behind it rasterises as fully transparent. Flatten it onto the window
        # background so the column is opaque and can be pasted straight over the window.
        flat = Image.new("RGBA", sidebar.size, (255, 255, 255, 255))
        flat.alpha_composite(sidebar)
        sidebar = flat

        # The sidebar column occupies the left edge of the window, at 1:1 scale.
        column = sidebar.crop((0, 0, min(SIDEBAR_WIDTH_PX, sidebar.width), window.height))
        if column.size != (SIDEBAR_WIDTH_PX, window.height):
            padded = Image.new("RGBA", (SIDEBAR_WIDTH_PX, window.height), (0, 0, 0, 0))
            padded.paste(column, (0, 0))
            column = padded

        window.paste(column, (0, 0), column)
        window.convert("RGB").save(os.path.join(output_dir, f"{name}.png"))
        written += 1
        print(f"composed {name}.png")

    # The Settings and Free Library captures are standalone views — they are already
    # complete, so they are copied across untouched. Anything they drew as translucent
    # (a material with no backdrop) is flattened onto the window background, or it would
    # appear as a black block in the published image.
    for filename in sorted(os.listdir(input_dir)):
        if filename.startswith("raw-") or not filename.endswith(".png"):
            continue
        name = filename[: -len(".png")]
        target = os.path.join(output_dir, filename)
        if os.path.exists(target):
            continue
        image = Image.open(os.path.join(input_dir, filename))
        if image.mode in ("RGBA", "LA"):
            flat = Image.new("RGBA", image.size, (255, 255, 255, 255))
            flat.alpha_composite(image.convert("RGBA"))
            image = flat
        image.convert("RGB").save(target)
        written += 1
        print(f"copied {filename}")

    return written


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(__doc__.strip())
        sys.exit(1)
    count = compose(sys.argv[1], sys.argv[2])
    print(f"composed {count} screenshot(s)")
