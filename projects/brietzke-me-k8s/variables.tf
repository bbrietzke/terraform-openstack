variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml. Its credential must belong to project_name."
  type        = string
  default     = "brietzke-me"
}

variable "project_name" {
  description = "The project the cluster belongs to. projects/brietzke-me creates it."
  type        = string
  default     = "brietzke-me"
}

variable "network_name" {
  description = "The project's network. projects/brietzke-me creates it."
  type        = string
  default     = "brietzke-me"
}

# The tier "standard" has room for 10 servers, 24 vCPUs and 48 GB of memory
variable "control_plane_count" {
  description = "Number of control plane nodes: 1, 3 or 5."
  type        = number
  default     = 3
}

variable "control_plane_flavor" {
  description = "Flavor of the control plane nodes."
  type        = string
  default     = "t3.medium"
}

variable "worker_count" {
  description = "Number of workers."
  type        = number
  default     = 3
}

variable "worker_flavor" {
  description = "Flavor of the workers."
  type        = string
  default     = "t3.large"
}

variable "cluster_credential_id" {
  description = "ID of the application credential the cluster uses for load balancers and volumes."
  type        = string
}

variable "cluster_credential_secret" {
  description = "Secret of that application credential."
  type        = string
  sensitive   = true
}

variable "cluster_name" {
  description = "Name of the cluster. The same as cluster.name and clusterID in the Argo CD repository. Changing it replaces the cluster."
  type        = string
  default     = "brietzke-me"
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

# ------------------------------------------------------------------------------
# The repository Argo CD deploys
# ------------------------------------------------------------------------------
variable "repo_url" {
  description = "The Argo CD repository. Its apps/ directory has one Application for each component."
  type        = string
  default     = "https://gitlab.faultycloud.cloud/brietzke-me/argocd.git"
}

variable "repo_username" {
  description = "Username of a GitLab deploy token with the scope read_repository."
  type        = string
}

variable "repo_password" {
  description = "That deploy token."
  type        = string
  sensitive   = true
}

variable "root_app" {
  description = <<-EOT
    How much of the repository Argo CD deploys.
      "off":    nothing. Argo CD only runs.
      "manual": it lists the components, and you choose which ones to start.
      "auto":   all of them, and every later change in apps/.
    Before "auto", or before you start postgresql: follow "Rebuilding from this cluster's backups" in
    components/postgresql/README.md, or the new database can't be restored from the backup.
  EOT
  type        = string
  default     = "off"

  validation {
    condition     = contains(["off", "manual", "auto"], var.root_app)
    error_message = "root_app must be \"off\", \"manual\" or \"auto\"."
  }
}
