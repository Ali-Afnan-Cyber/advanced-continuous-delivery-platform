#!/bin/sh
# Build-time only. Starts the mock API on localhost:4010, runs the real build, stops the mock.
set -eu
node mock-schema-server.cjs &
mock=$!
sleep 2
status=0
pnpm build || status=$?
kill "$mock" 2>/dev/null || true
exit "$status"
