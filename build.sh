#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

APP="SideNav.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

MIN_OS="$(plutil -extract LSMinimumSystemVersion raw Info.plist)"
SLICES="$(mktemp -d)"
trap 'rm -rf "$SLICES"' EXIT
for ARCH in arm64 x86_64; do
  swiftc main.swift -target "$ARCH-apple-macos$MIN_OS" -o "$SLICES/$ARCH"
done
lipo -create "$SLICES/arm64" "$SLICES/x86_64" -output "$APP/Contents/MacOS/SideNav"

# Sign last: without a sealed bundle, a downloaded copy is reported as "damaged".
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"

echo "Built $APP"
