locals {
  ca_chart_dir = "${path.module}/charts/platform-ca"

  # helm_release can miss an edited template in a local chart. The hash of every chart file goes in
  # as a value, so any file change shows up as a plan diff and triggers an upgrade.
  ca_chart_hash = sha1(join("", [
    for f in fileset(local.ca_chart_dir, "**") : filesha1("${local.ca_chart_dir}/${f}")
  ]))
}

# Shipped as a small local chart, not kubernetes_manifest: kubernetes_manifest needs the cert-manager
# CRDs at plan time, so a rebuild from an empty cluster (Phase 11) would fail in one apply.
resource "helm_release" "platform_ca" {
  name  = "platform-ca"
  chart = local.ca_chart_dir

  # Same namespace as cert-manager: a ClusterIssuer reads its CA secret from there.
  namespace        = kubernetes_namespace_v1.this["cert-manager"].metadata[0].name
  create_namespace = false

  wait    = true
  atomic  = true
  timeout = 300

  values = [yamlencode({ chartHash = local.ca_chart_hash })]

  # The CRDs and the validating webhook must exist before the first ClusterIssuer is created.
  depends_on = [helm_release.cert_manager]
}
