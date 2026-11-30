# infra/vm

Scripts that prepare the VM.

- `install-tools.sh` installs Docker (only to run Floci), Terraform v1.16.6, AWS CLI v2, kubeseal 0.40.0
  and the quality tools: gitleaks 8.30.1, kubeconform 0.8.0, tflint 0.64.0, kube-linter 0.8.3, hadolint 2.15.1.
  Run it once. It is safe to run again.
- Every download is checked against the release checksum. kube-linter publishes none, so its hash is pinned in the script.
- It also sets `core.hooksPath` to `scripts/hooks`, so the pre-commit hook is active after the first run.
- `install-tools.sh ci` installs only Terraform and the quality tools. The infra checks workflow uses it, so VM and CI share one set of versions.
- After the first run, open a new SSH session or run `newgrp docker` so `docker` works without sudo.
- Docker comes from Ubuntu apt. Record the installed version in the phase notes.