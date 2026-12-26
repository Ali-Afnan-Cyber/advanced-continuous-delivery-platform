variable "cert_manager_chart_version" {
  description = "cert-manager Helm chart version. Chart v1.21.2 installs app v1.21.2."
  type        = string
  default     = "v1.21.2"
}
variable "sealed_secrets_chart_version" {
  description = "Sealed Secrets Helm chart version. Chart 2.20.0 installs controller v0.40.0."
  type        = string
  default     = "2.20.0"
}

variable "argocd_chart_version" {
  description = "Argo CD Helm chart version."
  type        = string
  default     = "10.20.5"
}
variable "argocd_image_tag" {
  description = "Argo CD app version. Overrides the chart's v3.6.4 for the security fixes."
  type        = string
  default     = "v3.6.7"
}