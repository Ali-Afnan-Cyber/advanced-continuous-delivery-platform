# saleor-storefront

Builds the Saleor storefront image from the pinned upstream commit
`05641e1fa8b87a6ba0a403d2d323164872422fa5`. Upstream source is fetched into
git-ignored `build/` and never copied into this repo.

## License

Upstream is licensed FSL-1.1-ALv2. Read it before reuse. This repo uses the
storefront for learning and portfolio work only.

## Files

- `Dockerfile`: Node 24, pnpm 10.28.1, runs as UID 1000.
- `build-with-mock.sh`: starts the mock API, runs `pnpm build`, deletes `.next/cache`.
- `mock-schema-server.cjs`: serves GraphQL introspection from the pinned `saleor-api` 3.23.41 schema, with deprecated fields included.
- `docker-entrypoint.sh`: swaps placeholder values for real ones at container start.

## Build-time config

Next.js inlines `NEXT_PUBLIC_*` at build time. The image is built once with
placeholders and rewritten at start, so one digest runs in every environment.

Required env vars at start: `NEXT_PUBLIC_SALEOR_API_URL`,
`NEXT_PUBLIC_STOREFRONT_URL`, `NEXT_PUBLIC_DEFAULT_CHANNEL`.
The entrypoint refuses to start without them, and rejects `|`, `&` and `\`.

## Why the build uses a mock API

Codegen needs a GraphQL schema at build time and the runner has no real API.
CI copies `schema.graphql` from the pinned `saleor-api` source and serves it on
`localhost:4010`. The mock must answer introspection with deprecated fields
included. Without that, codegen reports unknown `filter` arguments and an
empty `PreorderSettingsInput`, because both are deprecated upstream.

## Known behaviour

- Pages are prerendered at build time against the mock, which returns null data. Check real products appear after first load (task 5.7).
- `.next/cache` is deleted at build time. If it stays, the entrypoint swap scans it and the container takes minutes to start.

## Chart notes (task 5.7)

- The entrypoint writes to `/app/.next`. With `readOnlyRootFilesystem: true`, an init container must copy `/app` into an `emptyDir`, like the dashboard does.
- Give the startup probe a generous `timeoutSeconds` and failure budget.
- Optional runtime vars to check: `CONTENT_PROVIDER`, `STOREFRONT_CHANNELS`, `SALEOR_APP_TOKEN`, `REVALIDATE_SECRET`, `DEFAULT_LOCALE`, `DEFAULT_TIME_ZONE`, `ALLOW_DUMMY_PAYMENT`, `CHECKOUT_URL`.
