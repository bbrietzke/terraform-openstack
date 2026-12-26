# ------------------------------------------------------------------------------
# Projects
# ------------------------------------------------------------------------------
resource "openstack_identity_project_v3" "this" {
  for_each = { for name, p in var.projects : name => p if !p.existing }

  name        = each.key
  description = each.value.description

  lifecycle {
    # OpenStack leaves the servers and volumes of a deleted project behind. To
    # stop managing one: terraform state rm 'openstack_identity_project_v3.this["name"]'
    prevent_destroy = true
  }
}

data "openstack_identity_project_v3" "existing" {
  for_each = { for name, p in var.projects : name => p if p.existing }

  name = each.key
}

data "openstack_networking_network_v2" "external" {
  count = length(local.networks) > 0 ? 1 : 0

  name     = var.external_network
  external = true
}

module "network" {
  source   = "../v1/modules/networks"
  for_each = local.networks

  network_name        = each.key
  project_id          = local.project_ids[each.key]
  network_subnet_cidr = each.value
  external_network    = data.openstack_networking_network_v2.external[0].id
}

locals {
  networks = { for name, p in var.projects : name => p.subnet_cidr if p.subnet_cidr != null }

  project_ids = merge(
    { for name, project in openstack_identity_project_v3.this : name => project.id },
    { for name, project in data.openstack_identity_project_v3.existing : name => project.id },
  )

  # One group per project and role that someone has, for example
  # "openstack_web-shop_member". Keystone accepts every Pocket ID group whose
  # name starts with openstack_, and looks for its own group of the same name.
  role_groups = merge([
    for project, p in var.projects : {
      for role in toset(values(p.members)) : "openstack_${project}_${role}" => {
        project = project
        role    = role
        users   = [for name, r in p.members : name if r == role]
      }
    }
  ]...)

  admin_grants = {
    for pair in setproduct(keys(openstack_identity_project_v3.this), var.admin_groups) :
    "${pair[0]}/${pair[1]}" => { project = pair[0], group = pair[1] }
  }
}

# ------------------------------------------------------------------------------
# What each group can do. Pocket ID says who is in it.
# ------------------------------------------------------------------------------
data "openstack_identity_role_v3" "this" {
  for_each = toset(["member", "reader", "admin"])

  name = each.key
}

resource "openstack_identity_group_v3" "role" {
  for_each = local.role_groups

  name        = each.key
  description = "Pocket ID group: ${each.value.role} on ${each.value.project}"
}

resource "openstack_identity_role_assignment_v3" "role" {
  for_each = local.role_groups

  group_id   = openstack_identity_group_v3.role[each.key].id
  project_id = local.project_ids[each.value.project]
  role_id    = data.openstack_identity_role_v3.this[each.value.role].id
}

data "openstack_identity_group_v3" "admins" {
  for_each = var.admin_groups

  name = each.key
}

resource "openstack_identity_role_assignment_v3" "admins" {
  for_each = local.admin_grants

  group_id   = data.openstack_identity_group_v3.admins[each.value.group].id
  project_id = local.project_ids[each.value.project]
  role_id    = data.openstack_identity_role_v3.this["admin"].id
}
