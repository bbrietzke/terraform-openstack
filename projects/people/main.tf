locals {
  file     = yamldecode(file("${path.module}/${var.people_file}"))
  projects = toset(local.file.projects)
  people   = local.file.people
}

# The tenant module makes a Keystone group with exactly the same name, which holds the role
resource "pocketid_group" "project" {
  for_each = local.projects

  name          = "openstack-${each.key}"
  friendly_name = "openstack-${each.key}"

  lifecycle {
    # openstack-admins controls the whole cloud: its members are set by hand in Pocket ID.
    # The admin project owns the public network and the shared images, so it has no members.
    precondition {
      condition     = !contains(["admin", "admins"], lower(trimspace(each.key)))
      error_message = "Cloud administrators are not managed here."
    }
  }
}

resource "pocketid_user" "this" {
  for_each = local.people

  username       = each.key
  first_name     = each.value.first_name
  last_name      = each.value.last_name
  email          = each.value.email
  email_verified = true
  disabled       = try(each.value.disabled, false)
  groups         = [for project in each.value.projects : pocketid_group.project[project].id]

  lifecycle {
    precondition {
      condition     = length(setsubtract(each.value.projects, local.projects)) == 0
      error_message = "${each.key} has a project that is not in the list of projects at the top of the file."
    }
  }
}

# Works once, to register the first passkey
resource "pocketid_one_time_access_token" "this" {
  for_each = local.people

  user_id = pocketid_user.this[each.key].id
  ttl     = var.sign_in_link_ttl

  lifecycle {
    ignore_changes = [ttl] # only for new links
  }
}
