# gitops/envs/dev

Desired state for the `saleor-dev` namespace.

## Sealed secrets

- `saleor-db-credentials.sealedsecret.yaml` and `saleor-app-secrets.sealedsecret.yaml` hold the real secrets, encrypted.
  They are safe in Git. Only the Sealed Secrets controller in this cluster can decrypt them.
- Scope is strict: each file only unseals as that exact name in `saleor-dev`.
- The controller owns the live Secrets. Never delete a SealedSecret by hand: Kubernetes deletes the Secret with it,
  and Postgres loses its password.
- Make or refresh a file: `scripts/seal-secret.sh saleor-dev <secret> gitops/envs/dev/<secret>.sealedsecret.yaml`.
  A new run gives new ciphertext. That is normal.
- Keys live in the cluster. Back them up with `scripts/sealing-key-backup.sh`.