locals {
  gitlab_users    = { for name, user in var.users : name => user if user.gitlab }
  gitlab_projects = { for name, p in var.projects : name => p.gitlab if p.gitlab != null }

  existing_gitlab_groups = { for name, g in local.gitlab_projects : name => coalesce(g.path, name) if g.existing }

  existing_gitlab_members = merge([
    for project in keys(local.existing_gitlab_groups) : {
      for name, level in local.gitlab_projects[project].members :
      "${project}/${name}" => { project = project, user = name, access_level = level }
    }
  ]...)
}

# ------------------------------------------------------------------------------
# Accounts
# ------------------------------------------------------------------------------
resource "gitlab_user" "this" {
  for_each = local.gitlab_users

  username              = each.key
  name                  = "${each.value.first_name} ${each.value.last_name}"
  email                 = each.value.email
  force_random_password = true # nobody needs it: they sign in with Pocket ID
  skip_confirmation     = true
  state                 = each.value.disabled ? "blocked" : "active"
}

# Connects the account to Pocket ID, whose user ID is what GitLab recognises
resource "gitlab_user_identity" "this" {
  for_each = local.gitlab_users

  user_id           = gitlab_user.this[each.key].id
  external_provider = "openid_connect"
  external_uid      = pocketid_user.this[each.key].id
}

# ------------------------------------------------------------------------------
# Groups
# ------------------------------------------------------------------------------
module "gitlab_group" {
  source   = "../v1/modules/gitlab-group"
  for_each = { for name, g in local.gitlab_projects : name => g if !g.existing }

  path           = coalesce(each.value.path, each.key)
  description    = var.projects[each.key].description
  existing_users = each.value.existing_users
  repositories   = each.value.repositories

  members = {
    for name, level in each.value.members : name => { user_id = gitlab_user.this[name].id, access_level = level }
  }
}

data "gitlab_group" "existing" {
  for_each = local.existing_gitlab_groups

  full_path = each.value
}

resource "gitlab_group_membership" "existing" {
  for_each = local.existing_gitlab_members

  group_id     = data.gitlab_group.existing[each.value.project].id
  user_id      = gitlab_user.this[each.value.user].id
  access_level = each.value.access_level
}
