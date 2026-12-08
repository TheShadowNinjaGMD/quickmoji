#!/usr/bin/env bash
# usage: scripts/publish.sh [repo-name]   (needs: gh auth login)
set -euo pipefail
cd "$(dirname "$0")/.."
NAME="${1:-quickmoji}"
gh auth status >/dev/null
OWNER=$(gh api user -q .login)
sed -i '' "s|href=\"#source\">View source|href=\"https://github.com/$OWNER/$NAME\">View source|g" docs/index.html
./scripts/init_repo.sh
if gh repo view "$OWNER/$NAME" >/dev/null 2>&1; then git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$OWNER/$NAME.git"; git push -u origin main || { git pull --no-rebase --allow-unrelated-histories -X ours --no-edit origin main && git push -u origin main; }
else gh repo create "$OWNER/$NAME" --public --source=. --remote=origin --push --description "Free, open-source emoji autocomplete for macOS"; fi
gh api -X POST "repos/$OWNER/$NAME/pages" -f 'source[branch]=main' -f 'source[path]=/docs' >/dev/null 2>&1 \
  || gh api -X PUT "repos/$OWNER/$NAME/pages" -f 'source[branch]=main' -f 'source[path]=/docs' >/dev/null
echo "Site (live in a minute or two): https://$OWNER.github.io/$NAME/"
