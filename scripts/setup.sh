#!/usr/bin/env bash
# One command: tools, Sparkle key, build + sign, repo, Pages, release + appcast.
set -euo pipefail
cd "$(dirname "$0")/.."
NAME="${1:-quickmoji}"
xcode-select -p >/dev/null 2>&1 || { xcode-select --install; echo "Finish the Xcode tools install, then re-run."; exit 1; }
command -v gh >/dev/null || { command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh"; exit 1; }; brew install gh; }
gh auth status >/dev/null 2>&1 || gh auth login
./scripts/sparkle_keys.sh "$NAME"
./scripts/build_app.sh
./scripts/publish.sh "$NAME"
./scripts/release.sh "$NAME"
echo "Done. Open build/Quickmoji.app and grant Accessibility + Input Monitoring."
