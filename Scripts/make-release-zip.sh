#!/bin/bash
# Build the Stillpoint release archive — the file buyers receive.
#
# The archive contains three things:
#   1. Stillpoint.app   — the built app, ad-hoc signed so it runs on your Mac
#   2. the full source  — so you can read it, change it, or build it yourself
#   3. START-HERE.md    — how to run the app, and how to open it the first time
#
# The app is not notarised, so Gatekeeper quarantines the first launch. START-HERE.md
# explains the two-second right-click → Open workaround.
#
# Usage:  ./Scripts/make-release-zip.sh [output-directory]
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="${1:-$PROJECT_DIR/build}"
VERSION="1.0.0"
APP_NAME="Stillpoint"
STAGE="$OUTPUT_DIR/stage-$APP_NAME-$VERSION"
ARCHIVE="$OUTPUT_DIR/$APP_NAME-$VERSION.zip"

echo "==> Building $APP_NAME $VERSION"
"$PROJECT_DIR/Scripts/build-app.sh"

echo "==> Staging the release"
rm -rf "$STAGE"
mkdir -p "$STAGE/$APP_NAME-$VERSION"

cp -R "$PROJECT_DIR/build/$APP_NAME.app" "$STAGE/$APP_NAME-$VERSION/$APP_NAME.app"

# The source, exactly as it is published on GitHub.
for item in Sources Tests Scripts Resources Package.swift README.md LICENSE docs; do
    cp -R "$PROJECT_DIR/$item" "$STAGE/$APP_NAME-$VERSION/$item"
done
rm -rf "$STAGE/$APP_NAME-$VERSION/docs/stillpoint-promo-poster.png"

cat > "$STAGE/$APP_NAME-$VERSION/START-HERE.md" <<'GUIDE'
# Stillpoint 1.0.0

A private mental-health workbook studio that runs entirely on your Mac.

## Run it now

1. Unzip this archive.
2. Open the `Stillpoint` folder.
3. **Right-click** `Stillpoint.app` → **Open** → **Open**.

That extra right-click is macOS Gatekeeper, not a problem with the app: the build is
ad-hoc signed rather than notarised, so the first launch needs a human to confirm it.
After that it opens normally every time.

The app needs **macOS 26 or later** on **Apple Silicon**, and Apple Intelligence turned
on (System Settings → Apple Intelligence & Siri) for the companion.

## Build it yourself

The whole source is in this archive. You need Xcode 27 and Swift 6.2.

```bash
cd Stillpoint-1.0.0
swift test                 # 13 tests
./Scripts/build-app.sh     # builds build/Stillpoint.app
open build/Stillpoint.app
```

## What's inside

| | |
|---|---|
| `Stillpoint.app` | The built app. |
| `Sources/` | The app and its engine. |
| `Resources/FreeLibrary/` | Four public-domain books (CC0) that ship with the app. |
| `docs/GUIDE.md` | The full user guide. |
| `README.md` | The project overview, privacy details, and build instructions. |
| `Scripts/` | Build, screenshot, and video generation scripts. |

## Your data

Everything you write stays on your Mac, encrypted with a passphrase you choose. There is
no account, no sync, and no telemetry. The only network request the app ever makes is
the optional MiniMax cloud mode, which is off by default and needs your own key.

## Please note

Stillpoint is a self-reflection and psychoeducation tool. It is **not a medical device**,
it does not diagnose, and it does not replace care from a qualified clinician. If you are
in crisis, please contact your local emergency number or a crisis line.

## License

MIT — see `LICENSE`. Copyright © 2026 Annemarie Lee.

Questions: amrree@icloud.com
GUIDE

echo "==> Writing $ARCHIVE"
rm -f "$ARCHIVE"
(cd "$STAGE" && zip -q -r -X "$ARCHIVE" "$APP_NAME-$VERSION")
rm -rf "$STAGE"

echo "==> Built $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"
