# Secrets in Barbican, for this project. bitwarden.tf saves the same ones in Bitwarden.
variable "secrets" {
  description = "Secrets to save in Barbican, as name = value."
  type        = map(string)
  default     = {}
  sensitive   = true
}

# Barbican saves secrets in the project of the login, so this needs the project's own
provider "openstack" {
  alias = "tenant"
  cloud = "brietzke-me"
}

module "secrets" {
  source    = "../../modules/v2/secrets"
  providers = { openstack = openstack.tenant }
  secrets   = var.secrets
}

output "secret_refs" {
  description = "Address of each secret in Barbican, by name."
  value       = module.secrets.secret_refs
}
