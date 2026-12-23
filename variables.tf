variable "os_cloud" {
  description = "Name of the cloud entry in clouds.yaml. Leave null to use OS_* environment variables."
  type        = string
  default     = null
}

variable "os_region" {
  description = "OpenStack region."
  type        = string
  default     = null
}

# ---------------------------------------------------------------------------
# Public (external / provider) network
# ---------------------------------------------------------------------------
variable "public_physical_network" {
  description = "Neutron physical network label mapped to the real-world uplink (see bridge_mappings / flat_networks in the ML2 config)."
  type        = string
  default     = "physnet1"
}

variable "public_network_type" {
  description = "Provider network type for the public network: flat or vlan."
  type        = string
  default     = "flat"

  validation {
    condition     = contains(["flat", "vlan"], var.public_network_type)
    error_message = "public_network_type must be \"flat\" or \"vlan\"."
  }
}

variable "public_segmentation_id" {
  description = "VLAN ID for the public network (only used when public_network_type = vlan)."
  type        = number
  default     = null
}

variable "public_subnet_cidr" {
  description = "CIDR of the real-world network the public network is attached to."
  type        = string
}

variable "public_gateway_ip" {
  description = "Upstream gateway IP on the real-world network."
  type        = string
}

variable "public_allocation_pool" {
  description = "Range of addresses OpenStack may hand out on the public network (router gateways / floating IPs)."
  type = object({
    start = string
    end   = string
  })
}

variable "public_dns_nameservers" {
  description = "DNS servers advertised on the public subnet."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Platform (tenant) network
# ---------------------------------------------------------------------------
variable "platform_subnetpool_prefix" {
  description = "Prefix of the subnet pool backing the platform network."
  type        = string
  default     = "10.0.0.0/24"
}

variable "platform_subnet_cidr" {
  description = "CIDR of the platform subnet, carved from the platform subnet pool."
  type        = string
  default     = "10.0.0.0/27"
}

variable "platform_dns_nameservers" {
  description = "DNS servers advertised on the platform subnet."
  type        = list(string)
  default     = []
}

# ---------------------------------------------------------------------------
# Kubernetes
# ---------------------------------------------------------------------------
variable "kubernetes_enabled" {
  description = "Whether to create the Kubernetes cluster in kubernetes.tf. Setting this to false destroys the cluster; destroy addons/ first."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Compute
# ---------------------------------------------------------------------------
variable "ssh_public_key_file" {
  description = "SSH public key installed on Linux servers."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

# ---------------------------------------------------------------------------
# GitLab
# ---------------------------------------------------------------------------
variable "gitlab_hostname" {
  description = "DNS name of GitLab. Its A record must point to the floating IP in the gitlab output."
  type        = string
  default     = "gitlab.faultycloud.cloud"
}

variable "gitlab_data_volume_size" {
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
  description = "Cloudflare API token with Zone / DNS / Edit on the GitLab domain only. The server uses it to get and renew its Let's Encrypt certificate."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{20,}$", var.cloudflare_dns_token))
    error_message = "cloudflare_dns_token does not look like a Cloudflare API token."
  }
}

variable "gitlab_runner_token" {
  description = "Runner authentication token (glrt-...) from Admin > CI/CD > Runners > Create instance runner. Null creates no runner."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.gitlab_runner_token == null ? true : startswith(var.gitlab_runner_token, "glrt-")
    error_message = "gitlab_runner_token must start with \"glrt-\"."
  }
}

# ---------------------------------------------------------------------------
# hermes-sre
# ---------------------------------------------------------------------------
variable "discord_bot_token" {
  description = "Token of the Discord bot the SRE agent answers as. Null creates no agent."
  type        = string
  default     = null
  sensitive   = true
}

variable "discord_channel_id" {
  description = "Discord channel for the SRE agent's reports and questions. It answers in no other channel."
  type        = string
  default     = ""

  validation {
    condition     = can(regex("^([0-9]{15,22})?$", var.discord_channel_id))
    error_message = "discord_channel_id must be a numeric channel ID (Developer Mode > Copy Channel ID)."
  }
}

variable "discord_allowed_users" {
  description = "Discord user IDs that may talk to the SRE agent."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for id in var.discord_allowed_users : can(regex("^[0-9]{15,22}$", id))])
    error_message = "discord_allowed_users must be numeric user IDs (Developer Mode > Copy User ID)."
  }
}

variable "hermes_sre_grafana_token" {
  description = "Token of a Grafana service account with the Viewer role, for reading logs."
  type        = string
  default     = null
  sensitive   = true
}

variable "hermes_sre_deploy_key" {
  description = "Private SSH key of a read-only deploy key on the faultycloud-openstack repository."
  type        = string
  default     = null
  sensitive   = true
}

variable "hermes_sre_model" {
  description = "Ollama model the SRE agent uses. It needs tool support and a 64K context."
  type        = string
  default     = "gpt-oss:latest"
}

variable "alertmanager_ip" {
  description = "Address Alertmanager sends from (os-extra00)."
  type        = string
  default     = "192.168.3.204"
}
