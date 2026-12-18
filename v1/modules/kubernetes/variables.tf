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
# Cloud Provider
# ------------------------------------------------------------------------------
variable "external_cloud_provider" {
  description = "Prepare nodes for an external cloud controller manager. Nodes stay tainted, and CoreDNS pending, until one is installed, so the module then only waits for Talos and not for Kubernetes. Only takes effect when nodes are created."
  type        = bool
  default     = false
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
  default     = "1.20.5"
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
  default     = "m1.medium"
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
  default     = "m1.large"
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
