#!/usr/bin/env bash
# Phase 6 task 4: break the gates on purpose and check that each one catches it.
# Runs on a GitHub runner. Needs trivy, grype, cosign and jq. Pushes nothing and reads public images only.
set -uo pipefail

REPO="Ali-Afnan-Cyber/advanced-continuous-delivery-platform"
ISSUER="https://token.actions.githubusercontent.com"
ID="https://github.com/${REPO}/.github/workflows/build-image.yml@refs/heads/main"

# Unsigned, built before the 6.1 fixes. It must fail every gate.
BAD="${BAD_IMAGE:-ghcr.io/ali-afnan-cyber/saleor-dashboard@sha256:c9b84e40f973d18e1d1d27198a64790ea572dd20023168b8cdbe247f888edccc}"
# Built and signed by the main pipeline (commit 08d2fc7). It must verify.
SIGNED="${SIGNED_IMAGE:-ghcr.io/ali-afnan-cyber/saleor-dashboard@sha256:4041b52c197646ea7504223faeef2f8e3cf62e6bcc269565979090361a973659}"

for t in trivy grype cosign jq; do
  command -v "$t" > /dev/null || { echo "missing tool: $t" >&2; exit 2; }
done

W="$(mktemp -d)"
rows=()
fails=0

# check <name> <expected> <actual> <status: 0 = the gate behaved as expected>
check() {
  local res=PASS
  [ "$4" -eq 0 ] || { res=FAIL; fails=$((fails + 1)); }
  printf '%s  %s | expected: %s | actual: %s\n' "$res" "$1" "$2" "$3"
  rows+=("| $1 | $2 | ${3//|//} | $res |")
}

# Same flags as the Trivy step in build-image.yml. Output goes to JSON so we can see why it failed.
trivy_scan() {  # trivy_scan <ignorefile> <json out>
  trivy image --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 \
    --ignorefile "$1" --no-progress --format json --output "$2" "$BAD" > "$W/trivy.log" 2>&1
}

# 1. Trivy gate: a known fixable HIGH/CRITICAL image must fail.
trivy_scan .trivyignore "$W/trivy.json"; rc=$?
n=$(jq '[.Results[]?.Vulnerabilities[]?] | length' "$W/trivy.json" 2> /dev/null || echo 0)
[ "$rc" -eq 1 ] && [ "$n" -gt 0 ]
check "Trivy blocks an image with fixable HIGH/CRITICAL" "exit 1, findings > 0" "exit $rc, $n findings" $?

# 2. Grype gate: same image, same flags as build-image.yml (exit 2 means the severity rule fired).
bash scripts/grype-ignore.sh .trivyignore > "$W/grype.yaml" 2> /dev/null
grype "registry:${BAD}" --config "$W/grype.yaml" --fail-on high --only-fixed -o json --file "$W/grype.json" > "$W/grype.log" 2>&1; rc=$?
n=$(jq '[.matches[]? | select(.vulnerability.severity=="High" or .vulnerability.severity=="Critical")] | length' "$W/grype.json" 2> /dev/null || echo 0)
[ "$rc" -eq 2 ] && [ "$n" -gt 0 ]
check "Grype blocks an image with fixable HIGH/CRITICAL" "exit 2, findings > 0" "exit $rc, $n findings" $?

# 3. Ignore expiry: ignore every finding. With a future date the gate passes, with yesterday's date it fails again.
jq -r '[.Results[]?.Vulnerabilities[]?.VulnerabilityID] | unique[]' "$W/trivy.json" > "$W/ids.txt" 2> /dev/null
mk() { local id; while read -r id; do printf '# reason: gate test fixture\n%s exp:%s\n' "$id" "$1"; done < "$W/ids.txt"; }
mk "$(date -u -d '+7 days' +%F)" > "$W/ignore-valid"
mk "$(date -u -d 'yesterday' +%F)" > "$W/ignore-expired"

trivy_scan "$W/ignore-valid" "$W/t-valid.json"; rc=$?
[ "$rc" -eq 0 ]
check "Trivy passes when every finding has a valid ignore entry (control)" "exit 0" "exit $rc" $?

trivy_scan "$W/ignore-expired" "$W/t-expired.json"; rc=$?
n=$(jq '[.Results[]?.Vulnerabilities[]?] | length' "$W/t-expired.json" 2> /dev/null || echo 0)
[ "$rc" -eq 1 ] && [ "$n" -gt 0 ]
check "Trivy fails again once the ignore entries expire" "exit 1, findings > 0" "exit $rc, $n findings" $?

# Grype reads the same file through scripts/grype-ignore.sh. Expired IDs must be dropped from its config.
first="$(head -n 1 "$W/ids.txt")"
bash scripts/grype-ignore.sh "$W/ignore-valid" > "$W/gv.yaml" 2> /dev/null
bash scripts/grype-ignore.sh "$W/ignore-expired" > "$W/ge.yaml" 2> "$W/ge.err"
[ -n "$first" ] && grep -q "vulnerability: ${first}\$" "$W/gv.yaml" \
  && [ "$(cat "$W/ge.yaml")" = "ignore: []" ] && grep -q 'skipping expired entry' "$W/ge.err"
check "Grype config keeps valid entries and drops expired ones" "valid kept, expired dropped" "first id: ${first:-none}" $?

# 4. Cosign gate. The control must pass, otherwise the failures below prove nothing.
cosign verify "$SIGNED" --certificate-identity "$ID" --certificate-oidc-issuer "$ISSUER" > "$W/c.out" 2> "$W/c.err"; ctl=$?
[ "$ctl" -eq 0 ]
check "Cosign accepts the signed main-pipeline image (control)" "exit 0" "exit $ctl" $?

neg() {  # neg <name> <image> <identity> <issuer>
  local rc msg
  cosign verify "$2" --certificate-identity "$3" --certificate-oidc-issuer "$4" > "$W/n.out" 2> "$W/n.err"; rc=$?
  msg="$(grep -m1 -iE 'error|no .*signature|none of' "$W/n.err" | cut -c1-110)"
  [ "$rc" -ne 0 ] && [ "$ctl" -eq 0 ]
  check "$1" "exit non-zero" "exit $rc: ${msg:-no message}" $?
}
neg "Cosign rejects an unsigned image" "$BAD" "$ID" "$ISSUER"
neg "Cosign rejects a signed image with the wrong workflow ref" "$SIGNED" "${ID%@*}@refs/heads/evil" "$ISSUER"
neg "Cosign rejects a signed image with the wrong issuer" "$SIGNED" "$ID" "https://accounts.google.com"

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  { echo "| Test | Expected | Actual | Result |"; echo "|---|---|---|---|"; printf '%s\n' "${rows[@]}"; } >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$fails" -eq 0 ]; then echo "ALL GATE TESTS PASSED"; else echo "$fails TEST(S) FAILED"; exit 1; fi
