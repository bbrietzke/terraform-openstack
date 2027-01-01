  variable "project_id" {
    description = "The project to limit."
    type        = string
  }

  variable "tier" {
    description = "The service tier: homelab, standard or large."
    type        = string
    default     = "homelab"

    validation {
      condition     = contains(keys(local.tiers), var.tier)
      error_message = "tier must be one of: ${join(", ", keys(local.tiers))}."
    }
  }