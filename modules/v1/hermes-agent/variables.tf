variable "name" {
  description = "Name of the server, its security group and its data volume."
  type        = string
  default     = "hermes"
}

# ------------------------------------------------------------------------------
# Server
# ------------------------------------------------------------------------------
variable "image_name" {
  description = "Glance image name of an Ubuntu release, with or without its -YYYYMMDD build date."
  type        = string
}

variable "flavor_name" {
  description = "Nova flavor name. Hermes itself needs about 2 GB of memory; the Docker terminal backend gives each sandbox up to 5 GB more."
  type        = string
}

variable "boot_volume_size" {
  description = "Boot from a new Cinder volume of this size in GB. Needed when the image is larger than the flavor's disk. Null boots from the flavor's own disk."
  type        = number
  default     = null
}

variable "key_pair" {
  description = "Nova key pair allowed to log in as the image's default user."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Networking
# ------------------------------------------------------------------------------
variable "network_id" {
  description = "UUID of the network to attach the server to. It needs a route to the internet: Hermes downloads its runtime at first boot and calls the model provider."
  type        = string
}

variable "subnet_id" {
  description = "UUID of the subnet to allocate the server's address from."
  type        = string
}

variable "security_group_ids" {
  description = "Extra security groups for the server, such as the bastion module's from_bastion_security_group_id for SSH."
  type        = list(string)
  default     = []
}

variable "floating_ip_pool" {
  description = "External network name to allocate a floating IP from. Null gives none; the messaging platforms and model providers need only outgoing connections."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Storage
# ------------------------------------------------------------------------------
variable "data_volume_size" {
  description = "Size in GB of the Cinder volume holding /var/lib/hermes: the installation, memories, skills, sessions and pairings. It is kept when the server is rebuilt. Null keeps everything on the boot disk, so a rebuild starts from nothing."
  type        = number
  default     = 20
}

variable "data_volume_type" {
  description = "Cinder volume type of the data volume. Null uses the default type."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Hermes Agent
# ------------------------------------------------------------------------------
variable "hermes_version" {
  description = "Release tag of Hermes Agent to install, from https://github.com/NousResearch/hermes-agent/releases. Changing it does not touch a running server: see README.md."
  type        = string
  default     = "v1.0.8"

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.hermes_version))
    error_message = "hermes_version must be a release tag such as v1.0.8."
  }
}

variable "model" {
  description = "Model Hermes uses. provider is a Hermes provider name such as openrouter, anthropic, openai-api or custom; name is that provider's model ID; base_url is needed only for custom (an OpenAI-compatible endpoint)."
  type = object({
    provider = string
    name     = string
    base_url = optional(string)
  })

  validation {
    condition     = var.model.provider != "custom" || var.model.base_url != null
    error_message = "model.base_url is required when model.provider is \"custom\"."
  }
}

variable "environment" {
  description = "Values for Hermes's .env file: model provider keys (OPENROUTER_API_KEY, ANTHROPIC_API_KEY, ...), messaging tokens (TELEGRAM_BOT_TOKEN, DISCORD_BOT_TOKEN, SLACK_BOT_TOKEN, SLACK_APP_TOKEN) and who may talk to it (TELEGRAM_ALLOWED_USERS, ...). See README.md."
  type        = map(string)
  default     = {}
  sensitive   = true

  validation {
    condition     = alltrue([for k, v in var.environment : can(regex("^[A-Z][A-Z0-9_]*$", k)) && !can(regex("[\\n\\r']", v))])
    error_message = "environment keys must be UPPER_SNAKE_CASE, and values may not contain line breaks or single quotes."
  }

  validation {
    condition     = !contains(keys(var.environment), "API_SERVER_KEY") && !contains(keys(var.environment), "API_SERVER_HOST") && !contains(keys(var.environment), "API_SERVER_PORT") && !contains(keys(var.environment), "API_SERVER_ENABLED")
    error_message = "The API_SERVER_* settings come from the api_server variable, not environment."
  }

  validation {
    condition     = lookup(var.environment, "GATEWAY_ALLOW_ALL_USERS", "false") != "true" && lookup(var.environment, "DISCORD_ALLOW_ALL_USERS", "false") != "true"
    error_message = "GATEWAY_ALLOW_ALL_USERS and DISCORD_ALLOW_ALL_USERS let anyone who finds the bot use it. List the users in TELEGRAM_ALLOWED_USERS (and the like) instead, or approve them with hermes pairing approve."
  }
}

variable "api_server" {
  description = "Hermes's OpenAI-compatible API (/v1/chat/completions, /v1/responses, ...) and its /health check. With no allowed_cidrs or allowed_security_group_ids it listens on the server itself only."
  type = object({
    enabled                    = optional(bool, true)
    port                       = optional(number, 8642)
    allowed_cidrs              = optional(list(string), [])
    allowed_security_group_ids = optional(list(string), [])
  })
  default = {}
}

variable "terminal_backend" {
  description = "Where the agent runs commands: \"local\" (as the hermes user on the server) or \"docker\" (in a container per session; Docker is installed)."
  type        = string
  default     = "local"

  validation {
    condition     = contains(["local", "docker"], var.terminal_backend)
    error_message = "terminal_backend must be \"local\" or \"docker\"."
  }
}

variable "install_browser" {
  description = "Install Hermes's Chromium browser tools. Left out by default: they are large, and the agent's web search and fetch tools work without them."
  type        = bool
  default     = false
}

variable "block_metadata" {
  description = "Stop the agent, and any command it runs, from reaching the OpenStack metadata service, which serves this server's user data with every key above in it."
  type        = bool
  default     = true
}

# ------------------------------------------------------------------------------
# What this agent is for
# ------------------------------------------------------------------------------
variable "instructions" {
  description = "Hermes's SOUL.md: who the agent is and how it works. Null keeps Hermes's own. Written again on every rebuild."
  type        = string
  default     = null
}

variable "managed_config" {
  description = "Settings for /etc/hermes/config.yaml, in the shape of Hermes's config.yaml. They override the agent's own config.yaml, and only root can change them. No secrets: every user on the server can read the file."
  type        = any
  default     = {}
}

variable "packages" {
  description = "Extra Ubuntu packages, such as command-line clients the agent uses."
  type        = list(string)
  default     = []
}

variable "scripts" {
  description = "Commands to install in /usr/local/bin: name => content."
  type        = map(string)
  default     = {}
}

variable "files" {
  description = "Files in the hermes user's home directory, readable only by it: relative path => content. For credentials that commands need, since Hermes hides .env from the commands it runs."
  type        = map(string)
  default     = {}
  sensitive   = true

  validation {
    condition     = alltrue([for path in keys(var.files) : can(regex("^[A-Za-z0-9._/-]+$", path)) && !startswith(path, "/") && !strcontains(path, "..")])
    error_message = "files paths must be relative to the home directory and use only letters, digits, dots, dashes, underscores and slashes."
  }
}

variable "git_repos" {
  description = "Git repositories the agent can read but not change, in /srv/hermes/NAME, updated every hour. deploy_key is a private SSH key, readable only by root on the server."
  type = map(object({
    url        = string
    deploy_key = optional(string)
  }))
  default   = {}
  sensitive = true
}

variable "webhook" {
  description = "Hermes's webhook listener. Its routes go in managed_config (platforms.webhook.extra.routes) and share the key in the webhook_secret output."
  type = object({
    enabled       = optional(bool, false)
    port          = optional(number, 8644)
    allowed_cidrs = optional(list(string), [])
  })
  default = {}
}
