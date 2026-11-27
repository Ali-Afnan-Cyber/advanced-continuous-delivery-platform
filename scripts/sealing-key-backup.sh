#!/usr/bin/env bash
# Copies the Sealed Secrets private keys to a folder outside the repo.
# Without these keys nothing sealed in Git can ever be decrypted again.
# The folder is mode 700 and each file is mode 600.
# The controller makes a new key every 30 days, so run this again after each renewal.
set -euo pipefail

ns="sealed-secrets"
dest="$HOME/acdp-state-backups/sealing-keys"
file="$dest/sealing-keys-$(date +%Y%m%d-%H%M%S).json"

umask 077
mkdir -p "$dest"
chmod 700 "$dest"

# The controller labels every sealing key Secret with sealedsecrets.bitnami.com/sealed-secrets-key.
# python3 drops the cluster-only fields (uid, resourceVersion, ...) so the file can be applied to a new cluster.
# It also fails when no Secret holds a private key.
kubectl -n "$ns" get secret -l sealedsecrets.bitnami.com/sealed-secrets-key -o json \
  | python3 -c '
import json, sys
items = json.load(sys.stdin)["items"]
if not any("tls.key" in (i.get("data") or {}) for i in items):
    sys.exit("no sealing key found")
for i in items:
    for k in ("uid", "resourceVersion", "creationTimestamp", "managedFields", "ownerReferences"):
        i["metadata"].pop(k, None)
print(json.dumps({"apiVersion": "v1", "kind": "List", "items": items}, indent=2))
' > "$file" || { rm -f "$file"; echo "backup failed" >&2; exit 1; }

chmod 600 "$file"
echo "keys saved to $file ($(grep -c '"tls.key"' "$file") key(s))"