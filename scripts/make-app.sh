#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="MacSuite"
PRODUCT_NAME="MacSuiteApp"
APP="dist/${APP_NAME}.app"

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

# Yerel kullanım için ad-hoc imza (Gatekeeper uyarısı çıkarmaz, sadece bütünlük sağlar)
codesign --force --sign - "$APP" >/dev/null 2>&1 || true

echo "✔ Hazır: $APP"
echo "  Açmak için: open \"$APP\""
