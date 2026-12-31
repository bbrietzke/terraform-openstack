
variable "network_name" {
  description = "The name of the network to create."
  type        = string
}

variable "tenant_id" {
  description = "The ID of the tenant to create the network in."
  type        = string
}

variable "subnet_cidr" {
  description = "The CIDR of the subnet to create."
  type        = string
}

variable "public_network_id" {
  description = "The ID of the public network to create the router gateway on."
  type        = string
}

variable "network_nameservers" {
  description = "DNS servers advertised on the network subnet."
  type        = list(string)
  default     = ["192.168.3.1"]
}

