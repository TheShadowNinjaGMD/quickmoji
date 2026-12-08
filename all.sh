#!/usr/bin/env bash
# Runs everything: tools -> Sparkle key -> build + sign -> install to /Applications -> git -> Pages -> release -> clean up -> launch.
# usage: ./all.sh [repo-name]      env: SIGN_ID, NOTARY_PROFILE, SKIP_RELEASE=1, KEEP_CACHE=1 (keep .build for faster rebuilds)
set -euo pipefail
cd "$(dirname "$0")"
NAME="${1:-quickmoji}"
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
./scripts/clean_obsolete.sh

step "1/9 Checking tools"
xcode-select -p >/dev/null 2>&1 || { xcode-select --install; echo "Finish the Xcode tools install, then re-run ./all.sh"; exit 1; }
command -v swift >/dev/null || { echo "swift not found. Install Xcode and run it once."; exit 1; }
if ! command -v gh >/dev/null; then
  command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh"; exit 1; }
  brew install gh
fi
gh auth status >/dev/null 2>&1 || gh auth login

step "2/9 Sparkle update key"
./scripts/sparkle_keys.sh "$NAME"

step "3/9 Build and sign"
./scripts/build_app.sh

step "4/9 Install to /Applications"
./scripts/install.sh

step "5/9 Git repository"
./scripts/init_repo.sh

step "6/9 Push and enable GitHub Pages"
./scripts/publish.sh "$NAME"

if [ "${SKIP_RELEASE:-0}" = "1" ]; then step "7/9 Release skipped (SKIP_RELEASE=1)"
else step "7/9 Release and appcast"; ./scripts/release.sh "$NAME"; fi

OWNER=$(gh api user -q .login)

step "8/9 Cleaning up"
./scripts/cleanup.sh

step "9/9 Launch"
open /Applications/Quickmoji.app || true
echo "App:  /Applications/Quickmoji.app  (grant Accessibility + Input Monitoring in the welcome window)"
echo "Site: https://$OWNER.github.io/$NAME/"
echo "Repo: https://github.com/$OWNER/$NAME"
