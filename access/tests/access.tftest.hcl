# Runs without credentials and creates nothing: terraform test
mock_provider "gitlab" {
  mock_resource "gitlab_user" {
    defaults = { id = "42" }
  }
  mock_resource "gitlab_group" {
    defaults = { id = "7" }
  }
  mock_data "gitlab_group" {
    defaults = { id = "8" }
  }
  mock_data "gitlab_user" {
    defaults = { id = "3", username = "bbrietzke" }
  }
  mock_data "gitlab_current_user" {
    defaults = { username = "root" }
  }
}
mock_provider "openstack" {}
mock_provider "pocketid" {}
mock_provider "random" {}

variables {
  pocketid_api_token = "test"
  gitlab_admin_token = "test"

  users = {
    jdoe   = { first_name = "Jane", last_name = "Doe", email = "jdoe@example.com" }
    bsmith = { first_name = "Bob", last_name = "Smith", email = "bsmith@example.com", disabled = true }
    ops    = { first_name = "Olive", last_name = "Ops", email = "ops@example.com", gitlab = false }
  }

  projects = {
    web-shop = {
      subnet_cidr = "10.0.5.0/24"
      members     = { jdoe = "member", bsmith = "reader" }
      gitlab = {
        members        = { jdoe = "maintainer", bsmith = "developer" }
        existing_users = { bbrietzke = "maintainer" }
        repositories   = { shop = {} }
      }
    }
    brietzke-me = {
      existing = true
      members  = { jdoe = "member" }
      gitlab   = { path = "platform", existing = true, members = { jdoe = "developer" } }
    }
  }
}

run "from_nothing" {
  # Only plans: prevent_destroy would stop the test from cleaning up
  command = plan

  assert {
    condition     = keys(openstack_identity_project_v3.this) == ["web-shop"]
    error_message = "Only projects without existing = true may be created."
  }
  assert {
    condition     = keys(openstack_identity_role_assignment_v3.admins) == ["web-shop/openstack-admins"]
    error_message = "Administrators need access to new projects, and only those."
  }

  assert {
    condition = (
      keys(openstack_identity_group_v3.role) == keys(pocketid_group.role) &&
      keys(pocketid_group.role) == ["openstack_brietzke-me_member", "openstack_web-shop_member", "openstack_web-shop_reader"]
    )
    error_message = "Pocket ID and Keystone need groups with the same names."
  }
  assert {
    condition     = alltrue([for name, g in pocketid_group.role : g.name == openstack_identity_group_v3.role[name].name])
    error_message = "Group names differ."
  }
  assert {
    condition     = keys(gitlab_user.this) == ["bsmith", "jdoe"] && gitlab_user.this["bsmith"].state == "blocked"
    error_message = "gitlab = false or disabled is ignored in GitLab."
  }
  assert {
    condition     = pocketid_user.this["bsmith"].disabled && !pocketid_user.this["jdoe"].disabled
    error_message = "disabled is ignored in Pocket ID."
  }
  assert {
    condition     = keys(gitlab_group_membership.existing) == ["brietzke-me/jdoe"]
    error_message = "Members of the existing GitLab group are wrong."
  }
}

run "refuses_admin" {
  command = plan
  variables {
    projects = { web-shop = { members = { jdoe = "admin" } } }
  }
  expect_failures = [var.projects]
}

run "refuses_unknown_people" {
  command = plan
  variables {
    projects = { web-shop = { members = { nobody = "member" } } }
  }
  expect_failures = [var.projects]
}

run "refuses_gitlab_members_without_account" {
  command = plan
  variables {
    projects = { web-shop = { gitlab = { members = { ops = "developer" } } } }
  }
  expect_failures = [var.projects]
}
