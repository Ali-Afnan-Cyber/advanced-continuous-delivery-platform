#!/usr/bin/env bash
# Usage: scripts/env.sh dev|prod
# Scales the other environment to zero, then starts this one, data layer first.
set -euo pipefail
case "${1:-}" in
  dev)  up=dev;  down=prod ;;
  prod) up=prod; down=dev ;;
  *) echo "usage: $0 dev|prod" >&2; exit 1 ;;
esac

# Without this option a sync or self-heal would undo the switch.
for e in dev prod; do
  kubectl -n argocd get app "saleor-$e" >/dev/null 2>&1 || continue
  kubectl -n argocd get app "saleor-$e" -o jsonpath='{.spec.syncPolicy.syncOptions}' \
    | grep -q RespectIgnoreDifferences=true || { echo "saleor-$e lacks RespectIgnoreDifferences" >&2; exit 1; }
done

# scale <namespace> <kind> <replicas>; does nothing if the kind is absent
scale() { [ -z "$(kubectl -n "$1" get "$2" -o name)" ] || kubectl -n "$1" scale "$2" --all --replicas="$3"; }

echo "== stopping saleor-$down"
scale saleor-$down deployment 0
scale saleor-$down statefulset 0
for _ in $(seq 60); do
  left=$(kubectl -n saleor-$down get pods --field-selector=status.phase!=Succeeded,status.phase!=Failed -o name)
  [ -z "$left" ] && break
  sleep 3
done
[ -z "$left" ] || { echo "pods still running: $left" >&2; exit 1; }

ns=saleor-$up
if [ -z "$(kubectl -n $ns get statefulset -o name)" ]; then
  echo "$ns is not deployed yet. Sync it with: argocd app sync $ns"
  exit 0
fi

echo "== starting $ns"
kubectl -n $ns scale statefulset saleor-postgres --replicas=1
kubectl -n $ns scale deployment saleor-valkey --replicas=1
kubectl -n $ns rollout status statefulset/saleor-postgres --timeout=300s
kubectl -n $ns rollout status deployment/saleor-valkey --timeout=300s
scale $ns deployment 1
for d in $(kubectl -n $ns get deployment -o name); do
  kubectl -n $ns rollout status "$d" --timeout=600s
done
kubectl -n argocd get app $ns
free -h
