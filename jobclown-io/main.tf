locals {
  talos_version = "1.14.8"

  # Makes each kubelet request a serving certificate from the cluster CA, so that
  # metrics-server can verify it. kubelet-serving-cert-approver, which Argo CD
  # installs, approves the requests. Only takes effect when nodes are created.
  kubelet_serving_cert_patch = yamlencode({
    apiVersion = "v1alpha1"
    kind       = "KubeletConfig"
    extraArgs = {
      rotate-server-certificates = true
    }
  })
}

module "brietzke-me" {
  source = "../v1/modules/projects"

  project_name        = var.project_name
  project_description = var.project_description
  initial_password    = var.project_initial_password
  admin_user          = var.admin_user
}

module "brietzke-me-network" {
  source = "../v1/modules/networks"

  network_name        = var.project_name
  project_id          = module.brietzke-me.project_id
  network_subnet_cidr = var.subnet_cidr
  external_network    = data.openstack_networking_network_v2.external.id
  allowed_ciders      = var.allowed_ciders
}

# ------------------------------------------------------------------------------
# Access to the new project
# ------------------------------------------------------------------------------
# The kubernetes module creates everything in the project its provider is logged
# in to. The user running Terraform needs a role on the new project before the
# openstack.project provider (providers.tf) can log in to it.
data "openstack_identity_auth_scope_v3" "current" {
  name = "current"
}

data "openstack_identity_role_v3" "admin" {
  name = "admin"
}

resource "openstack_identity_role_assignment_v3" "terraform" {
  user_id    = data.openstack_identity_auth_scope_v3.current.user_id
  role_id    = data.openstack_identity_role_v3.admin.id
  project_id = module.brietzke-me.project_id
}

# ------------------------------------------------------------------------------
# Kubernetes
# ------------------------------------------------------------------------------
data "openstack_networking_network_v2" "external" {
  name     = var.external_network
  external = true
}

# Looked up by name because rebuilding the image gives it a new ID. Existing
# nodes are not replaced when it changes.
data "openstack_images_image_v2" "talos" {
  name_regex  = "^talos-${replace(local.talos_version, ".", "\\.")}-"
  most_recent = true
}

module "brietzke-me-kubernetes" {
  source = "../v1/modules/kubernetes"

  max_pods           = var.max_pods
  pod_cidr           = var.pod_cidr
  node_pod_cidr_size = var.node_pod_cidr_size
  service_cidr       = var.service_cidr

  providers = {
    openstack = openstack.project
    random    = random
    talos     = talos
  }

  # Floating IPs can only be attached once the subnet is connected to the router
  depends_on = [module.brietzke-me-network]

  cluster_name      = var.project_name
  talos_version     = "v${local.talos_version}"
  talos_image_id    = data.openstack_images_image_v2.talos.id
  network_id        = module.brietzke-me-network.network_id
  subnet_id         = module.brietzke-me-network.subnets[0]
  floating_ip_pool  = data.openstack_networking_network_v2.external.name
  allowed_api_cidrs = var.allowed_ciders

  # Installs the cloud controller manager while the cluster bootstraps. Only takes
  # effect when the cluster is created.
  external_cloud_provider = true
  openstack_auth_url      = var.openstack_auth_url

  control_plane_config_patches = [local.kubelet_serving_cert_patch]
  worker_config_patches        = [local.kubelet_serving_cert_patch]

  control_plane_count  = var.control_plane_count
  control_plane_flavor = var.control_plane_flavor
  worker_count         = var.worker_count
  worker_flavor        = var.worker_flavor
}

module "brietzke-me-gitlab" {
  source = "../v1/modules/gitlab-group"
  name   = var.project_name
  path   = var.project_name

  existing_users = {
    bbrietzke = "maintainer"
  }

}
