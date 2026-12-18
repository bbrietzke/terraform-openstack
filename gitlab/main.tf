module "platform" {
  source = "../v1/modules/gitlab-group"

  path = "platform"
  name = "Platform"

  # New accounts
  users = {
    # jdoe = { name = "Jane Doe", email = "jdoe@example.com", access_level = "developer" }
  }

  # Accounts that already exist, by username or email address
  existing_users = {
    bbrietzke = "maintainer"
  }

  # To copy an existing repository, set template_id to its project ID
  repositories = {
    argocd = {
      description = "Argo CD applications for the platform cluster"
      readme      = false
    }
  }
}

output "repositories" {
  value = module.platform.repositories
}

# terraform output -json initial_passwords
output "initial_passwords" {
  value     = module.platform.initial_passwords
  sensitive = true
}
