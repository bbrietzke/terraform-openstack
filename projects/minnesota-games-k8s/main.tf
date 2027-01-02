# The Kubernetes cluster of minnesota-games. The project itself, its network, limits, secrets and
# GitLab repository are in projects/minnesota-games: apply that first. The cluster can be rebuilt without it.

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

# The logins that projects/minnesota-games made for the cluster
data "terraform_remote_state" "project" {
  backend = "s3"

  config = {
    bucket  = "terraform-state"
    key     = "minnesota-games/terraform.tfstate"
    region  = "us-east-1"
    profile = "terraform-state"

    endpoints = { s3 = "http://192.168.1.19:30292" }

    use_path_style              = true
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
  }
}

locals {
  access = data.terraform_remote_state.project.outputs.cluster_access
}

module "kubernetes" {
  source = "../../modules/v2/kubernetes"

  cluster_name = var.cluster_name
  network_id   = data.terraform_remote_state.project.outputs.network_id
  subnet_id    = data.terraform_remote_state.project.outputs.subnet_id

  control_plane_count  = var.control_plane_count
  control_plane_flavor = var.control_plane_flavor
  worker_count         = var.worker_count
  worker_flavor        = var.worker_flavor

  # The two workers on two hosts
  max_workers_per_host = 1

  cloud_credential = local.access.openstack
}
