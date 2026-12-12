#!/usr/bin/env bash
# Reads a Trivy ignore file and prints a Grype config with only non-expired IDs.
# Usage: grype-ignore.sh [file]   (default: .trivyignore)
set -euo pipefail

file="${1:-.trivyignore}"
[ -f "$file" ] || { echo "ignore file not found: $file" >&2; exit 1; }

today="$(date -u +%F)"
ids=()

while IFS= read -r line || [ -n "$line" ]; do
  # Skip blank lines and comments.
  [[ -z "${line//[[:space:]]/}" ]] && continue
  [[ "$line" =~ ^[[:space:]]*# ]] && continue

  id="${line%%[[:space:]]*}"
  if [[ ! "$line" =~ exp:([0-9]{4}-[0-9]{2}-[0-9]{2}) ]]; then
    echo "entry without expiry date: $line" >&2
    exit 1
  fi
  exp="${BASH_REMATCH[1]}"

  # YYYY-MM-DD strings compare correctly as text. Valid through the expiry day.
  if [[ "$exp" < "$today" ]]; then
    echo "skipping expired entry: $id (exp:$exp)" >&2
    continue
  fi
  ids+=("$id")
done < "$file"

if [ "${#ids[@]}" -eq 0 ]; then
  echo "ignore: []"
else
  echo "ignore:"
  for id in "${ids[@]}"; do
    echo "  - vulnerability: $id"
  done
fi
