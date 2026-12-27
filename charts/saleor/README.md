## Images

- api, worker and scheduler share one image. Their three `image.tag` values in `values.yaml` must match. The dashboard and storefront have their own tags.
- Argo CD deploys this chart (`gitops/envs/dev`). Do not run `helm upgrade`; commit the change instead.
- `templates/migrate-job.yaml` is a PreSync hook: it migrates the database before each sync. It needs a running database, so it does not work yet on an empty namespace.

## Media volume

- `templates/media-pvc.yaml` creates `saleor-media` (2Gi, ReadWriteOnce, local-path). The annotation `helm.sh/resource-policy: keep` stops Helm from deleting it.
- The api and worker mount it at `/app/media`. Both pods run on the one K3s node, so ReadWriteOnce works.
- Saleor does not serve `/media` when `DEBUG=False`. A `media-server` sidecar in the api pod serves the volume read-only on port 8001 with Python's file server and no directory listing. The Ingress sends `/media` on the api host to it.
- `scripts/restore-demo-media.sh` copies the demo images into the volume. The paths come from the database and the files come from the api image. It is safe to re-run.

## Storefront

- Deployment, Service and an Ingress rule for `shop-dev.cdp.test`. cert-manager issues the certificate through the same host loop as the other hosts.
- An init container copies `/app` into an `emptyDir`, because the entrypoint rewrites `/app/.next` at start. The startup probe allows up to 5 minutes.
- Server-side rendering calls the public api name from inside the pod. `hostAliases` maps `api-dev.cdp.test` to `storefront.traefikIP`, and `NODE_EXTRA_CA_CERTS` points at the `ca.crt` from the api certificate Secret.
- `storefront.traefikIP` is the ClusterIP of the Traefik service. If that Service is recreated, update the value: `kubectl -n kube-system get svc traefik -o jsonpath='{.spec.clusterIP}'`.

## Ownership

- Argo CD owns the `saleor` release. The Helm release Secrets are gone, so `helm list` shows nothing.
- Keep `releaseName: saleor`. The selectors use it.
- The PreSync migrate Job stays for 1 day after it finishes. The next full sync replaces it.
