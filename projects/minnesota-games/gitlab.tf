# The GitLab group. The repository that Argo CD deploys from, minnesota-games/argocd, is made by
# the first push to it.
provider "gitlab" {
  base_url = var.gitlab_url
  token    = var.gitlab_token
}

module "gitlab" {
  source = "../../modules/v2/gitlab"

  name        = "minnesota-games"
  description = "Mastodon community for gamers in Minnesota."

  # No limit: this GitLab doesn't keep one
  shared_runners_minutes_limit = 0
}

# Argo CD's login for the repository. It belongs to the group, so it can exist before the
# repository does. It can only read.
resource "gitlab_group_deploy_token" "argocd" {
  group  = module.gitlab.group_id
  name   = "argocd"
  scopes = ["read_repository"]
}
