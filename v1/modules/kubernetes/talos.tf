locals {
  vip_address  = openstack_networking_port_v2.cp_vip.all_fixed_ips[0]
  api_endpoint = var.floating_ip_pool != null ? openstack_networking_floatingip_v2.vip_fip[0].address : local.vip_address

  # Addresses for reaching the Talos API on each control plane node. Never the
  # VIP: it is down until etcd has been bootstrapped.
  cp_private_ips  = [for p in openstack_networking_port_v2.cp_ports : p.all_fixed_ips[0]]
  cp_floating_ips = [for f in openstack_networking_floatingip_v2.cp_fips : f.address]
  talos_endpoints = var.floating_ip_pool != null ? local.cp_floating_ips : local.cp_private_ips

  # Extra API server certificate SANs: the VIP and any Floating IPs. The node
  # Floating IPs are needed because Kubernetes upgrades connect through them.
  api_cert_sans = distinct(concat([local.vip_address, local.api_endpoint], local.cp_floating_ips))

  # Extra Talos API certificate SANs, so it can be reached on the Floating IPs
  talos_api_patches = var.floating_ip_pool != null ? [
    yamlencode({
      machine = {
        certSANs = local.cp_floating_ips
      }
    })
  ] : []

  # Talos v1.14 moved Kubernetes and network settings into separate config documents
  talos_version_parts    = regex("^v?(\\d+)\\.(\\d+)", var.talos_version)
  talos_multi_doc_config = tonumber(local.talos_version_parts[0]) * 1000 + tonumber(local.talos_version_parts[1]) >= 1014

  # Configures Talos to claim the VIP on eth0 (standard OpenStack interface name)
  # Talos before v1.14
  vip_patches_legacy = [
    yamlencode({
      machine = {
        network = {
          interfaces = [
            {
              interface = "eth0"
              dhcp      = true
              vip = {
                ip = local.vip_address
              }
            }
          ]
        }
      }
      cluster = {
        apiServer = {
          certSANs = local.api_cert_sans
        }
      }
    })
  ]

  # Talos v1.14 and later
  vip_patches_multi_doc = [
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "DHCPv4Config"
      name       = "eth0"
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "Layer2VIPConfig"
      name       = local.vip_address
      link       = "eth0"
    }),
    yamlencode({
      apiVersion    = "v1alpha1"
      kind          = "KubeAPIServerConfig"
      certExtraSANs = local.api_cert_sans
    }),
  ]

  # Needed on every node: makes the kubelet wait for a cloud controller manager
  cloud_provider_patches = var.external_cloud_provider ? [
    yamlencode({
      cluster = {
        externalCloudProvider = {
          enabled = true
        }
      }
    })
  ] : []

  vip_patches = local.talos_multi_doc_config ? local.vip_patches_multi_doc : local.vip_patches_legacy
}

resource "talos_machine_secrets" "this" {}

data "talos_machine_configuration" "control_plane" {
  cluster_name = var.cluster_name
  machine_type = "controlplane"
  # Control plane nodes write this address into the kubeconfig, which is used by
  # the health check and by kubectl, so it must be reachable from outside.
  # Workers use the internal VIP instead.
  cluster_endpoint   = "https://${local.api_endpoint}:6443"
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  talos_version      = var.talos_version
  kubernetes_version = var.kubernetes_version

  # Combine the module's patches with any user-supplied patches
  config_patches = concat(local.vip_patches, local.talos_api_patches, local.cloud_provider_patches, local.cni_patches, var.control_plane_config_patches)
}

data "talos_machine_configuration" "worker" {
  cluster_name       = var.cluster_name
  machine_type       = "worker"
  cluster_endpoint   = "https://${local.vip_address}:6443"
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  talos_version      = var.talos_version
  kubernetes_version = var.kubernetes_version
  config_patches     = concat(local.cloud_provider_patches, var.worker_config_patches)
}

resource "talos_cluster" "this" {
  depends_on           = [openstack_compute_instance_v2.control_plane]
  node                 = openstack_networking_port_v2.cp_ports[0].all_fixed_ips[0]
  endpoint             = local.talos_endpoints[0]
  control_plane_nodes  = local.cp_private_ips
  kubernetes_version   = var.kubernetes_version
  client_configuration = talos_machine_secrets.this.client_configuration
}

data "talos_cluster_health" "this" {
  depends_on           = [talos_cluster.this, openstack_compute_instance_v2.worker]
  client_configuration = talos_machine_secrets.this.client_configuration
  control_plane_nodes  = local.cp_private_ips
  worker_nodes         = [for p in openstack_networking_port_v2.worker_ports : p.all_fixed_ips[0]]
  endpoints            = local.talos_endpoints

  # CoreDNS cannot start until the cloud controller manager has been installed
  skip_kubernetes_checks = var.external_cloud_provider
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on           = [data.talos_cluster_health.this]
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = openstack_networking_port_v2.cp_ports[0].all_fixed_ips[0]
  endpoint             = local.talos_endpoints[0]
}
