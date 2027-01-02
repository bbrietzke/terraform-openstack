# Runs without OpenStack: terraform test
mock_provider "openstack" {
  mock_data "openstack_identity_auth_scope_v3" {
    defaults = { project_name = "minnesota-games", project_id = "0123456789abcdef0123456789abcdef", region = "HOME" }
  }
  mock_data "openstack_networking_subnet_v2" {
    defaults = { cidr = "10.0.1.64/26" }
  }
}

# The flavor's disk size can't be mocked, and the module checks it
override_module {
  target = module.db
  outputs = {
    private_ips  = { db = "10.0.1.70" }
    floating_ips = {}
  }
}

override_module {
  target = module.valkey
  outputs = {
    private_ips  = { valkey = "10.0.1.71" }
    floating_ips = {}
  }
}

override_module {
  target = module.mastodon
  outputs = {
    private_ips  = { mastodon = "10.0.1.72" }
    floating_ips = { mastodon = "192.168.8.50" }
  }
}

variables {
  cloudflare_tunnel_token = "test"
  s3                      = { access_key = "test", secret_key = "test" }
  cloudflare_email_token  = "test"
  backup                  = { access_key = "test", secret_key = "test" }
}

run "defaults" {
  command = plan

  assert {
    condition     = output.ssh.db == "ssh -J ubuntu@192.168.8.50 ubuntu@10.0.1.70"
    error_message = "The database must be reached through the Mastodon server."
  }

  assert {
    condition     = length(openstack_networking_secgroup_rule_v2.from_mastodon) == 4
    error_message = "Expected PostgreSQL, Valkey and two SSH rules."
  }
}

run "wrong_project" {
  command = plan

  variables {
    project_name = "admin"
  }

  expect_failures = [data.openstack_identity_auth_scope_v3.current]
}

run "bad_version" {
  command = plan

  variables {
    mastodon_version = "latest"
  }

  expect_failures = [var.mastodon_version]
}
