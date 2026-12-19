# ------------------------------------------------------------------------------
# Cluster Identity & Versions
# ------------------------------------------------------------------------------
variable "cluster_name" {
  description = "Name of the Talos Kubernetes cluster, used for resource naming and Talos cluster identity."
  type        = string
}

variable "talos_version" {
  description = "Talos Linux version of talos_image_id. Used to generate compatible machine configs. Upgrade running nodes with talosctl upgrade."
  type        = string
  default     = "v1.14.8"
}

variable "kubernetes_version" {
  description = "Kubernetes version to deploy. Must be supported by both talos_version (1.14 supports 1.32-1.37) and cilium_version. Changing it upgrades a running cluster in place, one minor version at a time."
  type        = string
  default     = "1.36.8"
}

# ------------------------------------------------------------------------------
# Networking & Endpoints
# ------------------------------------------------------------------------------
variable "network_id" {
  description = "UUID of the OpenStack Neutron network where cluster ports will be attached."
  type        = string
}

variable "subnet_id" {
  description = "UUID of the OpenStack Neutron subnet for allocating fixed IPs to cluster nodes."
  type        = string
}

variable "floating_ip_pool" {
  description = "External network name for allocating Floating IPs: one for the Kubernetes API VIP and one per control plane node for the Talos API. Set to null only if Terraform runs somewhere that can reach the private node IPs."
  type        = string
  default     = null
}

variable "allowed_api_cidrs" {
  description = "List of CIDRs permitted to access the Kubernetes API (6443) and Talos API (50000)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ------------------------------------------------------------------------------
# Cluster-Internal Networking
# ------------------------------------------------------------------------------
variable "pod_cidr" {
  description = "IPv4 range for pod IPs, divided into one slice per node (see node_pod_cidr_size). Must not overlap service_cidr, the node network or anything pods need to reach. Only takes effect when the cluster is created."
  type        = string
  default     = "10.244.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.pod_cidr)) && try(cidrsubnet(var.pod_cidr, 0, 0) == var.pod_cidr, false)
    error_message = "pod_cidr must be an IPv4 network address in CIDR notation, such as 10.244.0.0/16."
  }
}

variable "node_pod_cidr_size" {
  description = "Prefix length of the slice of pod_cidr given to each node. Must fit max_pods: 24 allows up to 252 pods, 25 up to 124, 26 up to 60 and 27 up to 28. Only takes effect when the cluster is created."
  type        = number
  default     = 25

  validation {
    condition     = var.node_pod_cidr_size >= 16 && var.node_pod_cidr_size <= 28 && floor(var.node_pod_cidr_size) == var.node_pod_cidr_size
    error_message = "node_pod_cidr_size must be a whole number from 16 to 28."
  }
}

variable "max_pods" {
  description = "Most pods the kubelet runs on each node, control plane nodes included. Pods on the host network count too. Must fit in node_pod_cidr_size. Only takes effect when nodes are created."
  type        = number
  default     = 110

  validation {
    condition     = var.max_pods >= 1 && floor(var.max_pods) == var.max_pods
    error_message = "max_pods must be a whole number of at least 1."
  }
}

variable "service_cidr" {
  description = "IPv4 range for Kubernetes service IPs (ClusterIPs). Must not overlap pod_cidr, the node network or anything pods need to reach. Only takes effect when the cluster is created."
  type        = string
  default     = "10.96.0.0/12"

  validation {
    condition     = can(cidrnetmask(var.service_cidr)) && try(cidrsubnet(var.service_cidr, 0, 0) == var.service_cidr && tonumber(split("/", var.service_cidr)[1]) >= 12 && tonumber(split("/", var.service_cidr)[1]) <= 28, false)
    error_message = "service_cidr must be an IPv4 network address in CIDR notation, from /12 to /28, such as 10.96.0.0/12."
  }
}

# ------------------------------------------------------------------------------
# Cloud Provider
# ------------------------------------------------------------------------------
variable "external_cloud_provider" {
  description = "Install the OpenStack cloud controller manager, which provides node metadata and LoadBalancer services. Nodes stay tainted until it runs, shortly after the module finishes: the module then only waits for Talos and not for Kubernetes. The provider needs password credentials of a user who may assign roles. Only takes effect when the cluster is created."
  type        = bool
  default     = false
}

variable "openstack_auth_url" {
  description = "Keystone URL used from inside the cluster. Must match the endpoint's TLS certificate. Required when external_cloud_provider is true."
  type        = string
  default     = null
}

variable "cloud_controller_manager_version" {
  description = "Version of the openstack-cloud-controller-manager chart installed at bootstrap. Upgrade running clusters with Helm or Argo CD, not by changing this."
  type        = string
  default     = "2.37.1"
}

variable "helm_version" {
  description = "Tag of the docker.io/alpine/helm image used by the cloud controller manager's install Job."
  type        = string
  default     = "4.3.3"
}

# ------------------------------------------------------------------------------
# CNI
# ------------------------------------------------------------------------------
variable "cni" {
  description = "CNI to deploy: \"cilium\" (replaces kube-proxy) or \"flannel\" (Talos default, with kube-proxy). Only takes effect when the cluster is created."
  type        = string
  default     = "cilium"

  validation {
    condition     = contains(["cilium", "flannel"], var.cni)
    error_message = "cni must be either \"cilium\" or \"flannel\"."
  }
}

variable "cilium_version" {
  description = "Cilium version installed at bootstrap. Must support kubernetes_version (1.20 supports Kubernetes 1.33-1.36). Upgrade running clusters with Helm or the Cilium CLI, not by changing this."
  type        = string
  default     = "1.20.6"
}

variable "cilium_cli_version" {
  description = "Tag of the quay.io/cilium/cilium-cli image used by the install Job."
  type        = string
  default     = "v0.20.3"
}

# ------------------------------------------------------------------------------
# Compute & Node Sizing
# ------------------------------------------------------------------------------
variable "talos_image_id" {
  description = "Glance image UUID of the pre-uploaded OpenStack Talos Linux image."
  type        = string
}

variable "control_plane_count" {
  description = "Number of control plane nodes (must be an odd number like 1, 3, or 5 for etcd quorum)."
  type        = number
  default     = 3

  validation {
    condition     = var.control_plane_count >= 1 && var.control_plane_count % 2 == 1
    error_message = "control_plane_count must be an odd number (1, 3, 5, etc.) to maintain etcd quorum."
  }
}

variable "control_plane_flavor" {
  description = "OpenStack Nova flavor name or ID for control plane instances."
  type        = string
  default     = "t3.large"
}

variable "control_plane_anti_affinity" {
  description = "Server group policy for control plane nodes. \"anti-affinity\" requires a separate compute host for each node; \"soft-anti-affinity\" only prefers it."
  type        = string
  default     = "anti-affinity"

  validation {
    condition     = contains(["anti-affinity", "soft-anti-affinity"], var.control_plane_anti_affinity)
    error_message = "control_plane_anti_affinity must be \"anti-affinity\" or \"soft-anti-affinity\"."
  }
}

variable "worker_count" {
  description = "Number of worker nodes to provision."
  type        = number
  default     = 2
}

variable "worker_flavor" {
  description = "OpenStack Nova flavor name or ID for worker instances."
  type        = string
  default     = "t3.xlarge"
}

# ------------------------------------------------------------------------------
# Talos Machine Configuration Patches
# ------------------------------------------------------------------------------
variable "control_plane_config_patches" {
  description = "List of YAML configuration patches applied specifically to control plane nodes."
  type        = list(string)
  default     = []
}

variable "worker_config_patches" {
  description = "List of YAML configuration patches applied specifically to worker nodes."
  type        = list(string)
  default     = []
}
