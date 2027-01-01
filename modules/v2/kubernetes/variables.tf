# ------------------------------------------------------------------------------
# Cluster
# ------------------------------------------------------------------------------
variable "cluster_name" {
  description = "Name of the cluster. Unique in the OpenStack project, and the same as cluster.name and clusterID in the Argo CD repository."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,30}$", var.cluster_name))
    error_message = "cluster_name must be up to 31 lowercase letters, digits and dashes, and start with a letter."
  }
}

variable "talos_version" {
  description = "Talos Linux version of the nodes. Uses the newest image called talos-<version>-<date>. Upgrade running nodes with talosctl upgrade, not by changing this."
  type        = string
  default     = "1.15.0"

  validation {
    condition     = can(regex("^1\\.(1[4-9]|[2-9][0-9])\\.[0-9]+$", var.talos_version))
    error_message = "talos_version must be 1.14.0 or later, without a v, such as 1.15.0."
  }
}

variable "kubernetes_version" {
  description = "Kubernetes version. Both talos_version and cilium_version must support it (Cilium 1.20: 1.33 to 1.36). Changing it upgrades a running cluster in place, one minor version at a time."
  type        = string
  default     = "1.36.8"
}

# ------------------------------------------------------------------------------
# Nodes
# ------------------------------------------------------------------------------
variable "control_plane_count" {
  description = "Number of control plane nodes: 1, 3 or 5. Each one needs a compute host of its own."
  type        = number
  default     = 3

  validation {
    condition     = contains([1, 3, 5], var.control_plane_count)
    error_message = "control_plane_count must be 1, 3 or 5: etcd needs a majority."
  }
}

variable "control_plane_flavor" {
  description = "Nova flavor of the control plane nodes."
  type        = string
  default     = "t3.medium"
}

variable "worker_count" {
  description = "Number of worker nodes."
  type        = number
  default     = 3

  validation {
    condition     = var.worker_count >= 1 && floor(var.worker_count) == var.worker_count
    error_message = "worker_count must be a whole number of at least 1."
  }
}

variable "max_workers_per_host" {
  description = "Most workers on one compute host. Changing it replaces all workers."
  type        = number
  default     = 2
}

variable "worker_flavor" {
  description = "Nova flavor of the workers."
  type        = string
  default     = "t3.large"
}

# ------------------------------------------------------------------------------
# Network
# ------------------------------------------------------------------------------
variable "network_id" {
  description = "UUID of the project's network."
  type        = string
}

variable "subnet_id" {
  description = "UUID of the subnet the nodes get their addresses from. It must be connected to a router."
  type        = string
}

variable "public_network_name" {
  description = "External network for floating IPs. The cluster uses two: one for the Kubernetes API, and one for the Talos API on the first control plane node. Each load balancer needs one more."
  type        = string
  default     = "public"
}

variable "allowed_cidrs" {
  description = "Networks that can reach the Kubernetes API (6443) and the Talos API (50000)."
  type        = list(string)
  default     = ["192.168.0.0/16"]
}

variable "pod_cidr" {
  description = "Range for pods. Each node gets a /25 of it. Only takes effect when the cluster is created."
  type        = string
  default     = "10.244.0.0/16"

  validation {
    condition     = try(cidrsubnet(var.pod_cidr, 0, 0) == var.pod_cidr && tonumber(split("/", var.pod_cidr)[1]) <= 20, false)
    error_message = "pod_cidr must be an IPv4 network address with a prefix of at most /20, such as 10.244.0.0/16."
  }
}

variable "service_cidr" {
  description = "Range for Kubernetes services. Only takes effect when the cluster is created."
  type        = string
  default     = "10.96.0.0/16"

  validation {
    condition     = try(cidrsubnet(var.service_cidr, 0, 0) == var.service_cidr && tonumber(split("/", var.service_cidr)[1]) >= 12 && tonumber(split("/", var.service_cidr)[1]) <= 24, false)
    error_message = "service_cidr must be an IPv4 network address from /12 to /24, such as 10.96.0.0/16."
  }
}

# ------------------------------------------------------------------------------
# OpenStack, from inside the cluster
# ------------------------------------------------------------------------------
variable "cloud_credential" {
  description = "Application credential the cluster uses for load balancers and volumes. Give the cluster one of its own, limited to its project. It is installed when the cluster is created: to replace it later, change the Secret kube-system/cloud-config."
  type = object({
    id     = string
    secret = string
  })
  sensitive = true
}

variable "openstack_auth_url" {
  description = "Keystone's address, as the cluster reaches it."
  type        = string
  default     = "https://console.faultycloud.xyz:5000/v3"
}

# ------------------------------------------------------------------------------
# Installed while the cluster starts. Only used when it is created: afterwards,
# Argo CD or Helm upgrades them.
# ------------------------------------------------------------------------------
variable "cilium_version" {
  description = "Cilium version. Must support kubernetes_version."
  type        = string
  default     = "1.20.6"
}

variable "cilium_cli_version" {
  description = "Tag of the quay.io/cilium/cilium-cli image that installs Cilium."
  type        = string
  default     = "v0.20.3"
}

variable "cloud_controller_manager_version" {
  description = "Version of the openstack-cloud-controller-manager chart. The same as in the Argo CD repository."
  type        = string
  default     = "2.37.1"
}

variable "helm_version" {
  description = "Tag of the docker.io/alpine/helm image that installs the cloud controller manager."
  type        = string
  default     = "4.3.3"
}
