#!/usr/bin/env sh
set -eu

node -e '
const fs = require("fs");
const p = JSON.parse(fs.readFileSync("package.json", "utf8"));
p.pnpm = p.pnpm || {};
p.pnpm.overrides = Object.assign({}, p.pnpm.overrides, {
  "browserslist": "4.28.7",
  "nanoid@3": "3.3.18",
  "picomatch@2": "2.3.2",
  "picomatch@4": "4.0.4",
  "playwright": "1.55.1",
  "postcss": "8.5.18",
  "source-map-js": "1.2.2"
});
fs.writeFileSync("package.json", JSON.stringify(p, null, 2) + "\n");
'
node -p 'JSON.stringify(require("./package.json").pnpm.overrides)'