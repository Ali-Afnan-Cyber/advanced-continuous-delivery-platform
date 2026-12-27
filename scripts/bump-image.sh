#!/usr/bin/env bash
# Usage: bump-image.sh <api|dashboard|storefront> <sha7> <sha256:digest> [values-file]
set -euo pipefail
app=${1:?app} sha=${2:?sha} digest=${3:?digest}
file=${4:-gitops/envs/dev/values.yaml}

[[ $sha =~ ^[0-9a-f]{7}$ ]] || { echo "bad sha: $sha" >&2; exit 1; }
[[ $digest =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "bad digest: $digest" >&2; exit 1; }

case $app in
  api) services="api worker scheduler" ;;   # one image, three services
  dashboard|storefront) services=$app ;;
  *) echo "unknown app: $app" >&2; exit 1 ;;
esac

for s in $services; do
  grep -qx "$s:" "$file" || { echo "no $s block in $file" >&2; exit 1; }
  # from the "<service>:" line to its first "tag:" line, replace the tag
  sed -i "/^$s:\$/,/tag:/ s|tag:.*|tag: \"$sha@$digest\"|" "$file"
done
