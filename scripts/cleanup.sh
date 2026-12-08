#!/usr/bin/env bash
# Removes build leftovers: build/ (app copy, zips, iconset, appcast staging), downloaded emoji data, temp GIFs, .DS_Store.
# Also removes .build (the Swift cache, a few hundred MB) unless KEEP_CACHE=1.
cd "$(dirname "$0")/.."
rm -rf build Resources/emoji.json Resources/shortcodes.json .swiftpm "${TMPDIR:-/tmp}/quickmoji"
[ "${KEEP_CACHE:-0}" = "1" ] || rm -rf .build
find . -name .DS_Store -not -path './.git/*' -delete 2>/dev/null || true
echo "Cleaned build files."
