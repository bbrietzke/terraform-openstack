# Groups, users and repositories in GitLab. Separate from the root config, so
# that OpenStack can still be managed while GitLab is down.
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.6"
    }
  }
}

provider "gitlab" {
  base_url = var.gitlab_url
  token    = var.gitlab_admin_token
}
