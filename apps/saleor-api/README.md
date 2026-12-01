# apps/saleor-api

Saleor core 3.23.41 (api, worker and scheduler use this one image).

- Upstream: https://github.com/saleor/saleor at commit `28a1227b9a2db153c22ed6165b0987d0c96f80f8`. Licence: BSD-3-Clause.
- Source is not stored here. `scripts/fetch-upstream.sh saleor-api` clones it into the git-ignored `build/`.
- `patches/` holds our changes as `.patch` files, applied in name order by `scripts/apply-patches.sh`.
- `0001-playground-title.patch` is the proof patch. It renames the GraphQL Playground page title, so a build is visible in the browser.
- Image: `ghcr.io/ali-afnan-cyber/saleor-api:<git short sha>`, built by `.github/workflows/build-api.yml`.