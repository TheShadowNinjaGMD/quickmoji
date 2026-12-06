#!/usr/bin/env bash
# Creates (or reuses) your Sparkle update-signing key in the login Keychain and writes the public key + feed URL into Info.plist.
set -euo pipefail
cd "$(dirname "$0")/.."
swift package resolve
BIN=$(find .build/artifacts -type d -name bin -path '*parkle*' | head -1)
"$BIN/generate_keys" >/dev/null 2>&1 || true
KEY=$("$BIN/generate_keys" -p)
OWNER=$(gh api user -q .login | tr '[:upper:]' '[:lower:]')
P=/usr/libexec/PlistBuddy
$P -c "Set :SUPublicEDKey $KEY" Resources/Info.plist
$P -c "Set :SUFeedURL https://$OWNER.github.io/${1:-quickmoji}/appcast.xml" Resources/Info.plist
echo "Sparkle key set. Back it up with: $BIN/generate_keys -x sparkle_private_key"
