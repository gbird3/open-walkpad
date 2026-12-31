#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/.build/Open Walkpad.app"
DMG="$ROOT/.build/Open-Walkpad.dmg"
STAGE="$ROOT/.build/dmg-stage"
TMP="$ROOT/.build/Open-Walkpad-rw.dmg"
VOLNAME="Open Walkpad"

if [[ ! -d "$APP" ]]; then
  echo "Build the app first: ./Scripts/build-app.sh" >&2
  exit 1
fi

python3 "$ROOT/Scripts/make-dmg-background.py"
BACKGROUND="$ROOT/.build/dmg-background.png"

rm -rf "$STAGE" "$TMP" "$DMG"
mkdir -p "$STAGE/.background"
cp -R "$APP" "$STAGE/Open Walkpad.app"
ln -s /Applications "$STAGE/Applications"
cp "$BACKGROUND" "$STAGE/.background/background.png"

# A leftover mount keeps the volume name, so Finder would style the old disk.
hdiutil info | awk '/\/Volumes\/Open Walkpad/ { print $1 }' | while read -r leftover; do
  hdiutil detach "$leftover" -quiet || hdiutil detach "$leftover" -force -quiet || true
done

hdiutil create -volname "$VOLNAME" -srcfolder "$STAGE" -ov -format UDRW "$TMP" >/dev/null
ATTACH_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$TMP")"
DEVICE="$(printf '%s\n' "$ATTACH_OUT" | awk 'END { print $1 }')"
MOUNT="$(printf '%s\n' "$ATTACH_OUT" | awk '/\/Volumes\// { print substr($0, index($0, "/Volumes/")) }' | tail -1)"
MOUNTED_NAME="$(basename "$MOUNT")"

cleanup() {
  hdiutil detach "$DEVICE" -quiet || hdiutil detach "$DEVICE" -force -quiet || true
}
trap cleanup EXIT

# Finder writes the window layout into the read-write image.
osascript <<EOF
tell application "Finder"
  tell disk "$MOUNTED_NAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {180, 140, 840, 540}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 96
    set background picture of viewOptions to file ".background:background.png"
    set position of item "Open Walkpad.app" of container window to {160, 220}
    set position of item "Applications" of container window to {500, 220}
    close
    open
    update without registering applications
    delay 1
    close
  end tell
end tell
EOF

sync
if [[ ! -f "$MOUNT/.DS_Store" ]]; then
  echo "Finder did not save the disk image layout" >&2
  exit 1
fi
hdiutil detach "$DEVICE" -quiet
trap - EXIT
hdiutil convert "$TMP" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
rm -f "$TMP"
rm -rf "$STAGE"
echo "$DMG"
