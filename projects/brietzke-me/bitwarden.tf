# The same secrets in Bitwarden Secrets Manager, where the cluster reads them (external-secrets).
# Bitwarden allows only a few requests per second and the provider doesn't wait, so run plan and apply
# with -parallelism=1. After "429 Too Many Requests", run it again: it continues where it stopped.
variable "bitwarden_organization_id" {
  description = "ID of the Bitwarden organization."
  type        = string
  default     = "86103964-cfc9-4e0b-91d9-b50f00d96755"
}

variable "bitwarden_project_id" {
  description = "ID of the Bitwarden Secrets Manager project for brietzke-me."
  type        = string
  default     = "936609dd-73ff-4227-bf0d-b53000becffe"
}

variable "bitwarden_access_token" {
  description = "Access token of the machine account that can read and write the project. Every plan here needs it."
  type        = string
  sensitive   = true
}

provider "bitwarden-secrets" {
  api_url         = "https://api.bitwarden.com"
  identity_url    = "https://identity.bitwarden.com"
  organization_id = var.bitwarden_organization_id
  access_token    = var.bitwarden_access_token
}

module "bitwarden" {
  source     = "../../modules/v2/bitwarden"
  project_id = var.bitwarden_project_id
  secrets    = var.secrets
}
