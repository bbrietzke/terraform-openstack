variable "cluster_name" {
  description = "Cluster name, used to tag the volumes Cinder CSI creates. Must be unique per project."
  type        = string
  default     = "platform"
}

# ------------------------------------------------------------------------------
# Chart versions
# ------------------------------------------------------------------------------
variable "cloud_provider_openstack_version" {
  description = "Version of the openstack-cinder-csi chart."
  type        = string
  default     = "2.37.1"
}

variable "argocd_version" {
  description = "Version of the argo-cd chart."
  type        = string
  default     = "10.20.12"
}

variable "argocd_apps_version" {
  description = "Version of the argocd-apps chart. Only used when argocd_repo_url is set."
  type        = string
  default     = "2.0.10"
}

# ------------------------------------------------------------------------------
# Argo CD
# ------------------------------------------------------------------------------
variable "argocd_repo_url" {
  description = "Git repository holding the Argo CD Application manifests (app of apps). Null installs Argo CD without any applications."
  type        = string
  default     = null
}

variable "argocd_repo_path" {
  description = "Directory in argocd_repo_url that contains the Application manifests."
  type        = string
  default     = "apps"
}

variable "argocd_repo_revision" {
  description = "Branch, tag or commit of argocd_repo_url to track."
  type        = string
  default     = "HEAD"
}
