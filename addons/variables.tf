variable "cluster_name" {
  description = "Cluster name, used to tag and name the OpenStack resources the add-ons create. Must be unique per project."
  type        = string
  default     = "platform"
}

# ------------------------------------------------------------------------------
# OpenStack
# ------------------------------------------------------------------------------
variable "openstack_auth_url" {
  description = "Keystone URL used from inside the cluster. Must match the endpoint's TLS certificate."
  type        = string
  default     = "https://console.faultycloud.cloud:5000/v3"
}

variable "openstack_region" {
  description = "OpenStack region."
  type        = string
  default     = "HOME"
}

variable "openstack_user" {
  description = "Existing user that Terraform authenticates as. The add-ons' application credential belongs to this user."
  type        = string
  default     = "admin"
}

variable "floating_ip_pool" {
  description = "External network that LoadBalancer services get their floating IPs from."
  type        = string
  default     = "public"
}

# ------------------------------------------------------------------------------
# Chart versions
# ------------------------------------------------------------------------------
variable "cloud_provider_openstack_version" {
  description = "Version of the openstack-cloud-controller-manager and openstack-cinder-csi charts."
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
