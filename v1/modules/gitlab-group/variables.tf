# ------------------------------------------------------------------------------
# Group
# ------------------------------------------------------------------------------
variable "path" {
  description = "Group path, as it appears in URLs."
  type        = string
}

variable "name" {
  description = "Display name of the group. Null uses the path."
  type        = string
  default     = null
}

variable "description" {
  description = "Description of the group."
  type        = string
  default     = ""
}

variable "visibility" {
  description = "Who can see the group and, unless they say otherwise, its repositories: private, internal (any signed-in user) or public."
  type        = string
  default     = "private"

  validation {
    condition     = contains(["private", "internal", "public"], var.visibility)
    error_message = "visibility must be private, internal or public."
  }
}

variable "parent_id" {
  description = "ID of the parent group, to create a subgroup. Null creates a top-level group."
  type        = number
  default     = null
}

# ------------------------------------------------------------------------------
# Members
# ------------------------------------------------------------------------------
variable "users" {
  description = "Accounts to create and add to the group, keyed by username. Removing one deletes the account."
  type = map(object({
    name         = string
    email        = string
    access_level = optional(string, "developer")
    admin        = optional(bool, false)
  }))
  default = {}

  validation {
    condition     = alltrue([for u in var.users : contains(["guest", "planner", "reporter", "developer", "maintainer", "owner"], u.access_level)])
    error_message = "access_level must be guest, planner, reporter, developer, maintainer or owner."
  }
}

variable "existing_users" {
  description = "Accounts that already exist to add to the group: username or email address to access level. Removing one only ends the membership. The account that Terraform signs in with is always an owner."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for level in var.existing_users : contains(["guest", "planner", "reporter", "developer", "maintainer", "owner"], level)])
    error_message = "Access levels must be guest, planner, reporter, developer, maintainer or owner."
  }
}

variable "members" {
  description = "Accounts that the calling configuration manages, keyed by username. Unlike existing_users, they can be created in the same apply. Removing one only ends the membership."
  type = map(object({
    user_id      = number
    access_level = string
  }))
  default = {}

  validation {
    condition     = alltrue([for m in var.members : contains(["guest", "planner", "reporter", "developer", "maintainer", "owner"], m.access_level)])
    error_message = "access_level must be guest, planner, reporter, developer, maintainer or owner."
  }
}

# ------------------------------------------------------------------------------
# Repositories
# ------------------------------------------------------------------------------
variable "repositories" {
  description = "Repositories to create in the group, keyed by path. template_id is the project ID of a repository to copy; without it, the repository starts with only a README, or completely empty if readme is false."
  type = map(object({
    description = optional(string, "")
    visibility  = optional(string)
    template_id = optional(number)
    readme      = optional(bool, true)
  }))
  default = {}
}

variable "archive_repositories_on_destroy" {
  description = "Archive repositories that are removed from the configuration instead of deleting them."
  type        = bool
  default     = true
}
