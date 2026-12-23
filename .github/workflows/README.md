# Workflows

| File | Runs on | What it does |
|---|---|---|
| `build-api.yml`, `build-dashboard.yml`, `build-storefront.yml` | Push to `main` under the app folder, and manual | Call `build-image.yml` for one app, then check that the digest output is a valid `sha256:` value |
| `build-image.yml` | Called by the three workflows above | Fetch pinned upstream, patch, Hadolint, Gitleaks, build, Trivy, Grype, push to GHCR, SBOM, Cosign sign and verify. Outputs `digest` |
| `infra-checks.yml` | Every push and pull request | Terraform, tflint, Helm lint, kubeconform, kube-linter, Gitleaks |
| `gate-tests.yml` | Manual, and pull requests that touch the gate files | Break the scan and signature gates on purpose and check each one fails |

## Rules every workflow follows

- A top-level `permissions:` block. Jobs that need more set it on the job. The `digest` jobs use `permissions: {}`.
- Third-party actions are pinned by full commit SHA. Tools are downloaded at a pinned version and checked against the release checksum.
- Every workflow has `concurrency`. Builds queue and never cancel, so a publish is never cut short. Checks cancel older runs.
- Fork pull requests run only `infra-checks` and `gate-tests`. Both use `pull_request` (never `pull_request_target`), a read-only token and no secrets. Only `push` and manual runs can publish, sign or use `id-token`.
- Repo settings: default token is read-only, Actions cannot approve pull requests, first-time contributors need approval to run workflows.
