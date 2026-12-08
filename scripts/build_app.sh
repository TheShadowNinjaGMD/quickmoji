#!/usr/bin/env bash
# Builds build/Quickmoji.app (com.anay.patro.quickmoji). Signing identity is discovered automatically:
# SIGN_ID env > Developer ID Application > Apple Development > ad-hoc. Set NOTARY_PROFILE to also notarize.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/clean_obsolete.sh
swift build -c release
APP=build/Quickmoji.app; rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Quickmoji "$APP/Contents/MacOS/"; cp Resources/Info.plist "$APP/Contents/"
./scripts/fetch_data.sh 2>/dev/null || echo "Using built-in emoji names (could not download keyword data)"
for f in emoji shortcodes; do [ -f "Resources/$f.json" ] && cp "Resources/$f.json" "$APP/Contents/Resources/" || true; done
mkdir -p "$APP/Contents/Frameworks"
FW=$(find .build -name Sparkle.framework -type d -not -path '*xcframework*' | head -1 || true)
[ -n "$FW" ] || FW=$(find .build -path '*Sparkle.xcframework/macos*' -name Sparkle.framework -type d | head -1)
cp -R "$FW" "$APP/Contents/Frameworks/"
install_name_tool -add_rpath @executable_path/../Frameworks "$APP/Contents/MacOS/Quickmoji" 2>/dev/null || true
SET=build/AppIcon.iconset; mkdir -p "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/icon.png --out "$SET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) Resources/icon.png --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$APP/Contents/Resources/AppIcon.icns"

find_id() { security find-identity -v -p codesigning | grep "$1" | head -1 | sed -E 's/.*"(.*)".*/\1/' || true; }
ID="${SIGN_ID:-$(find_id 'Developer ID Application')}"
[ -n "$ID" ] || ID="$(find_id 'Apple Development')"
if [ -n "$ID" ]; then
  echo "Signing with: $ID"; codesign --force --deep --options runtime --timestamp --sign "$ID" "$APP/Contents/Frameworks/Sparkle.framework"
  codesign --force --options runtime --timestamp --sign "$ID" "$APP"
  if [ -n "${NOTARY_PROFILE:-}" ] && [[ "$ID" == Developer\ ID* ]]; then
    ditto -c -k --keepParent "$APP" build/notarize.zip
    xcrun notarytool submit build/notarize.zip --keychain-profile "$NOTARY_PROFILE" --wait && xcrun stapler staple "$APP"
  fi
else echo "No developer identity found, ad-hoc signing"; codesign --force --deep --sign - "$APP"; fi
codesign --verify --verbose "$APP" || true
ditto -c -k --keepParent "$APP" build/Quickmoji.zip
echo "Built $APP"
