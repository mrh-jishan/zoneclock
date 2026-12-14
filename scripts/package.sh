#!/bin/bash
# Usage: scripts/package.sh path/to/ZoneClock.app VERSION
# Produces dist/ZoneClock-VERSION.dmg and dist/ZoneClock-VERSION.zip
set -euo pipefail
APP="$1"; VERSION="$2"
rm -rf dist && mkdir -p dist/dmg
codesign --verify --deep --strict "$APP"
ditto -c -k --keepParent "$APP" "dist/ZoneClock-$VERSION.zip"
cp -R "$APP" dist/dmg/
ln -s /Applications dist/dmg/Applications
hdiutil create -volname "ZoneClock" -srcfolder dist/dmg -ov -format UDZO "dist/ZoneClock-$VERSION.dmg"
rm -rf dist/dmg
ls -lh dist
