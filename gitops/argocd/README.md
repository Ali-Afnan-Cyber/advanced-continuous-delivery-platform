# gitops/argocd

`root.yaml` is the root Application (app of apps). It reads every `gitops/envs/*/application.yaml` on `main`.

- Apply it once: `kubectl apply -f gitops/argocd/root.yaml`. Apply it again only if you change `root.yaml`.
- Terraform installs Argo CD (`infra/terraform/modules/cluster-addons/argocd.tf`). Argo CD manages Saleor.
- The root app syncs and self-heals on its own. `prune` is off.
- UI: `https://argocd.cdp.test`. Initial password: the `argocd-initial-admin-secret` Secret in the `argocd` namespace. It never goes in Git.
