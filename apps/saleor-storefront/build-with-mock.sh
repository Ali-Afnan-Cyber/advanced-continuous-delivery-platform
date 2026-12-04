#!/bin/sh
# Codegen introspects the local mock. The mock includes deprecated fields.
set -eu

node mock-schema-server.cjs &
MOCK_PID=$!
trap 'kill "$MOCK_PID" 2>/dev/null || true' EXIT

sleep 2
pnpm build
