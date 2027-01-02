variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml. It needs the administrator's credential."
  type        = string
  default     = "openstack"
}

variable "network_name" {
  description = "Name of the network."
  type        = string
  default     = "minnesota-games"
}

variable "subnet_cidr" {
  description = "Range of the network's subnet."
  type        = string
  default     = "10.0.1.64/26"
}

variable "manager_user" {
  description = "Pocket ID username of the project's manager. Sign in to the console once before the first apply."
  type        = string
  default     = "bbrietzke"
}

variable "openstack_auth_url" {
  description = "Keystone's address."
  type        = string
  default     = "https://console.faultycloud.xyz:5000/v3"
}

variable "gitlab_url" {
  description = "Address of GitLab's API."
  type        = string
  default     = "https://gitlab.faultycloud.cloud/api/v4/"
}

variable "gitlab_token" {
  description = "Access token of a GitLab administrator with the scope api."
  type        = string
  sensitive   = true
}

variable "secrets" {
  description = "Secrets for the cluster, as <namespace>/<secret> = { key = value }. They are in secrets.auto.tfvars, which git ignores."
  type        = map(map(string))
  sensitive   = true
}
