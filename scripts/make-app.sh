#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="MacSuite"
PRODUCT_NAME="MacSuiteApp"
APP="dist/${APP_NAME}.app"
SIGN_IDENTITY="${MACSUITE_SIGN_IDENTITY:--}"

echo "→ Release derleniyor…"
swift build -c release --product "$PRODUCT_NAME"

echo "→ Uygulama paketi oluşturuluyor…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/${PRODUCT_NAME}" "$APP/Contents/MacOS/${APP_NAME}"
cp "Support/Info.plist" "$APP/Contents/Info.plist"
if [ -f "Support/AppIcon.icns" ]; then
  cp "Support/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

if [ "$SIGN_IDENTITY" = "-" ]; then
  # Yerel kullanım için ad-hoc imza (bütünlük sağlar; notarization için Developer ID gerekir)
  codesign --force --sign - "$APP" >/dev/null 2>&1 || true
  echo "→ Ad-hoc imza (Developer ID için: MACSUITE_SIGN_IDENTITY='Developer ID Application: …' ./scripts/make-app.sh)"
else
  echo "→ Developer ID imzası: $SIGN_IDENTITY (hardened runtime + timestamp)"
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
  if [ -f "Support/MacSuite.entitlements" ]; then
    codesign --force --options runtime --timestamp --entitlements "Support/MacSuite.entitlements" --sign "$SIGN_IDENTITY" "$APP"
  fi
  codesign --verify --deep --strict --verbose=2 "$APP"
fi

echo "✔ Hazır: $APP"
echo "  Açmak için: open \"$APP\""
