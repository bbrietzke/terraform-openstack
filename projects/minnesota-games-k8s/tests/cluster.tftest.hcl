# Runs without OpenStack: terraform test
mock_provider "openstack" {
  mock_data "openstack_identity_auth_scope_v3" {
    defaults = { project_name = "minnesota-games", project_id = "0123456789abcdef0123456789abcdef", region = "HOME" }
  }
  mock_resource "openstack_networking_port_v2" {
    defaults = { all_fixed_ips = ["10.0.1.10"] }
  }
  mock_resource "openstack_networking_floatingip_v2" {
    defaults = { address = "192.168.8.50" }
  }
}

mock_provider "helm" {}
mock_provider "kubernetes" {}

override_resource {
  target = module.kubernetes.talos_cluster.this
}

override_resource {
  target = module.kubernetes.talos_cluster_kubeconfig.this
  values = {
    kubeconfig_raw = <<-EOT
      clusters: [{cluster: {server: "https://192.0.2.1:6443", certificate-authority-data: dGVzdA==}}]
      users: [{user: {client-certificate-data: dGVzdA==, client-key-data: dGVzdA==}}]
    EOT
  }
}

override_data {
  target = data.terraform_remote_state.project
  values = {
    outputs = {
      network_id = "network"
      subnet_id  = "subnet"
      cluster_access = {
        openstack        = { id = "test-id", secret = "test-secret" }
        external_secrets = { id = "test-id", secret = "test-secret" }
        repo             = { url = "https://example.com/argocd.git", username = "test", password = "test" }
      }
    }
  }
}

run "defaults" {
  command = apply

  assert {
    condition     = length(output.control_plane_nodes) == 1 && length(output.worker_nodes) == 2
    error_message = "Expected one control plane node and two workers, which fit in the tier homelab."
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

run "off" {
  command = plan

  variables {
    root_app = "off"
  }

  assert {
    condition     = length(helm_release.root) == 0
    error_message = "No apps may be deployed."
  }
}

run "manual" {
  command = apply

  variables {
    root_app = "manual"
  }

  assert {
    condition     = length(yamldecode(helm_release.root[0].values[0]).applications.root.syncPolicy) == 0
    error_message = "Argo CD must wait for you to start the components."
  }
}

run "auto" {
  command = apply

  variables {
    root_app = "auto"
  }

  assert {
    condition     = yamldecode(helm_release.root[0].values[0]).applications.root.syncPolicy.automated.selfHeal
    error_message = "Argo CD must deploy everything by itself."
  }
}

run "bad_root_app" {
  command = plan

  variables {
    root_app = "yes"
  }

  expect_failures = [var.root_app]
}
