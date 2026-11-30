# Phase 4: Secrets in Git and quality gates

## How I would explain it

Secrets now live in Git, encrypted. The Sealed Secrets controller runs in the `sealed-secrets` namespace and is installed by Terraform (`cluster-addons`). `kubeseal` encrypts a Secret with the controller's public key, and only this cluster can decrypt it. The two SealedSecret files in `gitops/envs/dev/` replace the hand-made secrets. Their scope is strict: each file only unseals as its exact name in `saleor-dev`. The live Secrets carry a managed annotation, so the controller took them over without changing a value or restarting Postgres.

The sealing key is the one thing Git cannot rebuild. `scripts/sealing-key-backup.sh` copies it to `~/acdp-state-backups/sealing-keys/` (folder 700, file 600). The controller makes a new key every 30 days, so the script runs again after each renewal, and the file is copied off the VM by hand.

Quality gates run twice. Before a commit, a pre-commit hook in `scripts/hooks/` runs gitleaks on the staged changes and `terraform fmt -check`. On every push, the `infra-checks` workflow runs fmt, init, validate, the mock `terraform test`, tflint, `helm lint`, kubeconform, kube-linter and gitleaks over the full history. Both use the same tool versions, because the workflow installs them with `install-tools.sh ci`. The workflow has read-only permissions, uses no secrets, and pins `actions/checkout` by commit SHA.

`.kube-linter.yaml` excludes four checks, each with a written reason: no three replicas and no anti-affinity (single node), secrets read from env vars (Saleor only reads env vars, values come from `secretKeyRef`), and `unsafe-sysctls` (dashboard needs `net.ipv4.ip_unprivileged_port_start=0` so non-root nginx can bind port 80). Real findings were fixed in the chart. Every probe now has an explicit `timeoutSeconds`.

## Recovery steps

- Lost the cluster, kept the key backup: apply the key file, then restart the controller. See `scripts/README.md`. Phase 11 proves it.
- Lost the key backup and the cluster: the SealedSecret files in Git cannot be decrypted. Create new secrets and seal them again. Postgres needs the old password, so restore the database from `pg-dump.sh` into a fresh instance.
- Never delete a SealedSecret by hand. Kubernetes deletes the live Secret with it.

## Known gaps

- The sealing key backup is only on the VM until I copy it off by hand.
- kube-linter lints the chart only. `gitops/` and the Jobs in `k8s/` are not linted yet.
- kubeconform skips kinds without a schema (cert-manager Certificate, SealedSecret).
- The workflow runs on every push and on pull requests, so a pull request branch runs it twice.

## Measured

- Gitleaks over full history: no leaks
- Fake secret commit: blocked by the hook
- Broken Terraform on a branch: workflow failed at Terraform fmt
- Restarts in `saleor-dev` after the 4.6 upgrade and VM reboot: 41, flat
- VM memory used: 52% (target under 85%)
- Products in DB: 29
- Postgres login after sealing and after the probe change: works
