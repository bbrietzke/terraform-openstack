# ------------------------------------------------------------------------------
# Servers
# ------------------------------------------------------------------------------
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

variable "os_type" {
  description = "\"linux\" or \"windows\". Null detects it from the image's os_type and os_distro properties."
  type        = string
  default     = null

  validation {
    condition     = var.os_type == null ? true : contains(["linux", "windows"], var.os_type)
    error_message = "os_type must be \"linux\", \"windows\" or null."
  }
}

variable "anti_affinity" {
  description = "Server group policy for spreading the servers over compute hosts: \"anti-affinity\" (required), \"soft-anti-affinity\" (preferred) or null (none)."
  type        = string
  default     = null

  validation {
    condition     = var.anti_affinity == null ? true : contains(["anti-affinity", "soft-anti-affinity"], var.anti_affinity)
    error_message = "anti_affinity must be \"anti-affinity\", \"soft-anti-affinity\" or null."
  }
}

# ------------------------------------------------------------------------------
# First-boot configuration and access
# ------------------------------------------------------------------------------
variable "user_data" {
  description = "First-boot configuration, run by cloud-init (Linux) or cloudbase-init (Windows). See README.md for the accepted formats. Changes do not affect existing servers."
  type        = string
  default     = null
  sensitive   = true
}

variable "key_pair" {
  description = "Nova key pair. Linux: allows SSH login. Windows: must be RSA, and is used to decrypt the generated administrator password."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Networking
# ------------------------------------------------------------------------------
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

variable "floating_ip_pool" {
  description = "External network name to allocate a floating IP from for each server. Null gives no floating IPs."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Storage
# ------------------------------------------------------------------------------
variable "boot_volume_size" {
  description = "Boot from a new Cinder volume of this size in GB, deleted with the server. Null boots from the flavor's own disk."
  type        = number
  default     = null
}

variable "data_volumes" {
  description = "Extra Cinder volumes for each server, keyed by a short name. They are kept when a server is replaced. They arrive unformatted: format and mount them in user_data."
  type = map(object({
    size = number
    type = optional(string)
  }))
  default = {}
}
