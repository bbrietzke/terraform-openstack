variable "project_id" {
  description = "ID of the Bitwarden Secrets Manager project to save the secrets in. It is in the address bar when the project is open."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.project_id))
    error_message = "project_id must be an ID such as 01234567-89ab-cdef-0123-456789abcdef, not the project's name."
  }
}

variable "secrets" {
  description = "Secrets to save in Bitwarden, as name = value. The names are shown in plans; the values aren't, but they are in the state file."
  type        = map(string)
  sensitive   = true

  validation {
    condition     = alltrue([for name, value in var.secrets : trimspace(name) != "" && length(value) > 0])
    error_message = "Every secret needs a name and a value."
  }
}
