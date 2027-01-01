variable "names" {
  description = "Names of the servers to create. All of them get the same configuration."
  type        = set(string)
}

variable "image_name" {
  description = "Glance image name, with or without its -YYYYMMDD build date. Without the date, the newest build is used. Existing servers are not replaced when a newer build appears."
  type        = string
}

variable "flavor_name" {
  description = "Nova flavor name."
  type        = string
}

variable "user_data" {
  description = "First-boot configuration, run by cloud-init (Linux). See README.md for the accepted formats. Changes do not affect existing servers."
  type        = string
  default     = null
  sensitive   = true
}

variable "network_id" {
  description = "UUID of the network to attach the servers to."
  type        = string
}

variable "subnet_id" {
  description = "UUID of the subnet to allocate the servers' addresses from."
  type        = string
}

variable "security_group_ids" {
  description = "UUIDs of the security groups applied to the servers."
  type        = list(string)
}

variable "data_volumes" {
  description = "Extra Cinder volumes for each server, keyed by a short name. They are kept when a server is replaced. They arrive unformatted: format and mount them in user_data."
  type = map(object({
    size = number
    type = optional(string)
  }))
  default = {}
}

variable "random_tag" {
  description = "Add a random tag to the server names."
  type        = bool
  default     = false
}

variable "floating_ip" {
  description = "Allocate a floating IP for each server."
  type        = bool
  default     = false
}

variable "key_pair" {
  description = "Name of an existing key pair."
  type        = string
  default     = "terraform"
}

variable "tenant_id" {
  description = "The project to create the servers in."
  type        = string
}