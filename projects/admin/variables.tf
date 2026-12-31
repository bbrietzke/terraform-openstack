variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml."
  type        = string
  default     = "openstack"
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

variable "public_key_file" {
  description = "SSH public key that gives access to new servers."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "gitlab_hostname" {
  description = "DNS name of GitLab. The cloud's DNS makes it from the server's name."
  type        = string
  default     = "gitlab.faultycloud.cloud"
}

variable "gitlab_volume_size" {
  description = "Size in GB of the volume holding GitLab's repositories, uploads and settings."
  type        = number
  default     = 100
}

variable "gitlab_db_volume_size" {
  description = "Size in GB of the volume holding GitLab's database."
  type        = number
  default     = 50
}

variable "cloudflare_dns_token" {
  description = "Cloudflare API token with Zone / DNS / Edit on the GitLab domain only, in terraform.tfvars. The server uses it to get and renew its Let's Encrypt certificate."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{20,}$", var.cloudflare_dns_token))
    error_message = "cloudflare_dns_token does not look like a Cloudflare API token."
  }
}
