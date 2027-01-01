variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml."
  type        = string
  default     = "openstack"
}

variable "network_name" {
  description = "Name of the network. VMs on the one called platform get DNS names (dns_networks in faultycloud-openstack)."
  type        = string
  default     = "brietzke-me"
}

variable "subnet_cidr" {
  description = "Range of the network's subnet."
  type        = string
  default     = "10.0.1.0/26"
}

variable "public_key_file" {
  description = "SSH public key that gives access to new servers."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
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

variable "console_user" {
  description = "Pocket ID username. Sign in to the console once before the first apply."
  type        = string
  default     = "bbrietzke"
}

variable "bitwarden_organization_id" {
  description = "ID of the Bitwarden organization."
  type        = string
  default     = "86103964-cfc9-4e0b-91d9-b50f00d96755"
}

variable "bitwarden_project_id" {
  description = "ID of the Bitwarden Secrets Manager project for brietzke-me."
  type        = string
  default     = "936609dd-73ff-4227-bf0d-b53000becffe"
}

variable "bitwarden_access_token" {
  description = "Access token of the machine account that can read and write the project. Every plan here needs it."
  type        = string
  sensitive   = true
}