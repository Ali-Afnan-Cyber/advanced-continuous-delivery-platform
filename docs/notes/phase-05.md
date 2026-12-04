# Phase 5: Application image delivery

## Storefront build-time config decision (task 5.5)

Next.js inlines NEXT_PUBLIC_* values into the browser code at build time.
Decision: build once with placeholders, swap them at container start
(apps/saleor-storefront/docker-entrypoint.sh). One image digest runs in every
environment, which Phase 8 promotion needs. Cost: the entrypoint writes to
/app/.next, so task 5.7 copies /app into an emptyDir with an init container,
the same pattern as the dashboard.
Rejected: one build per environment. It gives a different digest per environment.

## Task 5.5: storefront image and the build-time config decision

How I would explain it:

The storefront bakes `NEXT_PUBLIC_*` values into the build. If I built one image
per environment, dev, staging and prod would run different digests, and Phase 8
promotion would not move the same artifact. So I build once with placeholder
values and rewrite them inside `/app/.next` at container start.

Decision: build once, rewrite at start. Rejected: one build per environment.
Cost: pods need an init container that copies `/app` into an `emptyDir`
(task 5.7), because the rewrite needs a writable path.

Build-time API: codegen needs a GraphQL schema from a URL. CI starts a local
mock (`mock-schema-server.cjs`) on `localhost:4010` that serves the pinned
`saleor-api` 3.23.41 schema. No hosts file edit is possible, because the
runner's `/etc/hosts` is read-only.

Problems and fixes:

1. First storefront commit broke `build-image.yml` (truncated file). Restored it.
2. Hadolint DL3066: `USER node` is not numeric. Changed to `USER 1000`.
3. Codegen failed with `ENOTFOUND` on a `.invalid` placeholder host. Added the mock.
4. Editing `/etc/hosts` in CI failed (read-only). Moved the mock to `localhost:4010`.
5. Codegen said `filter` is an unknown argument on five queries. Cause:
   introspection hides deprecated arguments, and `filter` is deprecated in 3.23.41.
6. Switching codegen to read `schema.graphql` from file gave "`PreorderSettingsInput`
   must define one or more fields". Cause: both of its fields are deprecated.
7. Fix for 5 and 6: the mock answers introspection with `inputValueDeprecation: true`.
   The API and storefront pins were always compatible.
8. The container took minutes to start and the unit test looked stuck. Cause: the
   entrypoint ran `sed` over `/app/.next/cache` (turbopack and fetch-cache files).
   Fix: `rm -rf .next/cache` at build time.

Lesson: when a validator says a field does not exist, check whether the field
is deprecated and the tool is hiding it. When a container is slow to start,
look at what the entrypoint is doing with `ps aux`.
