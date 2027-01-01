# The Kubernetes cluster of brietzke-me. The project itself, its network, limits and GitLab
# group are in projects/brietzke-me: apply that first. The cluster can be rebuilt without it.

# Stops Terraform when the credential is for another project
data "openstack_identity_auth_scope_v3" "current" {
  name = "current"

  lifecycle {
    postcondition {
      condition     = self.project_name == var.project_name
      error_message = "The cloud \"${var.os_cloud}\" in clouds.yaml is for the project ${self.project_name}, not ${var.project_name}. The servers would be created there."
    }
  }
}

data "openstack_networking_network_v2" "this" {
  name      = var.network_name
  tenant_id = data.openstack_identity_auth_scope_v3.current.project_id
}

data "openstack_networking_subnet_v2" "this" {
  network_id = data.openstack_networking_network_v2.this.id
}

module "kubernetes" {
  source = "../../modules/v2/kubernetes"

  cluster_name = "brietzke-me" # also in the Argo CD repository
  network_id   = data.openstack_networking_network_v2.this.id
  subnet_id    = data.openstack_networking_subnet_v2.this.id

  control_plane_count  = var.control_plane_count
  control_plane_flavor = var.control_plane_flavor
  worker_count         = var.worker_count
  worker_flavor        = var.worker_flavor

  cloud_credential = {
    id     = var.cluster_credential_id
    secret = var.cluster_credential_secret
  }
}
