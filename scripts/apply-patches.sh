#!/usr/bin/env bash
# Applies apps/<app>/patches/*.patch to build/<app>, in file name order.
# Usage: scripts/apply-patches.sh <app>      (no patch files means nothing to do)
set -euo pipefail

app="${1:?app name}"
root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/build/$app"

[ -d "$src/.git" ] || { echo "build/$app missing, run scripts/fetch-upstream.sh $app first" >&2; exit 1; }

shopt -s nullglob
patches=("$root/apps/$app/patches/"*.patch)
[ ${#patches[@]} -gt 0 ] || { echo "no patches for $app"; exit 0; }

for p in "${patches[@]}"; do
  git -C "$src" apply --check "$p"   # fails loudly if upstream no longer matches
  git -C "$src" apply "$p"
  echo "applied $(basename "$p")"
done
