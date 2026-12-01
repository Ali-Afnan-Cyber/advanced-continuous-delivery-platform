# scripts

Bash and Python helpers.

- `floci-verify.sh` smoke-tests the Floci emulator (S3, SSM, KMS round trips). Exit 0 means healthy.
- `tf-state-bootstrap.sh` creates the `acdp-tfstate` bucket in Floci. Safe to re-run.
- `tf-state-backup.sh` copies the Terraform state to `~/acdp-state-backups/terraform/` (outside the repo, mode 600). Run it before risky Terraform changes.
- `pg-dump.sh` dumps the Saleor database into the Floci bucket `acdp-backups` (key `postgres/<namespace>/saleor-<UTC time>.dump`). Custom format, restore with `pg_restore`. Phase 11 adds the daily job and retention.
- `sealing-key-backup.sh` copies the Sealed Secrets private keys to `~/acdp-state-backups/sealing-keys/` (outside the repo, folder 700, file 600). Run it after install and after every key renewal (every 30 days). Also copy the file off the VM by hand.
- `seal-secret.sh <namespace> <secret> <out-file>` turns a live Secret into a SealedSecret file for Git.
- `hooks/pre-commit` runs before every commit: `gitleaks git --pre-commit --staged` and `terraform fmt -check`. `install-tools.sh` activates it with `core.hooksPath`. Skip it only with `--no-verify`, and only for a deliberate test.
- `fetch-upstream.sh <app>` clones one upstream app at its pinned commit into the git-ignored `build/<app>`. It wipes the folder first and checks the commit.
- `apply-patches.sh <app>` applies `apps/<app>/patches/*.patch` to `build/<app>`. No patch files means nothing happens.
Restore the keys (Phase 11 proves this): apply the key file, then restart the controller.

    kubectl apply -f sealing-keys-<time>.json
    kubectl -n sealed-secrets delete pod -l app.kubernetes.io/name=sealed-secrets