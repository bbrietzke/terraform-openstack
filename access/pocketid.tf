# ------------------------------------------------------------------------------
# Groups
# ------------------------------------------------------------------------------
# Everyone with an OpenStack project is in this one. It holds no role: it is the
# group that Pocket ID's OpenStack client lets in, so that new projects don't
# have to be added there.
resource "pocketid_group" "openstack_users" {
  name          = "openstack_users"
  friendly_name = "OpenStack: may sign in"
}

resource "pocketid_group" "role" {
  for_each = local.role_groups

  name          = each.key
  friendly_name = "OpenStack: ${each.value.project} ${each.value.role}"
}

data "pocketid_group" "gitlab" {
  name = var.gitlab_login_group
}

# ------------------------------------------------------------------------------
# People
# ------------------------------------------------------------------------------
resource "pocketid_user" "this" {
  for_each = var.users

  username       = each.key
  first_name     = each.value.first_name
  last_name      = each.value.last_name
  email          = each.value.email
  email_verified = true
  disabled       = each.value.disabled

  groups = concat(
    [for name, group in local.role_groups : pocketid_group.role[name].id if contains(group.users, each.key)],
    anytrue([for group in local.role_groups : contains(group.users, each.key)]) ? [pocketid_group.openstack_users.id] : [],
    each.value.gitlab ? [data.pocketid_group.gitlab.id] : [],
  )
}

# Works once, to register the first passkey. For a new one:
#   terraform apply -replace='pocketid_one_time_access_token.this["jdoe"]'
resource "pocketid_one_time_access_token" "this" {
  for_each = var.users

  user_id = pocketid_user.this[each.key].id
  ttl     = var.sign_in_code_ttl

  lifecycle {
    ignore_changes = [ttl] # only for new links
  }
}
