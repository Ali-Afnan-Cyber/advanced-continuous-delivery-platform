#!/bin/sh
# Codegen introspects the local mock. The mock includes deprecated fields.
set -eu

node mock-schema-server.cjs &
MOCK_PID=$!
trap 'kill "$MOCK_PID" 2>/dev/null || true' EXIT

sleep 2
pnpm build

# The build cache is not needed at runtime. It holds mock responses and makes
# the start-time placeholder swap take minutes.
rm -rf .next/cache

# Production dependencies only. Dev tools stay out of the runtime image.
pnpm prune --prod --ignore-scripts
