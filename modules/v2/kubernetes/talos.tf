locals {
  api_private_ip = openstack_networking_port_v2.api.all_fixed_ips[0]
  api_public_ip  = openstack_networking_floatingip_v2.api.address
  talos_ip       = openstack_networking_floatingip_v2.talos.address

  control_plane_ips = [for port in openstack_networking_port_v2.control_plane : port.all_fixed_ips[0]]
  worker_ips        = [for port in openstack_networking_port_v2.worker : port.all_fixed_ips[0]]

  # ----------------------------------------------------------------------------
  # Every node
  # ----------------------------------------------------------------------------
  node_patches = [
    yamlencode({
      apiVersion           = "v1alpha1"
      kind                 = "KubeNetworkConfig"
      podSubnets           = [var.pod_cidr]
      serviceSubnets       = [var.service_cidr]
      nodeCIDRMaskSizeIPv4 = 25 # room for 124 pods, more than the kubelet's limit of 110
    }),
    # The kubelets ask the cluster for their certificates, so that metrics-server
    # can check them. Argo CD's kubelet-serving-cert-approver approves those.
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeletConfig"
      extraArgs  = { rotate-server-certificates = true }
    }),
    # Nodes accept no pods until the cloud controller manager has set them up
    yamlencode({
      cluster = { externalCloudProvider = { enabled = true } }
    }),
  ]

  # ----------------------------------------------------------------------------
  # Control plane nodes
  # ----------------------------------------------------------------------------
  control_plane_patches = [
    # Share the address of the Kubernetes API
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "DHCPv4Config"
      name       = "eth0"
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "Layer2VIPConfig"
      name       = local.api_private_ip
      link       = "eth0"
    }),
    # Names the certificates are valid for
    yamlencode({
      apiVersion    = "v1alpha1"
      kind          = "KubeAPIServerConfig"
      certExtraSANs = [local.api_private_ip, local.api_public_ip, local.talos_ip]
    }),
    yamlencode({
      machine = { certSANs = [local.api_public_ip, local.talos_ip] }
    }),
    # Cilium replaces Flannel and kube-proxy
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeFlannelCNIConfig"
      "$patch"   = "delete"
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeProxyConfig"
      enabled    = false
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeInlineManifestConfig"
      name       = "cilium-install"
      manifest = templatefile("${path.module}/templates/cilium-install.yaml.tftpl", {
        cilium_version     = var.cilium_version
        cilium_cli_version = var.cilium_cli_version
      })
    }),
    # Load balancers, and the nodes' details from OpenStack
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeInlineManifestConfig"
      name       = "ccm-install"
      manifest = templatefile("${path.module}/templates/ccm-install.yaml.tftpl", {
        cluster_name        = var.cluster_name
        cloud_config_base64 = base64encode(local.cloud_config)
        chart_version       = var.cloud_controller_manager_version
        helm_version        = var.helm_version
      })
    }),
  ]

  cloud_config = templatefile("${path.module}/templates/cloud.conf.tftpl", {
    auth_url            = var.openstack_auth_url
    region              = data.openstack_identity_auth_scope_v3.current.region
    credential_id       = var.cloud_credential.id
    credential_secret   = var.cloud_credential.secret
    floating_network_id = data.openstack_networking_network_v2.public.id
  })
}

data "openstack_identity_auth_scope_v3" "current" {
  name = "current"
}

# The cluster's certificates and keys. They are in the state: losing it means
# losing access to the cluster.
resource "talos_machine_secrets" "this" {}

data "talos_machine_configuration" "control_plane" {
  cluster_name = var.cluster_name
  machine_type = "controlplane"
  # This address goes into the kubeconfig, so it must work from outside
  cluster_endpoint   = "https://${local.api_public_ip}:6443"
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  talos_version      = "v${var.talos_version}"
  kubernetes_version = var.kubernetes_version
  config_patches     = concat(local.node_patches, local.control_plane_patches)
}

data "talos_machine_configuration" "worker" {
  cluster_name       = var.cluster_name
  machine_type       = "worker"
  cluster_endpoint   = "https://${local.api_private_ip}:6443"
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  talos_version      = "v${var.talos_version}"
  kubernetes_version = var.kubernetes_version
  config_patches     = local.node_patches
}

# ------------------------------------------------------------------------------
# Start the cluster. There is no talos_cluster_health here: it runs on every plan,
# and waits for certificates that nothing approves until Argo CD runs.
# ------------------------------------------------------------------------------
resource "talos_cluster" "this" {
  depends_on = [openstack_compute_instance_v2.control_plane]

  node                 = local.control_plane_ips[0]
  endpoint             = local.talos_ip
  control_plane_nodes  = local.control_plane_ips
  kubernetes_version   = var.kubernetes_version
  client_configuration = talos_machine_secrets.this.client_configuration
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on = [talos_cluster.this]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = local.control_plane_ips[0]
  endpoint             = local.talos_ip
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = [local.talos_ip, local.api_public_ip]
  nodes                = local.control_plane_ips
}
