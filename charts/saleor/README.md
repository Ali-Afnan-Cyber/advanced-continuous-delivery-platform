# charts/saleor

Helm chart for the ACDP Saleor platform on single-node K3s (namespace `saleor-dev`).

## Contents

| Component | Template |
|-----------|----------|
| postgres (StatefulSet, headless Service) | `postgres-*.yaml` |
| cache / Valkey (Deployment, ClusterIP Service) | `cache-*.yaml` |
| api (Deployment, Service) | `api-*.yaml` |
| worker (Deployment) | `worker-deployment.yaml` |
| scheduler (Deployment, exactly 1 replica) | `scheduler-deployment.yaml` |
| dashboard (Deployment, Service) | `dashboard-*.yaml` |
| ingress and TLS certificates | `ingress.yaml`, `certificate.yaml` |
| storefront | added in Phase 5 |

## Rules

- No secrets in this chart. Only `secretKeyRef` and secret names.
- Every pod has requests, limits, and probes. Pods run non-root with a read-only root filesystem.
- All tunables live in `values.yaml`.

## Use

    helm lint charts/saleor
    helm template saleor charts/saleor -n saleor-dev
    helm upgrade --install saleor charts/saleor -n saleor-dev

## Dashboard

- - Image `ghcr.io/ali-afnan-cyber/saleor-dashboard:3ffe1e6` (our build of upstream 3.23.39), 1 replica, plain Deployment (no canary).
- `dashboard.apiUrl` sets `API_URL`. The browser calls it, so it is the public api name.
- The image's start script edits `/app/dashboard/index.html`. An init container copies the
  bundle into an emptyDir so the pod can run as uid 101 with a read-only root filesystem.
- Needs no secrets. `dashboard.writablePaths` are emptyDir mounts for nginx temp files.
- Starting resources: 16Mi request, 64Mi limit.

## Ingress and TLS

- Uses the Traefik that K3s ships. Do not install a second one.
- HTTPS only, on the `websecure` entrypoint. Plain http returns 404. There is no redirect yet.
- `ingress.hosts.api` and `ingress.hosts.dashboard` map to the `saleor-api` and `saleor-dashboard` Services.
- `certificate.yaml` makes one Certificate per host. The issuer is `ingress.tlsIssuer` (`acdp-ca`),
  created by Terraform in `modules/cluster-addons`.
- Local access: add both names to the Windows hosts file with the VM IP, and trust the root CA in Windows.

## Security settings

- `DEBUG` must stay `False`. `templates/guards.yaml` stops helm if it changes, if the host lists below are empty,
  or if `PUBLIC_URL` or `dashboard.apiUrl` is not https.
- `ALLOWED_HOSTS` is the Django host check on the api. `ALLOWED_CLIENT_HOSTS` lists the dashboard and storefront hosts.
  Worker and scheduler need the second one too, because Saleor checks it at startup.
- Secret `saleor-app-secrets` is created outside the chart and never goes in Git. It holds `SECRET_KEY` and `RSA_PRIVATE_KEY`.
  api, worker and scheduler read both with `secretKeyRef`, so all three share the same values.
- The local copy of the RSA key lives in `.secrets/` (git-ignored, mode 600).
- Check: `/.well-known/jwks.json` on the api returns the public key made from `RSA_PRIVATE_KEY`.
- api, worker and scheduler run our own image `ghcr.io/ali-afnan-cyber/saleor-api:<git short sha>` (built from upstream plus `apps/saleor-api/patches/`). Change the tag in all three blocks together.