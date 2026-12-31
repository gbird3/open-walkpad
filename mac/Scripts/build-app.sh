#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="${1:-release}"
cd "$ROOT"

swift build -c "$CONFIG"
BIN="$ROOT/.build/$CONFIG/OpenWalkpad"
if [[ ! -x "$BIN" ]]; then
  BIN="$(swift build -c "$CONFIG" --show-bin-path)/OpenWalkpad"
fi

APP="$ROOT/.build/Open Walkpad.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/OpenWalkpad"
cp "$ROOT/App/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/"*.svg "$APP/Contents/Resources/"
printf 'APPL????' > "$APP/Contents/PkgInfo"

# Unsigned/ad-hoc only. No Apple Developer identity is used.
codesign --force --sign - "$APP" >/dev/null

echo "$APP"
"$ROOT/Scripts/build-dmg.sh"
