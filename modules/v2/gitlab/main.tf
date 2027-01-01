# A tenant's group in GitLab. Separate from the tenant module, which also sets up
# the project that GitLab itself runs in: with this in it, that project would need
# a token from a GitLab that doesn't exist yet.
#
# The owner of the access token becomes the group's owner. Everyone else is added
# in GitLab.
resource "gitlab_group" "this" {
  name                         = var.name
  path                         = var.name
  description                  = var.description
  visibility_level             = var.visibility
  project_creation_level       = "maintainer"
  subgroup_creation_level      = "owner"
  shared_runners_minutes_limit = var.shared_runners_minutes_limit

  # Deleting a group deletes its repositories
  lifecycle {
    prevent_destroy = true
  }
}

# ------------------------------------------------------------------------------
# Forks. The repositories have to exist already.
# ------------------------------------------------------------------------------
data "gitlab_project" "source" {
  for_each = var.forks

  path_with_namespace = each.key
}

resource "gitlab_project" "fork" {
  for_each = var.forks

  name                   = basename(each.key)
  path                   = basename(each.key)
  namespace_id           = gitlab_group.this.id
  forked_from_project_id = data.gitlab_project.source[each.key].id
  visibility_level       = "private"

  # Otherwise new merge requests would go to the original repository
  mr_default_target_self = true

  lifecycle {
    # Only set up once: from then on, the group looks after it
    ignore_changes = all

    # Taking a repository off the list must not delete the group's work
    prevent_destroy = true
  }
}
