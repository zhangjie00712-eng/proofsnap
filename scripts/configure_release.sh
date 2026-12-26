#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: bash scripts/configure_release.sh <github_username> <support_email>"
  echo "Example: bash scripts/configure_release.sh zhangjie-dev support@proofsnap.app"
  exit 1
fi

GH_USER="$1"
EMAIL="$2"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

python3 - "$GH_USER" "$EMAIL" << 'PY'
import pathlib, sys
gh_user, email = sys.argv[1], sys.argv[2]

targets = [
    (pathlib.Path("ProofSnapApp/App/DesignSystem.swift"), "YOUR_GITHUB_USERNAME", gh_user),
    (pathlib.Path("docs/privacy.html"), "support@yourdomain.com", email),
    (pathlib.Path("docs/support.html"), "support@yourdomain.com", email),
    (pathlib.Path("AppStore/PRIVACY_POLICY.md"), "support@yourdomain.com", email),
]
for path, old, new in targets:
    txt = path.read_text(encoding="utf-8")
    if old in txt:
        path.write_text(txt.replace(old, new), encoding="utf-8")
        print(f"Updated {path}: {old} -> {new}")
    else:
        print(f"Skipped {path}: '{old}' not found (already configured?)")
PY

echo "=== Running full verification ==="
bash "$ROOT/scripts/verify_all.sh"

echo ""
echo "=== Next: Push to GitHub to activate FREE HTTPS Privacy & Support URLs ==="
echo "  git remote add origin https://github.com/$GH_USER/proofsnap.git"
echo "  git push -u origin main"
echo "  -> GitHub Repo Settings -> Pages -> Source: main /docs"
echo "  -> Live URL: https://$GH_USER.github.io/proofsnap/"
