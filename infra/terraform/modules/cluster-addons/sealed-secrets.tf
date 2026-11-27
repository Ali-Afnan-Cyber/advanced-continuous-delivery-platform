locals {
  sealed_secrets_values = {
    # kubeseal looks for a controller called sealed-secrets-controller by default.
    # The chart would name it sealed-secrets, so the name is set here.
    fullnameOverride = "sealed-secrets-controller"

    # Standing rule: requests and limits on every pod.
    resources = {
      requests = { cpu = "10m", memory = "32Mi" }
      limits   = { cpu = "100m", memory = "128Mi" }
    }
  }
}

resource "helm_release" "sealed_secrets" {
  name       = "sealed-secrets"
  repository = "https://bitnami.github.io/sealed-secrets"
  chart      = "sealed-secrets"
  version    = var.sealed_secrets_chart_version

  # The namespace belongs to namespaces.tf, so Helm must not create it.
  namespace        = kubernetes_namespace_v1.this["sealed-secrets"].metadata[0].name
  create_namespace = false

  # Wait for the pod. Roll back if it never becomes ready.
  wait    = true
  atomic  = true
  timeout = 300

  values = [yamlencode(local.sealed_secrets_values)]
}