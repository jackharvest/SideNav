#!/bin/bash
# Builds SideNav.app and packages it into a distributable DMG with a custom
# background and a drag-to-Applications layout.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(plutil -extract CFBundleShortVersionString raw Info.plist)"
DMG_NAME="SideNav-${VERSION}.dmg"

./build.sh

rm -f "$DMG_NAME"

# dmgbuild (pure Python, writes .DS_Store directly) instead of create-dmg/Finder
# AppleScript automation — Finder on this macOS version silently drops "background
# picture" assignments to icon view options with no error.
python3 -m dmgbuild \
  -s scripts/dmg_settings.py \
  -D app=SideNav.app \
  -D background=scripts/dmg_background.png \
  -D icon=Resources/AppIcon.icns \
  "SideNav" "$DMG_NAME"

MOUNT="$(mktemp -d)"
trap 'hdiutil detach "$MOUNT" -quiet || true; rmdir "$MOUNT"' EXIT
hdiutil attach "$DMG_NAME" -readonly -nobrowse -noautoopen -mountpoint "$MOUNT" -quiet
codesign --verify --deep --strict "$MOUNT/SideNav.app"

echo "Built $DMG_NAME"
