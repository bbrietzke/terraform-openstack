variable "network_name" {
  description = "Name of the network."
  type        = string
  default     = null
}

variable "network_subnet_cidr" {
  description = "CIDR of the network subnet."
  type        = string
  default     = null
}

variable "network_nameservers" {
  description = "DNS servers advertised on the network subnet."
  type        = list(string)
  default     = ["192.168.3.1"]
}

variable "project_id" {
  description = "Project ID to create the network in."
  type        = string
}

variable "external_network" {
  description = "External network to connect to."
  type        = string
  default     = null
}

variable "allowed_ciders" {
  description = "List of CIDRs allowed to access the network."
  type        = list(string)
  default     = ["192.168.0.0/16", "172.16.0.0/12"]
}