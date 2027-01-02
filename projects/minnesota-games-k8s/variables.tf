variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml. Its credential must belong to project_name."
  type        = string
  default     = "minnesota-games"
}

variable "project_name" {
  description = "The project the cluster belongs to. projects/minnesota-games creates it."
  type        = string
  default     = "minnesota-games"
}

variable "cluster_name" {
  description = "Name of the cluster. The same as cluster.name and clusterID in the Argo CD repository. Changing it replaces the cluster."
  type        = string
  default     = "minnesota-games"
}

# ------------------------------------------------------------------------------
# Nodes. The tier "homelab" has room for 5 servers, 10 vCPUs and 20 GB of memory. These
# use 3 servers, 6 vCPUs and all 20 GB. Both of its floating IPs are for the cluster's APIs.
# ------------------------------------------------------------------------------
variable "control_plane_count" {
  description = "Number of control plane nodes: 1, 3 or 5. With 1, the cluster can't be changed while that node is down, but Mastodon keeps running."
  type        = number
  default     = 1
}

variable "control_plane_flavor" {
  description = "Flavor of the control plane nodes."
  type        = string
  default     = "t3.medium"
}

variable "worker_count" {
  description = "Number of workers."
  type        = number
  default     = 2
}

variable "worker_flavor" {
  description = "Flavor of the workers."
  type        = string
  default     = "t3.large"
}

# ------------------------------------------------------------------------------
# Chart versions
# ------------------------------------------------------------------------------
variable "cinder_csi_version" {
  description = "Version of the openstack-cinder-csi chart. Only used for the first install: Argo CD upgrades it."
  type        = string
  default     = "2.37.1"
}

variable "argocd_version" {
  description = "Version of the argo-cd chart. Terraform upgrades Argo CD, which can't install itself."
  type        = string
  default     = "10.20.12"
}

variable "argocd_apps_version" {
  description = "Version of the argocd-apps chart, which makes the root Application."
  type        = string
  default     = "2.0.10"
}

variable "root_app" {
  description = "How much of the repository Argo CD deploys: \"off\" (nothing), \"manual\" (lists the components, you start them) or \"auto\" (all of them, and every later change in apps/)."
  type        = string
  default     = "auto"

  validation {
    condition     = contains(["off", "manual", "auto"], var.root_app)
    error_message = "root_app must be \"off\", \"manual\" or \"auto\"."
  }
}
