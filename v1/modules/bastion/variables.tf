variable "name" {
  description = "Name of the server and its security group. Servers it may reach join the group \"from-NAME\"."
  type        = string
  default     = "bastion"
}

# ------------------------------------------------------------------------------
# Server
# ------------------------------------------------------------------------------
variable "image_name" {
  description = "Glance image name of an Ubuntu release, with or without its -YYYYMMDD build date."
  type        = string
}

variable "flavor_name" {
  description = "Nova flavor name. The smallest one is usually enough."
  type        = string
}

variable "boot_volume_size" {
  description = "Boot from a new Cinder volume of this size in GB. Needed when the image is larger than the flavor's disk. Null boots from the flavor's own disk."
  type        = number
  default     = null
}

variable "key_pair" {
  description = "Nova key pair allowed to log in."
  type        = string
}

variable "ssh_user" {
  description = "The image's default user, and the only one allowed to log in."
  type        = string
  default     = "ubuntu"
}

# ------------------------------------------------------------------------------
# Networking
# ------------------------------------------------------------------------------
variable "network_id" {
  description = "UUID of the private network the bastion gives access to."
  type        = string
}

variable "subnet_id" {
  description = "UUID of the subnet to allocate the bastion's address from. It must be attached to a router on the external network."
  type        = string
}

variable "floating_ip_pool" {
  description = "External network name to allocate the bastion's floating IP from."
  type        = string
}

variable "ssh_allowed_cidrs" {
  description = "Networks that may connect to the bastion over SSH."
  type        = list(string)
}

variable "wireguard_allowed_cidrs" {
  description = "Networks that may connect to WireGuard (UDP 51820). Empty leaves WireGuard out. Tunnels are set up by hand, see README.md."
  type        = list(string)
  default     = []
}
