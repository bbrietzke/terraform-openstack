resource "openstack_identity_project_v3" "project" {
  name        = var.project_name
  description = var.project_description
  enabled     = true
}

resource "openstack_identity_user_v3" "admin_user" {
  name                = var.admin_user.name
  description         = var.admin_user.description
  password_wo         = var.initial_password
  password_wo_version = 1

  ignore_change_password_upon_first_use = false

  extra = {
    email = var.admin_user.email
  }

  default_project_id = openstack_identity_project_v3.project.id
}

resource "openstack_identity_role_assignment_v3" "admin_user_role" {
  user_id    = openstack_identity_user_v3.admin_user.id
  role_id    = data.openstack_identity_role_v3.admin.id
  project_id = openstack_identity_project_v3.project.id
}

resource "openstack_identity_user_v3" "member_users" {
  for_each = { for user in var.member_users : user.name => user }

  name                = each.value.name
  description         = each.value.description
  password_wo         = var.initial_password
  password_wo_version = 1

  ignore_change_password_upon_first_use = false

  extra = {
    email = each.value.email
  }

  lifecycle { ignore_changes = [password] }

  default_project_id = openstack_identity_project_v3.project.id
}

resource "openstack_identity_role_assignment_v3" "member_user_roles" {
  for_each = { for user in var.member_users : user.name => user }

  user_id    = openstack_identity_user_v3.member_users[each.key].id
  role_id    = data.openstack_identity_role_v3.member.id
  project_id = openstack_identity_project_v3.project.id
}