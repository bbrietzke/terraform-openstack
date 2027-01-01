variable "secrets" {
  description = "Secrets to save in Barbican, as name = value. The names are shown in plans; the values aren't, but they are in the state file."
  type        = map(string)
  sensitive   = true

  validation {
    condition     = alltrue([for name, value in var.secrets : trimspace(name) != "" && length(value) > 0])
    error_message = "Every secret needs a name and a value."
  }
}
