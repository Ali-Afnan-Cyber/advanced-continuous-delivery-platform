# Builds the storefront once. NEXT_PUBLIC_* values are placeholders here.
# docker-entrypoint.sh swaps them for real values when the container starts.
# The default only silences a Docker warning. The workflow passes the real version from upstream.
ARG NODE_VERSION=24

FROM node:${NODE_VERSION}-alpine AS build
ARG PNPM_VERSION
ENV NEXT_TELEMETRY_DISABLED=1 CI=1
WORKDIR /app
RUN corepack enable && corepack prepare "pnpm@${PNPM_VERSION}" --activate
COPY . .

# Security override (6.1): next fixes two critical RCEs, sharp fixes a librsvg finding.
# Remove when the pinned upstream commit ships fixed versions.
RUN pnpm install --frozen-lockfile \
 && pnpm add next@16.4.1 sharp@0.35.5
# Placeholders must look like real values, so upstream URL checks pass.
# The API placeholder points at a mock server that runs only during the build (build-with-mock.sh).

ENV NEXT_PUBLIC_SALEOR_API_URL=http://localhost:4010/graphql/ \
    NEXT_PUBLIC_STOREFRONT_URL=https://acdp-placeholder-shop.invalid \
    NEXT_PUBLIC_DEFAULT_CHANNEL=acdp-placeholder-channel
RUN sh build-with-mock.sh

FROM node:${NODE_VERSION}-alpine AS runtime
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1
WORKDIR /app
COPY --from=build --chown=1000:1000 /app /app
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
# 1000 is the "node" user in the official Node image. Numeric, so Kubernetes runAsNonRoot can verify it.
USER 1000
EXPOSE 3000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["node_modules/.bin/next", "start", "-H", "0.0.0.0", "-p", "3000"]
