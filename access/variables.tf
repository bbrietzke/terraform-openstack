# ------------------------------------------------------------------------------
# People and projects
# ------------------------------------------------------------------------------
variable "users" {
  description = "People, keyed by username. disabled blocks someone everywhere and keeps their accounts; removing the entry deletes the accounts."
  type = map(object({
    first_name = string
    last_name  = string
    email      = string
    gitlab     = optional(bool, true) # false: no GitLab account
    disabled   = optional(bool, false)
  }))
  default = {}

  validation {
    condition     = alltrue([for name in keys(var.users) : can(regex("^[a-z0-9]([a-z0-9._-]*[a-z0-9])?$", name))])
    error_message = "Usernames may only contain lower-case letters, digits, dots, underscores and hyphens, and must start and end with a letter or digit."
  }
}

variable "projects" {
  description = "OpenStack projects, keyed by name, with their members and optionally a GitLab group."
  type = map(object({
    description = optional(string, "")
    existing    = optional(bool, false) # true: made elsewhere, only manage its members
    subnet_cidr = optional(string)      # adds a network and router

    members     = optional(map(string), {}) # username = member, reader or admin
    allow_admin = optional(bool, false)     # admin reaches the whole cloud

    gitlab = optional(object({
      path           = optional(string)          # default: the project's name
      existing       = optional(bool, false)     # true: made elsewhere, only add members
      members        = optional(map(string), {}) # username = access level
      existing_users = optional(map(string), {}) # accounts that are not in users
      repositories = optional(map(object({
        description = optional(string, "")
        visibility  = optional(string)
        template_id = optional(number)
        readme      = optional(bool, true)
      })), {})
    }))
  }))
  default = {}

  validation {
    condition     = alltrue(flatten([for p in var.projects : [for name in keys(p.members) : contains(keys(var.users), name)]]))
    error_message = "Every member of a project must be in users."
  }

  validation {
    condition     = alltrue(flatten([for p in var.projects : [for role in values(p.members) : contains(["member", "reader", "admin"], role)]]))
    error_message = "A member's role must be member, reader or admin."
  }

  validation {
    condition     = alltrue([for p in var.projects : p.allow_admin || !contains(values(p.members), "admin")])
    error_message = "admin gives power over the whole cloud, not only the project. Use member, or set allow_admin = true on the project if that is what you want."
  }

  validation {
    condition     = alltrue([for p in var.projects : p.subnet_cidr == null || (!p.existing && can(cidrsubnet(p.subnet_cidr, 1, 1)))])
    error_message = "subnet_cidr must be a valid range such as 10.0.5.0/24, and can't be set on a project with existing = true."
  }

  validation {
    condition = alltrue(flatten([for p in var.projects : [
      for name in keys(try(p.gitlab.members, {})) : try(var.users[name].gitlab, false)
    ]]))
    error_message = "Every GitLab member must be in users, without gitlab = false. Accounts made elsewhere go in existing_users."
  }

  validation {
    condition = alltrue(flatten([for p in var.projects : [
      for level in concat(values(try(p.gitlab.members, {})), values(try(p.gitlab.existing_users, {}))) :
      contains(["guest", "planner", "reporter", "developer", "maintainer", "owner"], level)
    ]]))
    error_message = "GitLab access levels must be guest, planner, reporter, developer, maintainer or owner."
  }

  validation {
    condition = alltrue([
      for p in var.projects : !try(p.gitlab.existing, false) || length(p.gitlab.repositories) + length(p.gitlab.existing_users) == 0
    ])
    error_message = "For a GitLab group with existing = true, manage repositories and existing_users where the group is made."
  }
}

variable "admin_groups" {
  description = "Groups that get the admin role on every project made here, so that the cloud's administrators can open them. They must exist in Keystone and Pocket ID."
  type        = set(string)
  default     = ["openstack-admins"]
}

variable "sign_in_code_ttl" {
  description = "How long a new person's one-time sign-in link works, at most 744h."
  type        = string
  default     = "168h"
}

# ------------------------------------------------------------------------------
# Services
# ------------------------------------------------------------------------------
variable "pocketid_url" {
  description = "Address of Pocket ID."
  type        = string
  default     = "https://login.faultycloud.xyz"
}

variable "pocketid_api_token" {
  description = "Pocket ID API key with the scopes users:read, users:write, users:login-codes, groups:read and groups:write."
  type        = string
  sensitive   = true
}

variable "gitlab_login_group" {
  description = "Pocket ID group that may sign in to GitLab. It already exists."
  type        = string
  default     = "gitlab_users"
}

variable "gitlab_url" {
  description = "Address of the GitLab server."
  type        = string
  default     = "https://gitlab.faultycloud.cloud"
}

variable "gitlab_admin_token" {
  description = "Personal access token of a GitLab administrator, with the api scope."
  type        = string
  sensitive   = true
}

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

variable "external_network" {
  description = "Name of the external network that new projects' routers connect to."
  type        = string
  default     = "public"
}
