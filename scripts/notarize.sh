#!/bin/bash
# Developer ID imzalı DMG'yi Apple notarization servisine gönderir.
# Ön koşullar:
#   1) Keychain'de "Developer ID Application" sertifikası
#   2) xcrun notarytool store-credentials <profil> --apple-id ... --team-id ... --password ...
# Kullanım:
#   MACSUITE_SIGN_IDENTITY="Developer ID Application: Ad Soyad (TEAMID)" \
#   MACSUITE_NOTARY_PROFILE="macsuite-notary" ./scripts/notarize.sh
set -euo pipefail
cd "$(dirname "$0")/.."

IDENTITY="${MACSUITE_SIGN_IDENTITY:--}"
PROFILE="${MACSUITE_NOTARY_PROFILE:-}"

if [ "$IDENTITY" = "-" ]; then
  echo "Hata: Developer ID gerekli. MACSUITE_SIGN_IDENTITY='Developer ID Application: …' ayarla."
  exit 1
fi
if [ -z "$PROFILE" ]; then
  echo "Hata: MACSUITE_NOTARY_PROFILE gerekli (xcrun notarytool store-credentials ile oluşturulur)."
  exit 1
fi
if ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
  echo "Hata: '$PROFILE' notary profili bulunamadı veya kimlik bilgileri geçersiz."
  exit 1
fi

./scripts/make-dmg.sh
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" dist/MacSuite.app/Contents/Info.plist)
DMG="dist/MacSuite-${VERSION}.dmg"

echo "→ Notarization'a gönderiliyor: $DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
echo "→ DMG'ye staple uygulanıyor…"
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"
echo "→ Gatekeeper değerlendirmesi:"
spctl -a -vv -t install "$DMG" || true
echo "✔ Notarization tamamlandı: $DMG"
