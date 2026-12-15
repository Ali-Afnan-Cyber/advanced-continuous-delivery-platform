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

# Security overrides (6.1): next fixes two critical RCEs. The other packages are fixed transitive versions.
# The lockfile changes on purpose, so the install is not frozen. Remove when upstream ships fixed versions.
RUN sh apply-security-overrides.sh \
 && pnpm install --no-frozen-lockfile \
 && pnpm add next@16.4.1 sharp@0.35.5

# TEMPORARY debug (6.1). Never fails the build. Remove after the override question is settled.
# hadolint ignore=DL4006,SC2010
RUN ( echo "=== DEBUG workspace"; tail -12 pnpm-workspace.yaml; \
      echo "=== DEBUG lockfile overrides"; sed -n '/^overrides:/,/^[a-z]/p' pnpm-lock.yaml | head -20; \
      echo "=== DEBUG installed"; ls node_modules/.pnpm | grep -E '^(postcss|browserslist|nanoid|picomatch|playwright|source-map-js)@'; \
      echo "=== DEBUG why"; pnpm why postcss playwright --depth 2 | head -40 ) || true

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

# npm, npx and yarn are not needed at runtime. npm bundles a vulnerable tar.
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx \
           /opt/yarn-* /usr/local/bin/yarn /usr/local/bin/yarnpkg

# 1000 is the "node" user in the official Node image. Numeric, so Kubernetes runAsNonRoot can verify it.
USER 1000
EXPOSE 3000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["node_modules/.bin/next", "start", "-H", "0.0.0.0", "-p", "3000"]