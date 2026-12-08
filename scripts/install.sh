#!/usr/bin/env bash
# Copies build/Quickmoji.app into /Applications, replacing any old copy (the running app is quit first).
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/Quickmoji.app; DEST=/Applications/Quickmoji.app
[ -d "$APP" ] || { echo "Nothing to install: run scripts/build_app.sh first."; exit 1; }
pkill -x Quickmoji 2>/dev/null || true; sleep 1
rm -rf "$DEST" 2>/dev/null || sudo rm -rf "$DEST"
ditto "$APP" "$DEST" 2>/dev/null || sudo ditto "$APP" "$DEST"
codesign --verify --deep "$DEST" && echo "Installed $DEST"
