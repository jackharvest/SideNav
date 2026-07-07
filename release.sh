#!/bin/bash
# Builds SideNav.app and packages it into a distributable DMG with a custom
# background and a drag-to-Applications layout.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(plutil -extract CFBundleShortVersionString raw Info.plist)"
DMG_NAME="SideNav-${VERSION}.dmg"

./build.sh

rm -rf dmg-staging "$DMG_NAME"
mkdir dmg-staging
cp -R SideNav.app dmg-staging/

create-dmg \
  --volname "SideNav" \
  --volicon "Resources/AppIcon.icns" \
  --background "scripts/dmg_background.png" \
  --window-size 660 400 \
  --icon-size 128 \
  --icon "SideNav.app" 180 210 \
  --app-drop-link 480 210 \
  --hide-extension "SideNav.app" \
  "$DMG_NAME" \
  "dmg-staging"

rm -rf dmg-staging
echo "Built $DMG_NAME"
