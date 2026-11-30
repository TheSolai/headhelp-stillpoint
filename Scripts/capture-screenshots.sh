#!/bin/bash
# Regenerate Stillpoint's showcase screenshots from the real app.
#
# Every image in the README, the showcase site and the promo video is produced from the
# actual running app, so the marketing never drifts from the product. The app renders each
# of its tabs offscreen and quits.
#
# The capture runs against a throwaway data directory seeded with invented demo content, so
# no real journal, mood history or book can ever reach a published image.
#
# Usage:
#   ./Scripts/capture-screenshots.sh [output-directory]
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="${1:-$PROJECT_DIR/screenshots}"
APP_NAME="Stillpoint"
DEMO_DATA_DIR="${TMPDIR:-/tmp}/stillpoint-showcase-data"

echo "==> Building Stillpoint (release)"
"$PROJECT_DIR/Scripts/build-app.sh"

APP_BIN="$PROJECT_DIR/build/$APP_NAME.app/Contents/MacOS/$APP_NAME"
if [ ! -x "$APP_BIN" ]; then
    echo "error: $APP_BIN not found or not executable" >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

# A clean, throwaway vault for the capture. Never the user's real one.
rm -rf "$DEMO_DATA_DIR"
mkdir -p "$DEMO_DATA_DIR"

echo "==> Capturing screenshots into $OUTPUT_DIR"
STILLPOINT_DATA_DIR="$DEMO_DATA_DIR" \
  "$APP_BIN" --capture-screenshots "$OUTPUT_DIR" --seed-demo-data

echo "==> Done. Screenshots:"
ls -1 "$OUTPUT_DIR"
