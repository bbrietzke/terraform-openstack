# Runs without OpenStack: terraform test
mock_provider "openstack" {
  mock_data "openstack_identity_auth_scope_v3" {
    defaults = { project_name = "brietzke-me", project_id = "0123456789abcdef0123456789abcdef", region = "HOME" }
  }
  mock_resource "openstack_networking_port_v2" {
    defaults = { all_fixed_ips = ["10.0.1.10"] }
  }
  mock_resource "openstack_networking_floatingip_v2" {
    defaults = { address = "192.168.8.50" }
  }
}

override_resource {
  target = module.kubernetes.talos_cluster.this
}

override_resource {
  target = module.kubernetes.talos_cluster_kubeconfig.this
  values = { kubeconfig_raw = "test" }
}

variables {
  cluster_credential_id     = "test-id"
  cluster_credential_secret = "test-secret"
}

run "defaults" {
  command = apply

  assert {
    condition     = length(output.control_plane_nodes) == 3 && length(output.worker_nodes) == 3
    error_message = "Expected three control plane nodes and three workers."
  }

  assert {
    condition     = output.api_endpoint == "https://192.168.8.50:6443"
    error_message = "The API's address must be the floating IP."
  }
}

run "wrong_project" {
  command = plan

  variables {
    project_name = "admin"
  }

  expect_failures = [data.openstack_identity_auth_scope_v3.current]
}
