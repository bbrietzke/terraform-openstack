# ------------------------------------------------------------------------------
# Pod and Service IP Ranges, Pod Limit
# ------------------------------------------------------------------------------
# The controller manager gives each node a slice of pod_cidr, and the CNI assigns
# pod IPs from it.
locals {
  pod_cidr_size     = tonumber(split("/", var.pod_cidr)[1])
  service_cidr_size = tonumber(split("/", var.service_cidr)[1])
  max_nodes         = floor(pow(2, var.node_pod_cidr_size - local.pod_cidr_size))

  # Four addresses are not available to pods: the first and last, and the two
  # Cilium uses for itself on each node
  max_pods_per_slice = pow(2, 32 - var.node_pod_cidr_size) - 4

  # Two ranges overlap if they are the same network at the shorter prefix length
  shared_prefix_size = min(local.pod_cidr_size, local.service_cidr_size)
  pod_service_overlap = (
    cidrhost("${split("/", var.pod_cidr)[0]}/${local.shared_prefix_size}", 0) ==
    cidrhost("${split("/", var.service_cidr)[0]}/${local.shared_prefix_size}", 0)
  )

  # Needed on every node: the kubelet derives the cluster DNS address from the
  # service range. Talos before v1.14
  cluster_network_patches_legacy = [
    yamlencode({
      cluster = {
        network = {
          podSubnets     = [var.pod_cidr]
          serviceSubnets = [var.service_cidr]
        }
      }
      machine = {
        kubelet = {
          extraConfig = {
            maxPods = var.max_pods
          }
        }
      }
    })
  ]

  # Talos v1.14 and later
  cluster_network_patches_multi_doc = [
    yamlencode({
      apiVersion     = "v1alpha1"
      kind           = "KubeNetworkConfig"
      podSubnets     = [var.pod_cidr]
      serviceSubnets = [var.service_cidr]
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeletConfig"
      config = {
        maxPods = var.max_pods
      }
    }),
  ]

  # Control plane nodes only. Talos before v1.14
  node_cidr_patches_legacy = [
    yamlencode({
      cluster = {
        controllerManager = {
          extraArgs = {
            node-cidr-mask-size = tostring(var.node_pod_cidr_size)
          }
        }
      }
    })
  ]

  # Talos v1.14 and later
  node_cidr_patches_multi_doc = [
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeControllerManagerConfig"
      extraArgs = {
        node-cidr-mask-size = tostring(var.node_pod_cidr_size)
      }
    })
  ]

  cluster_network_patches = local.talos_multi_doc_config ? local.cluster_network_patches_multi_doc : local.cluster_network_patches_legacy
  node_cidr_patches       = local.talos_multi_doc_config ? local.node_cidr_patches_multi_doc : local.node_cidr_patches_legacy
}
