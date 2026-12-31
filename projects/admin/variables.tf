variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml."
  type        = string
  default     = "openstack"
}

variable "pocketid_api_token" {
  description = "Pocket ID API key. The tenant module needs the provider, but nothing is made in Pocket ID for this project."
  type        = string
  sensitive   = true
  default     = "unused"
}

variable "network_name" {
  description = "Name of the network. VMs on the one called platform get DNS names (dns_networks in faultycloud-openstack)."
  type        = string
  default     = "platform"
}

variable "subnet_cidr" {
  description = "Range of the network's subnet."
  type        = string
  default     = "10.0.0.0/24"
}
