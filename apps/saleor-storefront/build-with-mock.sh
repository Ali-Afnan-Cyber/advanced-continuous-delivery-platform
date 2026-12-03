#!/bin/sh
# Build-time only. Starts the mock API, runs the real build, stops the mock.
set -eu
echo "127.0.0.1 acdp-placeholder-api.invalid" >> /etc/hosts
node mock-schema-server.cjs &
mock=$!
sleep 2
status=0
pnpm build || status=$?
kill "$mock" 2>/dev/null || true
exit "$status"
