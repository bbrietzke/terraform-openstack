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