# apps/saleor-dashboard

Saleor dashboard 3.23.39.

- Upstream: https://github.com/saleor/saleor-dashboard at commit `bc75e988da0fa4fbc3d47378a888d859d070746f`. Licence: BSD-3-Clause.
- Source is not stored here. `scripts/fetch-upstream.sh saleor-dashboard` clones it into the git-ignored `build/`.
- No patches yet. `patches/` is empty and the build uses upstream source as is.
- `API_URL` is not baked in. The chart sets it at start time (init container plus the image's start script).
- Image: `ghcr.io/ali-afnan-cyber/saleor-dashboard:<git short sha>`, built by `.github/workflows/build-dashboard.yml`.