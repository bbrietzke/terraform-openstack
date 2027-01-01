variable "name" {
  description = "Name of the group, usually the tenant's project name. It is part of the address of every repository and image in it."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?$", var.name))
    error_message = "Use lowercase letters, digits and hyphens, starting and ending with a letter or digit."
  }
}

variable "description" {
  description = "What the group is for."
  type        = string
  default     = ""
}

variable "visibility" {
  description = "Who can see the group: public (anyone who can reach GitLab), internal (anyone signed in) or private (members only). Its repositories can be more restricted, but not less."
  type        = string
  default     = "public"

  validation {
    condition     = contains(["public", "internal", "private"], var.visibility)
    error_message = "visibility must be public, internal or private."
  }
}

variable "shared_runners_minutes_limit" {
  description = "Minutes of CI/CD the group can use each month on shared runners. 0 is unlimited; null uses GitLab's own default. Only a GitLab administrator can set it."
  type        = number
  default     = 50

  validation {
    condition     = var.shared_runners_minutes_limit == null ? true : var.shared_runners_minutes_limit >= 0 && floor(var.shared_runners_minutes_limit) == var.shared_runners_minutes_limit
    error_message = "shared_runners_minutes_limit must be a whole number, 0 or more, or null."
  }
}

variable "forks" {
  description = "Repositories to copy into the group, such as platform/argocd. Each one keeps its name. After that, the copy belongs to the group: Terraform doesn't change its settings or contents."
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for repo in var.forks : can(regex("^[^/ ]+(/[^/ ]+)+$", repo))])
    error_message = "Write each repository with its group, such as platform/argocd."
  }

  validation {
    condition     = length(distinct([for repo in var.forks : basename(repo)])) == length(var.forks)
    error_message = "Two of the repositories have the same name, and a group can hold only one."
  }
}
