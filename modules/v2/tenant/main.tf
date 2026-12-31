resource "openstack_identity_project_v3" "this" {
  name        = var.project_name
  description = var.project_description
  enabled     = true

  lifecycle { prevent_destroy = true }
}

data "openstack_identity_group_v3" "admins" {
  name = "openstack-admins"
}

data "openstack_identity_role_v3" "admin" {
  name = "manager"
}

data "openstack_identity_role_v3" "member" {
  name = "member"
}

resource "openstack_identity_group_v3" "members" {
  count = var.create_members_group ? 1 : 0

  name = local.members_group_name
}

resource "openstack_identity_role_assignment_v3" "admins" {
  group_id   = data.openstack_identity_group_v3.admins.id
  project_id = openstack_identity_project_v3.this.id
  role_id    = data.openstack_identity_role_v3.admin.id
}

resource "openstack_identity_role_assignment_v3" "members" {
  count = var.create_members_group ? 1 : 0

  group_id   = openstack_identity_group_v3.members[0].id
  project_id = openstack_identity_project_v3.this.id
  role_id    = data.openstack_identity_role_v3.member.id
}

resource "pocketid_group" "members" {
  count = var.create_members_group ? 1 : 0

  name          = local.members_group_name
  friendly_name = local.members_group_name
}
