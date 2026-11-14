#!/bin/bash
set -e

APP="/Applications/Paste Hist.app"

echo "→ Building…"
cd "$(dirname "$0")"
swift build -c release

echo "→ Installing…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/PasteIt "$APP/Contents/MacOS/PasteIt"
cp Sources/PasteIt/Info.plist "$APP/Contents/Info.plist"
cp Sources/PasteIt/Assets/PasteHist.icns "$APP/Contents/Resources/PasteHist.icns" 2>/dev/null || true

echo "→ Signing…"
codesign --force --deep --sign "PasteIt Dev" "$APP"

echo "→ Relaunching…"
pkill -x PasteIt 2>/dev/null || true
sleep 0.4
open "$APP"

echo "✓ Done"
