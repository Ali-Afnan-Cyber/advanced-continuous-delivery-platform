#!/usr/bin/env sh
set -eu

printf '\n' >> pnpm-workspace.yaml
cat << 'YAML' >> pnpm-workspace.yaml
  browserslist: "4.28.7"
  "nanoid@3": "3.3.18"
  "picomatch@2": "2.3.2"
  "picomatch@4": "4.0.4"
  playwright: "1.55.1"
  postcss: "8.5.18"
  "source-map-js": "1.2.2"
YAML
