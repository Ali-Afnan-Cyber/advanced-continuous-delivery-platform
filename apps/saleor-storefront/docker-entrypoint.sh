#!/bin/sh
# Replaces build-time placeholders with the pod's real values, then starts the app.
set -eu

: "${NEXT_PUBLIC_SALEOR_API_URL:?must be set}"
: "${NEXT_PUBLIC_STOREFRONT_URL:?must be set}"
: "${NEXT_PUBLIC_DEFAULT_CHANNEL:?must be set}"

# swap <placeholder> <value>: edit every file under .next that contains the placeholder.
swap() {
  case "$2" in
    *'|'*|*'&'*|*'\'*) echo "unsafe character in value for $1" >&2; exit 1 ;;
  esac
  grep -rlF "$1" /app/.next 2>/dev/null | xargs -r sed -i "s|$1|$2|g" || true
}

host_of() { h="${1#*://}"; echo "${h%%/*}"; }

# Full URLs first, then the bare hosts (next.config can copy only the host).
swap "https://acdp-placeholder-api.invalid/graphql/" "$NEXT_PUBLIC_SALEOR_API_URL"
swap "acdp-placeholder-api.invalid"  "$(host_of "$NEXT_PUBLIC_SALEOR_API_URL")"
swap "https://acdp-placeholder-shop.invalid" "$NEXT_PUBLIC_STOREFRONT_URL"
swap "acdp-placeholder-shop.invalid" "$(host_of "$NEXT_PUBLIC_STOREFRONT_URL")"
swap "acdp-placeholder-channel" "$NEXT_PUBLIC_DEFAULT_CHANNEL"

exec "$@"
