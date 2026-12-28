#!/usr/bin/env bash
# Turns a live Secret into a SealedSecret file that is safe to commit.
# Usage: scripts/seal-secret.sh <namespace> <secret-name> <output-file>
# The secret data stays base64 and is never written to disk in plain form.
set -euo pipefail

# kubeseal reads these two variables as flags. The controller is not in kube-system.
export SEALED_SECRETS_CONTROLLER_NAMESPACE=sealed-secrets
export SEALED_SECRETS_CONTROLLER_NAME=sealed-secrets-controller

ns="${1:?namespace}"
name="${2:?secret name}"
out="${3:?output file}"

# Keep only what a new Secret needs. Live-only fields (uid, owner, annotations) are dropped.
kubectl -n "$ns" get secret "$name" -o json \
  | python3 -c '
import json, sys
s = json.load(sys.stdin)
print(json.dumps({
    "apiVersion": "v1",
    "kind": "Secret",
    "metadata": {"name": s["metadata"]["name"], "namespace": s["metadata"]["namespace"]},
    "type": s.get("type", "Opaque"),
    "data": s["data"],
}))
' \
  | kubeseal --format yaml \
  | sed '0,/^metadata:$/s//metadata:\n  annotations:\n    argocd.argoproj.io\/sync-wave: "-2"/' > "$out.tmp"

# Move the file into place only after kubeseal finished, so a failure leaves no half file.
mv "$out.tmp" "$out"
echo "sealed $ns/$name -> $out"
