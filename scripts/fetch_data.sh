#!/usr/bin/env bash
# Downloads emojibase keyword + shortcode data (names, tags, skin tones) that the app bundles.
set -euo pipefail
cd "$(dirname "$0")/.."
B=https://cdn.jsdelivr.net/npm/emojibase-data@latest/en
curl -fsSL "$B/data.json" -o Resources/emoji.json
curl -fsSL "$B/shortcodes/github.json" -o Resources/shortcodes.json
echo "Emoji keyword data downloaded."
