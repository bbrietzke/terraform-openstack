terraform {
  required_version = ">= 1.6.0"
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

# Reads credentials from OS_* environment variables or clouds.yaml
provider "openstack" {}

module "talos_cluster" {
  source = "../.."

  # Cluster Identity & Versions
  cluster_name       = var.cluster_name
  talos_version      = var.talos_version
  kubernetes_version = var.kubernetes_version

  # Networking (Talos VIP + Optional Floating IP)
  network_id        = var.network_id
  subnet_id         = var.subnet_id
  floating_ip_pool  = var.floating_ip_pool
  allowed_api_cidrs = var.allowed_api_cidrs
  cni               = var.cni

  # Compute & Sizing
  talos_image_id       = var.talos_image_id
  control_plane_count  = var.control_plane_count
  control_plane_flavor = var.control_plane_flavor
  worker_count         = var.worker_count
  worker_flavor        = var.worker_flavor

  # Talos Machine Config Patches
  control_plane_config_patches = var.control_plane_config_patches
  worker_config_patches        = var.worker_config_patches
}

# Export kubeconfig and talosconfig locally with 0600 permissions
resource "local_sensitive_file" "kubeconfig" {
  content         = module.talos_cluster.kubeconfig
  filename        = "${path.root}/generated/kubeconfig"
  file_permission = "0600"
}

resource "local_sensitive_file" "talosconfig" {
  content         = module.talos_cluster.talosconfig
  filename        = "${path.root}/generated/talosconfig"
  file_permission = "0600"
}
