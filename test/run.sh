#!/usr/bin/env bash
# Build the site, then assert on the generated output.
# CLEAN=1 also discards the image-derivative cache (slow; proves a
# from-scratch build still works).
set -uo pipefail
cd "$(dirname "$0")/.."

echo "== building${CLEAN:+ (clean, no cache)}"
rm -rf public
[ -n "${CLEAN:-}" ] && rm -rf resources/_gen
if ! hugo --gc --minify --panicOnWarning; then
  echo "BUILD FAILED"; exit 1
fi

source test/lib.sh
for f in test/checks/*.sh; do
  echo "== ${f##*/}"
  source "$f"
done

echo
[ "$FAILED" -eq 0 ] && echo "ALL PASS" || echo "FAILURES"
exit "$FAILED"
