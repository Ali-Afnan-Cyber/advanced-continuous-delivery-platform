# Phase 3: Terraform-managed platform and TLS

## How I would explain it

Terraform now owns the platform layer of the cluster. One module, `cluster-addons`, creates the eight namespaces, installs cert-manager with `helm_release`, and installs a small local chart, `platform-ca`, that holds the certificate authority. The root module talks to two targets: Floci (the AWS emulator) and the live K3s cluster through `~/.kube/config`. State lives in the Floci bucket from Phase 2.

Ownership: Terraform installs controllers and owns namespaces. Helm owns the Saleor release in `saleor-dev` until Argo CD takes over in Phase 7. `saleor-dev` was imported, not recreated, so the Postgres PVC kept its UID. Every namespace has `prevent_destroy`, because deleting a namespace deletes its volumes.

The CA is three objects. A self-signed ClusterIssuer signs one root CA Certificate (ECDSA P-256, ten years, secret `acdp-root-ca` in `cert-manager`). A second ClusterIssuer, `acdp-ca`, signs with that secret. Every service certificate in the lab uses `acdp-ca`. The objects ship as a local chart, not `kubernetes_manifest`, because that resource needs the cert-manager CRDs at plan time and a rebuild from an empty cluster would fail in one apply.

HTTPS: the Saleor chart makes one Certificate per public host (`api-dev`, `dash-dev`). The Ingress lists each Secret in its `tls` block and uses the Traefik `websecure` entrypoint. `PUBLIC_URL` and the dashboard `API_URL` are https, and a guard stops Helm if either is http, because a browser blocks an http api call from an https dashboard. Plain http now returns 404, since no router listens on `web`. `ENABLE_SSL` follows what `saleor/settings.py` supports behind a proxy (the pre-flight in task 3.6).

## Recovery steps

- Postgres data: `scripts/pg-dump.sh` writes a dump to `s3://acdp-backups/postgres/saleor-dev/`. Restore into a scratch database was proven in 3.1. The PV reclaim policy is Retain.
- Terraform state: `scripts/tf-state-backup.sh` keeps copies in `~/acdp-state-backups/terraform/`. Phase 11 proves the restore.
- Helm release: `helm history saleor -n saleor-dev`, then roll back to the previous revision. Never roll back to revision 1 (it holds the broken secret key).
- CA lost: `terraform apply` makes a new root CA. Re-import the public certificate into Windows.

## Known gaps

- cert-manager v1.21 runs on Kubernetes 1.37, outside its tested range (1.33 to 1.36). It works; revisit at the next upgrade.
- No http to https redirect. Plain http returns 404.
- The root CA key exists only as a cluster Secret. It is not backed up.
- Dashboard login over HTTPS is checked by hand in the browser.

## Measured

- VM memory used: 53% (target under 85%)
- Products in DB: 29
- Terraform plan twice in a row: no changes
- Certificates: api-dev and dash-dev Ready, test certificate chains to acdp-ca
- https api /graphql/: 200, dashboard: 200, plain http: 404, unknown host: 404
- ENABLE_SSL in the chart: True
- Postgres PVC uid unchanged since 3.1, PV reclaim policy Retain
