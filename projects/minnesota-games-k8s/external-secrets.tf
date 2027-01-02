# External Secrets Operator's login for Barbican. It can only read secrets, and is the one
# secret that can't come from Barbican itself. Argo CD installs the operator.
resource "kubernetes_namespace_v1" "external_secrets" {
  depends_on = [module.kubernetes]

  metadata {
    name = "external-secrets"
  }

  # Argo CD adds its own
  lifecycle {
    ignore_changes = [metadata[0].labels, metadata[0].annotations]
  }
}

resource "kubernetes_secret_v1" "barbican" {
  metadata {
    name      = "barbican-login"
    namespace = kubernetes_namespace_v1.external_secrets.metadata[0].name
  }

  data = {
    id     = local.access.external_secrets.id
    secret = local.access.external_secrets.secret
  }
}
