#!/usr/bin/env bash
# Restores demo images into the shared media volume. Safe to re-run.
# Usage: scripts/restore-demo-media.sh [namespace]
set -euo pipefail
ns="${1:-saleor-dev}"

sql="SELECT image FROM product_productmedia WHERE image <> ''
UNION SELECT background_image FROM product_category WHERE background_image <> ''
UNION SELECT background_image FROM product_collection WHERE background_image <> ''"

kubectl -n "$ns" exec saleor-postgres-0 -- sh -c \
  'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -At -c "$0"' "$sql" \
| kubectl -n "$ns" exec -i deploy/saleor-api -- sh -c '
  n=0; miss=0
  while read -r p; do
    [ -n "$p" ] || continue
    base=$(basename "$p")
    src=$(find /app/saleor/static/placeholders -name "$base" -print -quit 2>/dev/null || true)
    if [ -z "$src" ]; then
      stripped=$(printf "%s\n" "$base" | sed -E "s/_[A-Za-z0-9]{7}(\.[^.]+)\$/\1/")
      [ "$stripped" != "$base" ] && src=$(find /app/saleor/static/placeholders -name "$stripped" -print -quit 2>/dev/null || true)
    fi
    if [ -n "$src" ]; then
      mkdir -p "/app/media/$(dirname "$p")"
      cp "$src" "/app/media/$p"
      n=$((n+1))
    else
      echo "missing: $p" >&2
      miss=$((miss+1))
    fi
  done
  echo "restored $n, missing $miss"
'
