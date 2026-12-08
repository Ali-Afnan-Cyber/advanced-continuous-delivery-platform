## Image delivery

- Image: `ghcr.io/ali-afnan-cyber/saleor-storefront:<git short SHA>`, public. Built by `.github/workflows/build-storefront.yml`.
- Build once, configure at start. The build uses placeholder `NEXT_PUBLIC_*` values. `docker-entrypoint.sh` rewrites them inside `/app/.next` when the container starts. One digest can run in every environment.
- Required environment variables: `NEXT_PUBLIC_SALEOR_API_URL`, `NEXT_PUBLIC_STOREFRONT_URL`, `NEXT_PUBLIC_DEFAULT_CHANNEL`. The container exits at once if one is missing. Values containing `|`, `&` or `\` are rejected.
- Build needs a GraphQL schema. The workflow copies `schema.graphql` from the pinned api commit. `mock-schema-server.cjs` serves it on `localhost:4010` during the build, with deprecated arguments included. `build-with-mock.sh` runs the mock and the build, then removes `.next/cache`.
- Node and pnpm versions come from the upstream repo. The workflow reads them and passes them to the Dockerfile.
- Runs as UID 1000. The chart copies `/app` into an `emptyDir` with an init container, so the root filesystem stays read-only.
- Optional runtime variables the chart does not set yet: `CONTENT_PROVIDER`, `STOREFRONT_CHANNELS`, `SALEOR_APP_TOKEN`, `REVALIDATE_SECRET`, `DEFAULT_LOCALE`, `DEFAULT_TIME_ZONE`, `ALLOW_DUMMY_PAYMENT`, `CHECKOUT_URL`.
- License: FSL-1.1-ALv2.
