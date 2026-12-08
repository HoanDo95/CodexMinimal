#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR"

MODE="${1:-check}"

case "$MODE" in
  check|--check|--tag) ;;
  *)
    echo "Usage: bash release.sh [--check|--tag]" >&2
    exit 1
    ;;
esac

VERSION="$(tr -d '[:space:]' < VERSION)"

./check-codexminimal.sh

python3 scripts/sync_versions.py --check

if ! grep -qE "^## \[?${VERSION}\]?([[:space:]]|$)" CHANGELOG.md; then
  echo "❌ CHANGELOG.md has no entry for version ${VERSION}" >&2
  exit 1
fi

echo
echo "Release checks passed for v${VERSION}."

if [[ "$MODE" == "--tag" ]]; then
  if git rev-parse "v${VERSION}" >/dev/null 2>&1; then
    echo "❌ Tag v${VERSION} already exists" >&2
    exit 1
  fi
  git tag -a "v${VERSION}" -m "CodexMinimal v${VERSION}"
  echo "Created tag v${VERSION}. Push it with: git push origin v${VERSION}"
fi

echo "Repository ready for release."
