#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

./scripts/make-app.sh
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" dist/MacSuite.app/Contents/Info.plist)
STAGE="dist/dmg-staging"
DMG="dist/MacSuite-${VERSION}.dmg"

rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "dist/MacSuite.app" "$STAGE/MacSuite.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "MacSuite ${VERSION}" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

echo "✔ DMG hazır: $DMG"
echo "  Açmak için: open \"$DMG\""
