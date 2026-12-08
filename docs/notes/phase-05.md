# Phase 5 note: application image delivery

## What I built

GitHub Actions now builds my own api, dashboard and storefront images from pinned upstream sources and pushes them to GHCR. The cluster runs them. The store is complete: api, worker, scheduler, dashboard, storefront, Postgres, cache, with product images on a shared volume.

## How a change flows

1. I push a change under `apps/<app>/`.
2. The path-filtered workflow calls `build-image.yml`.
3. The runner fetches the pinned upstream commit, applies my patches, runs hadolint and gitleaks, builds, and pushes `ghcr.io/ali-afnan-cyber/<app>:<short SHA>`.
4. I set the new tag in `charts/saleor/values.yaml` and run `helm upgrade`. Phase 7 removes this manual step.

## Decisions

- Upstream source is fetched by commit SHA into git-ignored `build/`. A tag can move, a commit cannot.
- Tags are the short git SHA. There is no `latest`.
- Packages are public, so K3s needs no pull secret.
- Storefront: build once with placeholders and rewrite `/app/.next` at start. Rejected: one build per environment. This lets Phase 8 promote one digest. The cost is an init container that copies `/app` into an `emptyDir`.
- Media: one ReadWriteOnce local-path PVC shared by api and worker. This works only because K3s has one node.
- Media is served by a small sidecar, because Saleor does not serve `/media` with `DEBUG=False`. The sidecar reuses the api image, so no new tool is added.
- The storefront pod maps the api name to Traefik with `hostAliases` and trusts the lab CA through `NODE_EXTRA_CA_CERTS`.

## Problems and fixes

- Codegen could not reach the API at build time. A mock server on `localhost:4010` serves the pinned `schema.graphql`.
- The mock hid deprecated arguments and made deprecated-only input types look empty. Fix: answer introspection with `inputValueDeprecation: true`. The api and storefront pins were compatible all along.
- The start-time placeholder swap took minutes because it scanned `.next/cache`. Fix: remove the cache after the build.
- Product thumbnails returned 404. The files were on the volume but nothing served them. Fix: the media sidecar and an Ingress path.
- The "no restarts" test failed on old counters from earlier phases. Fix: compare the restart total before and after the test.

## Known limits

- Tags are updated by hand. Phase 7 automates this.
- `storefront.traefikIP` is a fixed value in `values.yaml`.
- Migrate and populatedb Jobs still use the upstream image.
- Images are not scanned or signed yet. Phase 6 adds that.
- The media volume is not in any backup. Phase 11 backs up Postgres only unless I add it.
- Storefront pages were prerendered against a mock with no data. The shop shows real products, so the pages fetch data at request time.

## Evidence

- Gate: `.scratch/p5-verify.sh` ALL PASS. Memory used: __%.
- E2E: the proof patch title changed, a new image was built, `helm upgrade` rolled it out, and the new title showed in the browser.
