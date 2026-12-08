#!/usr/bin/env bash
# Publishes the current build: appcast on GitHub Pages (Sparkle reads it) + a GitHub release with the signed zip.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO="${1:-quickmoji}"; OWNER=$(gh api user -q .login)
VER=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist); TAG="v$VER"
rm -rf build/updates; mkdir -p build/updates; cp build/Quickmoji.zip "build/updates/Quickmoji-$VER.zip"
BIN=$(find .build/artifacts -type d -name bin -path '*parkle*' | head -1)
"$BIN/generate_appcast" build/updates --download-url-prefix "https://github.com/$OWNER/$REPO/releases/download/$TAG/"
cp build/updates/appcast.xml docs/appcast.xml
git add -A; git commit -m "Release $VER" || true; git push
gh release create "$TAG" "build/updates/Quickmoji-$VER.zip" --repo "$OWNER/$REPO" --title "Quickmoji $VER" --generate-notes \
  || gh release upload "$TAG" "build/updates/Quickmoji-$VER.zip" --repo "$OWNER/$REPO" --clobber
echo "Released $TAG. Installed copies will see the update via Sparkle."
