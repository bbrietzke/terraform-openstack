variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml. Its credential must belong to project_name."
  type        = string
  default     = "minnesota-games"
}

variable "project_name" {
  description = "The project the servers belong to. projects/minnesota-games creates it."
  type        = string
  default     = "minnesota-games"
}

variable "network_name" {
  description = "The project's network. projects/minnesota-games creates it."
  type        = string
  default     = "minnesota-games"
}

variable "public_key_file" {
  description = "SSH public key that gives access to new servers."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

# ------------------------------------------------------------------------------
# Servers. The tier "homelab" has room for 5 servers, 10 vCPUs, 20 GB of memory
# and 250 GB of volumes. These use 3 servers, 8 vCPUs, 14 GB and 70 GB.
# ------------------------------------------------------------------------------
variable "mastodon_flavor" {
  description = "Flavor of the Mastodon server."
  type        = string
  default     = "c5.xlarge"
}

variable "db_flavor" {
  description = "Flavor of the PostgreSQL server. PostgreSQL's memory settings are for 4 GB."
  type        = string
  default     = "t3.medium"
}

variable "valkey_flavor" {
  description = "Flavor of the Valkey server. Valkey's memory limit is for 2 GB."
  type        = string
  default     = "t3.small"
}

variable "db_volume_size" {
  description = "Size in GB of the volume holding the database."
  type        = number
  default     = 50
}

# ------------------------------------------------------------------------------
# Mastodon
# ------------------------------------------------------------------------------
variable "domain" {
  description = "Part of every member's address (@name@domain). NEVER change it after the first start."
  type        = string
  default     = "minnesota.games"
}

variable "media_domain" {
  description = "Address of the uploaded files. Not the same as domain, so that files can't use its cookies."
  type        = string
  default     = "files.minnesota.games"
}

variable "mastodon_version" {
  description = "Version for the first start. After that, upgrade on the server with mastodon-upgrade."
  type        = string
  default     = "v5.0.4"

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.mastodon_version))
    error_message = "mastodon_version must look like v5.0.4."
  }
}

variable "cloudflare_tunnel_token" {
  description = "Token of the Cloudflare tunnel for minnesota.games. Its own tunnel, not the one of brietzke.me."
  type        = string
  sensitive   = true
}

variable "s3" {
  description = "Ceph's S3: where uploaded files go. The README has the commands that make the user and the bucket."
  type = object({
    endpoint   = optional(string, "https://s3.faultycloud.xyz")
    bucket     = optional(string, "minnesota-games-media")
    access_key = string
    secret_key = string
  })
  sensitive = true
}

variable "cloudflare_email_token" {
  description = "Cloudflare API token with Account / Email Sending / Edit. Without working mail, nobody can confirm an account."
  type        = string
  sensitive   = true
}

variable "mail_from" {
  description = "Sender of Mastodon's mail. Its domain must be set up in Cloudflare's Email Sending."
  type        = string
  default     = "Minnesota Games <notifications@minnesota.games>"
}

variable "backup" {
  description = "S3 on the NAS, for the nightly database backup. The key may only use this bucket."
  type = object({
    endpoint   = optional(string, "http://192.168.1.19:30292")
    bucket     = optional(string, "backup-minnesota-games")
    access_key = string
    secret_key = string
  })
  sensitive = true
}
