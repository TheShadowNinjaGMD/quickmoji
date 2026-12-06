#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d .git ] || git init -b main
git add -A
git diff --cached --quiet || git commit -m "Initial commit: Quickmoji app and website"
