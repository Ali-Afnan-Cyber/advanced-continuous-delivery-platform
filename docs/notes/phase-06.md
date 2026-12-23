# Phase 6 note: container supply chain security

## What I built

Every image the pipeline publishes is scanned, has an SBOM, is signed, and is verified before anything uses it. All work runs on GitHub-hosted runners. The VM only verifies signatures.

1. Scan: Trivy and Grype run before the push and fail on HIGH and CRITICAL findings that have a fix. `.trivyignore` holds every exception with a reason and an expiry date.
2. SBOM: Syft writes one SPDX JSON file for each pushed digest. The workflow uploads it as the artifact `sbom-<app>-<first 12 hex of the digest>`.
3. Signature: Cosign signs the pushed digest with keyless signing (GitHub OIDC), then verifies it against this workflow's identity and the GitHub issuer. There is no key to leak.
4. Failure tests: `gate-tests.yml` breaks each gate on purpose and checks that it fails.

## How a change flows

1. A push to `main` under `apps/<app>/` starts the matching workflow, which calls `build-image.yml`.
2. The runner builds the image, scans it, and pushes it only if both scanners pass.
3. It resolves the digest of the pushed image, writes the SBOM, signs the digest and verifies the signature.
4. From the VM, `.scratch/p6-verify-vm.sh <short sha>` runs `cosign verify` for all three images.

## Decisions

- The SBOM and the signature use the digest, never the tag. A digest cannot change, a tag can.
- The verify identity is exact: `build-image.yml` on `refs/heads/main`. A signature made from any other branch does not pass.
- The SBOM runs after the push, because the digest only exists after the push.
- The failure tests reuse images that already exist in GHCR. Nothing new is built or pushed.
- Verifying a tampered image comes down to verifying an unsigned one, because any change to the content gives a new digest with no signature.
- Each failure test has a control that must pass. Without it, a broken network would look like a working gate.

## Failure tests

Run them on demand with Actions, then `gate-tests`, then Run workflow. They also run on any pull request that touches the gate files.

Test image: `saleor-dashboard` built before the 6.1 fixes and before signing. Signed image: the `saleor-dashboard` digest from commit `08d2fc7`.

<<PASTE THE TABLE FROM THE RUN SUMMARY HERE>>

## Problems and fixes

- The first images had fixable findings in busybox, zlib and Python packages. I fixed them with patches and `apk upgrade`. The `jaraco.context` and `wheel` copies bundled inside setuptools have no fix yet, so `.trivyignore` lists them with a reason and an expiry. Grype reports the same findings under GHSA IDs, so those IDs are listed too.
- The first check from the VM printed FAIL for every image. Cosign was not installed on the VM, and my check script hid the error. Fix: install the pinned Cosign with its checksum, and show the error text.
- A new workflow cannot be started by hand until it exists on `main`. The failure tests also run on pull requests, so I could test them before merging.

## Known limits

- The cluster still runs the old images (api `5f0392f`, dashboard `3ffe1e6`, storefront `59cd0bf`). They are not signed. Phase 7 deploys signed digests.
- The four `.trivyignore` entries expire on 2027-01-15. Builds fail after that date unless setuptools ships a fix or I renew them with a new reason.
- Signature checks happen in the pipeline and on the VM. The cluster does not enforce signatures. That is out of scope.
- Tool downloads in the workflows are checked against the checksum file from the same release page.

## Workflow hardening and digest output

- Audit result: every workflow has minimal `permissions`, every third-party action is pinned by SHA, every workflow has `concurrency`, and no workflow uses `pull_request_target` or inherits secrets. `.scratch/p6t5-unit.sh` checks all of this.
- `build-image.yml` now outputs `digest` (`sha256:...`). Each caller has a `digest` job with no token permissions that fails if the value is not a valid digest. Phase 7 reads this output to write the dev tag into `gitops/`.
- A repo writer can still start a build from a branch. It publishes and signs under that branch's identity. The verify step and the VM check accept only `refs/heads/main`, so those signatures never pass as release signatures.
