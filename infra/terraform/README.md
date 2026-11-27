# infra/terraform

- `modules/aws-local`: S3 bucket, SSM parameter and KMS key in Floci.
- `modules/cluster-addons`: namespaces, cert-manager and the local CA (Phase 3), Sealed Secrets (Phase 4).
- `envs/local`: the root module. Run Terraform from here with `-chdir`.
