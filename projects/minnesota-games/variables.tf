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
