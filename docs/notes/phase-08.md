# Phase 8 note: production environment and promotion

## What I built
- `saleor-prod` with its own sealed secrets and digest-pinned images.
- `scripts/env.sh dev|prod` runs one environment at a time.
- Default-deny ingress network policies in prod.
- `promote.yml` copies dev digests to prod through a pull request.

## Proof
- Blocked: pods in other namespaces and unlabelled prod pods cannot reach prod data.
- Allowed: the app paths work, and api, dashboard and shop return 200.
- One release went from dev to prod by pull request with the same digests.

## Known limits
- Network policies filter ingress only and trust pod labels.
- "Prod changes only by pull request" is a working rule. `main` is not protected.
- Chart changes on `main` reach prod at the next manual sync.
- PRs opened with `GITHUB_TOKEN` do not trigger checks.
