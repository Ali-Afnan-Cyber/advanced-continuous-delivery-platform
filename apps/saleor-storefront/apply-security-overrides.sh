#!/usr/bin/env sh
set -eu

f=pnpm-workspace.yaml
grep -q '^overrides:[[:space:]]*$' "$f" || printf '\noverrides:\n' >> "$f"

tmp="$(mktemp)"
awk '
  { print }
  /^overrides:[[:space:]]*$/ && !done {
    print "  browserslist: \"4.28.7\""
    print "  \"nanoid@3\": \"3.3.18\""
    print "  \"picomatch@2\": \"2.3.2\""
    print "  \"picomatch@4\": \"4.0.4\""
    print "  playwright: \"1.55.1\""
    print "  postcss: \"8.5.18\""
    print "  \"source-map-js\": \"1.2.2\""
    done = 1
  }
' "$f" > "$tmp"
cat "$tmp" > "$f"
rm -f "$tmp"

# Fail the build if the lines did not land.
grep -q 'browserslist: "4.28.7"' "$f"
sed -n '/^overrides:/,/^[^ ]/p' "$f"