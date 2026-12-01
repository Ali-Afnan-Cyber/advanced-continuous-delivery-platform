#!/usr/bin/env bash
# Fetches one upstream app at its pinned commit into build/<app>.
# Usage: scripts/fetch-upstream.sh <saleor-api|saleor-dashboard|saleor-storefront>
# build/ is git-ignored. Upstream source is never copied into this repo.
set -euo pipefail

app="${1:?app name: saleor-api | saleor-dashboard | saleor-storefront}"

# One commit per app. A tag can be moved upstream, a commit cannot.
case "$app" in
  saleor-api)        repo="https://github.com/saleor/saleor.git";            sha="28a1227b9a2db153c22ed6165b0987d0c96f80f8" ;; # 3.23.41
  saleor-dashboard)  repo="https://github.com/saleor/saleor-dashboard.git";  sha="bc75e988da0fa4fbc3d47378a888d859d070746f" ;; # 3.23.39
  saleor-storefront) repo="https://github.com/saleor/storefront.git";        sha="05641e1fa8b87a6ba0a403d2d323164872422fa5" ;; # no release tags
  *) echo "unknown app: $app" >&2; exit 1 ;;
esac

dest="$(cd "$(dirname "$0")/.." && pwd)/build/$app"

# Start clean every time, so a leftover patch or file can never leak into a build.
rm -rf "$dest"
mkdir -p "$dest"
git -C "$dest" init -q
git -C "$dest" remote add origin "$repo"
git -C "$dest" fetch -q --depth 1 origin "$sha"
git -C "$dest" -c advice.detachedHead=false checkout -q FETCH_HEAD

# Trust but check: the checked out commit must be the pinned one.
[ "$(git -C "$dest" rev-parse HEAD)" = "$sha" ] || { echo "wrong commit for $app" >&2; exit 1; }
echo "fetched $app at $sha into build/$app"