resource "kubernetes_namespace_v1" "argocd" {
  depends_on = [module.kubernetes]

  metadata {
    name = "argocd"

    labels = {
      "traefik-gateway"                    = "allowed" # lets its HTTPRoute use the LAN Gateway
      "pod-security.kubernetes.io/enforce" = "restricted"
    }
  }
}

# Argo CD's login for the repository, which is private
resource "kubernetes_secret_v1" "repo" {
  metadata {
    name      = "brietzke-me-argocd-repo"
    namespace = kubernetes_namespace_v1.argocd.metadata[0].name

    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    type     = "git"
    url      = var.repo_url
    username = var.repo_username
    password = var.repo_password
  }
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.argocd_version
  namespace  = kubernetes_namespace_v1.argocd.metadata[0].name
  timeout    = 600

  values = [file("${path.module}/values/argocd.yaml")]
}

# The root Application: it deploys the other Applications, from apps/
resource "helm_release" "root" {
  count = var.root_app == "off" ? 0 : 1

  name       = "argocd-apps"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_version
  namespace  = kubernetes_namespace_v1.argocd.metadata[0].name

  values = [yamlencode({
    applications = {
      root = {
        namespace = kubernetes_namespace_v1.argocd.metadata[0].name
        project   = "default"
        source = {
          repoURL        = var.repo_url
          path           = "apps"
          targetRevision = "main"
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = kubernetes_namespace_v1.argocd.metadata[0].name
        }
        syncPolicy = { for key, value in { automated = { prune = true, selfHeal = true } } : key => value if var.root_app == "auto" }
      }
    }
  })]

  depends_on = [helm_release.argocd, helm_release.cinder_csi, kubernetes_secret_v1.repo]
}
