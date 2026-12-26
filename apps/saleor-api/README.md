## Image delivery

- Image: `ghcr.io/ali-afnan-cyber/saleor-api:<git short SHA>`. The package is public, so K3s pulls without a pull secret.
- Built by `.github/workflows/build-api.yml`, which calls the reusable `build-image.yml`. It runs on a push to `main` that touches `apps/saleor-api/**`, the fetch and patch scripts, `.hadolint.yaml` or the build workflows. It also runs by hand (`workflow_dispatch`).
- Steps: fetch pinned upstream, apply patches, hadolint, gitleaks on the patches, build, push. The tag is the first 7 characters of the commit SHA. There is no `latest` tag.
- One image runs the api, worker and scheduler. Only the command differs.
- Proof patch: `patches/0001-playground-title.patch` changes the GraphQL Playground page title. Open `https://api-dev.cdp.test/graphql/` to see it.
- Add a patch: edit files in `build/saleor-api`, save the change with `git -C build/saleor-api diff`, and put the result in `patches/NNNN-name.patch`. Test it with `scripts/apply-patches.sh saleor-api`. Patches apply in file name order. A patch that no longer applies fails the build.
- Migrations run from the chart with this image. The one-time `populatedb` Job in `k8s/saleor-dev/` still uses the upstream image.
