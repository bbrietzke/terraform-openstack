resource "gitlab_group" "this" {
  path             = var.path
  name             = coalesce(var.name, var.path)
  description      = var.description
  visibility_level = var.visibility
  parent_id        = var.parent_id
  default_branch   = "main"

  # Otherwise every repository without a .gitlab-ci.yml gets GitLab's generic
  # pipeline, which needs more than a plain runner
  auto_devops_enabled = false
}

# ------------------------------------------------------------------------------
# Members
# ------------------------------------------------------------------------------
resource "random_password" "user" {
  for_each = var.users

  length  = 20
  special = false
}

resource "gitlab_user" "this" {
  for_each = var.users

  username          = each.key
  name              = each.value.name
  email             = each.value.email
  is_admin          = each.value.admin
  password          = random_password.user[each.key].result
  skip_confirmation = true

  lifecycle {
    # Only the first password comes from here
    ignore_changes = [password]
  }
}

data "gitlab_user" "existing" {
  for_each = var.existing_users

  username = strcontains(each.key, "@") ? null : each.key
  email    = strcontains(each.key, "@") ? each.key : null
}

data "gitlab_current_user" "this" {}

locals {
  # GitLab makes the creator of a group its owner, and refuses to add them again
  existing_members = {
    for key, level in var.existing_users : key => level
    if data.gitlab_user.existing[key].username != data.gitlab_current_user.this.username
  }

  members = merge(
    { for username, user in var.users : username => { new = true, access_level = user.access_level } },
    { for key, level in local.existing_members : key => { new = false, access_level = level } },
  )
}

resource "gitlab_group_membership" "this" {
  for_each = local.members

  group_id     = gitlab_group.this.id
  user_id      = each.value.new ? gitlab_user.this[each.key].id : data.gitlab_user.existing[each.key].id
  access_level = each.value.access_level

  lifecycle {
    precondition {
      condition     = !(contains(keys(var.users), each.key) && contains(keys(var.existing_users), each.key))
      error_message = "${each.key} is in both users and existing_users."
    }
  }
}

# ------------------------------------------------------------------------------
# Repositories
# ------------------------------------------------------------------------------
resource "gitlab_project" "this" {
  for_each = var.repositories

  name             = each.key
  path             = each.key
  namespace_id     = gitlab_group.this.id
  description      = each.value.description
  visibility_level = coalesce(each.value.visibility, var.visibility)

  # GitLab's own custom templates are a paid feature. A fork gives the same
  # copy; merge requests stay in the new repository.
  forked_from_project_id = each.value.template_id
  mr_default_target_self = each.value.template_id != null ? true : null
  initialize_with_readme = each.value.template_id == null ? each.value.readme : null

  archive_on_destroy = var.archive_repositories_on_destroy

  lifecycle {
    # The template is only a starting point
    ignore_changes = [forked_from_project_id, initialize_with_readme]
  }
}
