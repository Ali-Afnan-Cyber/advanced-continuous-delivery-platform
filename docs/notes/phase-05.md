# Phase 5: Application image delivery

## Storefront build-time config decision (task 5.5)

Next.js inlines NEXT_PUBLIC_* values into the browser code at build time.
Decision: build once with placeholders, swap them at container start
(apps/saleor-storefront/docker-entrypoint.sh). One image digest runs in every
environment, which Phase 8 promotion needs. Cost: the entrypoint writes to
/app/.next, so task 5.7 copies /app into an emptyDir with an init container,
the same pattern as the dashboard.
Rejected: one build per environment. It gives a different digest per environment.
