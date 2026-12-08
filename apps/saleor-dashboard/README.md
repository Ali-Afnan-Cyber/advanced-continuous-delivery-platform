## Image delivery

- Image: `ghcr.io/ali-afnan-cyber/saleor-dashboard:<git short SHA>`, public.
- Built by `.github/workflows/build-dashboard.yml` with the same reusable workflow as the api. There are no patches.
- The api URL is not baked in. The chart passes `API_URL` and an init container copies the bundle into a writable volume so the image start script can set it.
- The tag lives in `charts/saleor/values.yaml` under `dashboard.image.tag`.
