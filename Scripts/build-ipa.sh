#!/usr/bin/env bash
#
# Genera un .ipa de CalorieTrack. Requiere macOS + Xcode 15+ y XcodeGen.
#
#   ./Scripts/build-ipa.sh                 -> .ipa SIN firmar (build/CalorieTrack-unsigned.ipa)
#   ./Scripts/build-ipa.sh --signed TEAMID -> .ipa firmado con tu cuenta de desarrollador
#
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
BUILD="$ROOT/build"
ARCHIVE="$BUILD/CalorieTrack.xcarchive"

SIGNED=false
TEAM_ID=""
METHOD="development"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --signed) SIGNED=true; TEAM_ID="${2:-}"; shift 2 ;;
    --method) METHOD="${2:-development}"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 1 ;;
  esac
done

if [[ "$SIGNED" == true && -z "$TEAM_ID" ]]; then
  echo "Falta el Team ID: ./Scripts/build-ipa.sh --signed ABCDE12345" >&2
  exit 1
fi

command -v xcodebuild >/dev/null || { echo "Necesitas Xcode instalado." >&2; exit 1; }
command -v xcodegen  >/dev/null || { echo "Necesitas XcodeGen: brew install xcodegen" >&2; exit 1; }

echo "==> Generando CalorieTrack.xcodeproj"
xcodegen generate

rm -rf "$BUILD"
mkdir -p "$BUILD"

if [[ "$SIGNED" == true ]]; then
  echo "==> Archivando (firmado, team $TEAM_ID)"
  xcodebuild archive \
    -project CalorieTrack.xcodeproj \
    -scheme CalorieTrack \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" \
    -allowProvisioningUpdates \
    DEVELOPMENT_TEAM="$TEAM_ID"

  cat > "$BUILD/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>$METHOD</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
  <key>stripSwiftSymbols</key><true/>
  <key>compileBitcode</key><false/>
</dict>
</plist>
PLIST

  echo "==> Exportando .ipa"
  xcodebuild -exportArchive \
    -archivePath "$ARCHIVE" \
    -exportOptionsPlist "$BUILD/ExportOptions.plist" \
    -exportPath "$BUILD/export" \
    -allowProvisioningUpdates

  echo "Listo: $(ls "$BUILD/export"/*.ipa)"
else
  echo "==> Archivando (sin firmar)"
  xcodebuild archive \
    -project CalorieTrack.xcodeproj \
    -scheme CalorieTrack \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGN_ENTITLEMENTS="" \
    DEVELOPMENT_TEAM=""

  APP="$ARCHIVE/Products/Applications/CalorieTrack.app"
  [[ -d "$APP" ]] || { echo "No se encontró $APP" >&2; exit 1; }

  echo "==> Empaquetando Payload/"
  rm -rf "$BUILD/Payload"
  mkdir -p "$BUILD/Payload"
  cp -R "$APP" "$BUILD/Payload/"
  (cd "$BUILD" && zip -qry CalorieTrack-unsigned.ipa Payload)

  echo "Listo: $BUILD/CalorieTrack-unsigned.ipa (sin firmar; instálalo con Sideloadly/AltStore)"
fi
