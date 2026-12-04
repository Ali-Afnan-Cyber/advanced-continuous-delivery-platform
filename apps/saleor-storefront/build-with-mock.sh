#!/bin/sh
# Codegen reads schema.graphql from the file, not from the mock.
# Why: introspection hides deprecated args, and upstream queries still use `filter`.
# The mock stays up only so `next build` has an API to call on localhost:4010.
set -eu

export GITHUB_ACTION=generate-schema-from-file

node mock-schema-server.cjs &
MOCK_PID=$!
trap 'kill "$MOCK_PID" 2>/dev/null || true' EXIT

sleep 2
pnpm build
