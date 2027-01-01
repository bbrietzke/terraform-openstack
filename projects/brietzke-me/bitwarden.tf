# The same secrets in Bitwarden Secrets Manager, where the cluster reads them (external-secrets).
# Bitwarden allows only a few requests per second and the provider doesn't wait, so run plan and apply
# with -parallelism=1. After "429 Too Many Requests", run it again: it continues where it stopped.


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
