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

variable "people_file" {
  description = "File with the people and their projects, relative to this folder."
  type        = string
  default     = "people.yaml"
}

variable "sign_in_link_ttl" {
  description = "How long a new person's sign-in link works."
  type        = string
  default     = "168h"
}
