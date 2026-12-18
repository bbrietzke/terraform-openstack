# ------------------------------------------------------------------------------
# Argo CD: everything else is installed from git
# ------------------------------------------------------------------------------
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_version
  namespace        = "argocd"
  create_namespace = true
  timeout          = 600

  # Nodes accept workloads only once the cloud controller manager is running
  depends_on = [helm_release.cloud_controller_manager]
}

# Root application (app of apps)
resource "helm_release" "argocd_apps" {
  count = var.argocd_repo_url != null ? 1 : 0

  name       = "argocd-apps"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_version
  namespace  = helm_release.argocd.namespace

  values = [yamlencode({
    applications = {
      root = {
        namespace = helm_release.argocd.namespace
        project   = "default"
        source = {
          repoURL        = var.argocd_repo_url
          path           = var.argocd_repo_path
          targetRevision = var.argocd_repo_revision
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = helm_release.argocd.namespace
        }
        syncPolicy = {
          automated = {
            prune    = true
            selfHeal = true
          }
        }
      }
    }
  })]
}
