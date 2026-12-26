locals {
  argocd_values = {
    global = {
      domain = "argocd.cdp.test"
      image  = { tag = var.argocd_image_tag }
    }
    # Traefik terminates TLS, so the server speaks plain HTTP inside the cluster.
    configs = { params = { "server.insecure" = true } }

    # Not used in this project.
    dex            = { enabled = false }
    notifications  = { enabled = false }
    applicationSet = { replicas = 0 }

    controller = {
      resources      = { requests = { cpu = "100m", memory = "256Mi" }, limits = { cpu = "500m", memory = "768Mi" } }
      livenessProbe  = { enabled = true, timeoutSeconds = 10, failureThreshold = 6 }
      readinessProbe = { timeoutSeconds = 10 }
    }
    repoServer = {
      resources      = { requests = { cpu = "50m", memory = "128Mi" }, limits = { cpu = "500m", memory = "512Mi" } }
      livenessProbe  = { timeoutSeconds = 10, failureThreshold = 6 }
      readinessProbe = { timeoutSeconds = 10 }
    }
    server = {
      resources      = { requests = { cpu = "25m", memory = "64Mi" }, limits = { cpu = "300m", memory = "256Mi" } }
      livenessProbe  = { timeoutSeconds = 10, failureThreshold = 6 }
      readinessProbe = { timeoutSeconds = 10 }
      certificate = {
        enabled = true
        issuer  = { kind = "ClusterIssuer", name = "acdp-ca" }
      }
      ingress = {
        enabled          = true
        ingressClassName = "traefik"
        annotations      = { "traefik.ingress.kubernetes.io/router.entrypoints" = "websecure" }
        tls              = true
      }
    }
    redis = {
      resources      = { requests = { cpu = "25m", memory = "32Mi" }, limits = { cpu = "200m", memory = "128Mi" } }
      livenessProbe  = { enabled = true, timeoutSeconds = 10 }
      readinessProbe = { enabled = true, timeoutSeconds = 10 }
    }
    redisSecretInit = {
      resources = { requests = { cpu = "10m", memory = "32Mi" }, limits = { cpu = "200m", memory = "128Mi" } }
    }
  }
}

resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = kubernetes_namespace_v1.this["argocd"].metadata[0].name
  create_namespace = false

  wait    = true
  atomic  = true
  timeout = 900

  values     = [yamlencode(local.argocd_values)]
  depends_on = [helm_release.platform_ca]
}
