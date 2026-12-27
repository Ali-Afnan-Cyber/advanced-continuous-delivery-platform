# Phase 7 note: GitOps continuous deployment with Argo CD

## What I built

A push to `main` under `apps/` now reaches the dev cluster with no manual `helm` or `kubectl` command.

1. Terraform installs Argo CD with a TLS UI.
2. A root app reads `gitops/envs/*/application.yaml`.
3. Argo CD adopted the running Saleor release with no pod or PVC change (commit `666cf75`).
4. Database migrations run as a PreSync hook.
5. CI builds, scans and signs the image, then writes `<sha7>@<digest>` into the dev values.
6. Argo CD syncs the change and reverts drift.

## Decisions

- One shared workflow (`bump-gitops.yml`) writes to Git. All three builds use the `gitops-dev` concurrency group with `queue: max`, so no update gets dropped.
- The tag carries the digest, so the cluster runs exactly the image CI built.
- Bot commits carry `[skip ci]`.
- `prune` stays off.

## Proof

| Test | Result |
|---|---|
| Code change (`1db4b2a`) | CI committed the new digest, the storefront ran it |
| Drift (scaled storefront to 2) | Argo CD returned it to 1 |
| Bad tag (`a1c5848`) | New pod failed to pull, old pod kept running, shop returned 200 |
| Recovery (revert `9c5f636`) | App Synced and Healthy |
| Data | 29 products, same Postgres PVC |
| Host | About 60% memory used, no restarts on new pods |

## Problems and fixes

- The first bad tag test proved nothing. I reverted before Argo CD had read the commit. Fix: refresh the app and wait for the failing pod before reverting.
- `curl` returned `000` on the VM. Fix: `--resolve` to the Traefik ClusterIP.
- Valkey probes timed out at 3s. I raised liveness and readiness timeouts to 10s.

## Known limits

- The migrate hook needs a running database, so it fails on an empty namespace. Fix this before staging and prod.
- Staging and prod are not deployed.
- The AppProject in TECHNICAL.md is not built. The apps use `default`.
- The cluster does not enforce image signatures.
- `storefront.traefikIP` is fixed to the Traefik ClusterIP.
