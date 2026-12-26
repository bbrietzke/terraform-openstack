locals {
  talos_version = "1.15.0"

  # Makes each kubelet request a serving certificate from the cluster CA, so that
  # metrics-server can verify it. Something has to approve the requests:
  # kubelet-serving-cert-approver, which Argo CD installs. Until it runs, kubectl
  # logs and exec may fail. Needs Talos v1.14 or later, and only takes effect when
  # nodes are created; patch running nodes with talosctl patch machineconfig.
  kubelet_serving_cert_patch = yamlencode({
    apiVersion = "v1alpha1"
    kind       = "KubeletConfig"
    extraArgs = {
      rotate-server-certificates = true
    }
  })
}

# Looked up by name because rebuilding the image gives it a new ID. Existing
# nodes are not replaced when it changes.
data "openstack_images_image_v2" "talos" {
  count = var.kubernetes_enabled ? 1 : 0

  name_regex  = "^talos-${replace(local.talos_version, ".", "\\.")}-"
  most_recent = true
}

# ---------------------------------------------------------------------------
# kubernetes: Talos Linux cluster (Cilium CNI) on the platform network. Off by
# default: set kubernetes_enabled = true, apply, then apply addons/. To remove
# it, destroy addons/ first, then set it back to false and apply.
# ---------------------------------------------------------------------------
module "kubernetes" {
  source = "./v1/modules/kubernetes"
  count  = var.kubernetes_enabled ? 1 : 0

  # Floating IPs can only be attached once the subnet is connected to the router
  depends_on = [module.platform_network]

  cluster_name   = "platform"
  talos_version  = "v${local.talos_version}"
  talos_image_id = one(data.openstack_images_image_v2.talos[*].id)

  network_id        = module.platform_network.network_id
  subnet_id         = module.platform_network.subnets[0]
  floating_ip_pool  = "public"
  allowed_api_cidrs = ["192.168.0.0/16"]

  # Installs the cloud controller manager while the cluster bootstraps
  external_cloud_provider = true
  openstack_auth_url      = "https://console.faultycloud.xyz:5000/v3"

  control_plane_config_patches = [local.kubelet_serving_cert_patch]
  worker_config_patches        = [local.kubelet_serving_cert_patch]

  control_plane_flavor = "t3.medium"
  worker_flavor        = "t3.large"
}

output "kubeconfig" {
  value     = one(module.kubernetes[*].kubeconfig)
  sensitive = true
}

output "talosconfig" {
  value     = one(module.kubernetes[*].talosconfig)
  sensitive = true
}

output "kubernetes_api_endpoint" {
  value = one(module.kubernetes[*].api_endpoint)
}

output "talos_endpoints" {
  value = one(module.kubernetes[*].talos_endpoints)
}
