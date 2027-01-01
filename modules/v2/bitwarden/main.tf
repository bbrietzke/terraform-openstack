# Secrets in Bitwarden Secrets Manager, in a project that already exists: the
# provider can't create one. Its machine account needs "Can read, write" on it.
#
#   provider "bitwarden-secrets" {
#     api_url         = "https://api.bitwarden.com"
#     identity_url    = "https://identity.bitwarden.com"
#     organization_id = var.bitwarden_organization_id
#     access_token    = var.bitwarden_access_token
#   }
#
#   module "bitwarden" {
#     source     = "../../modules/v2/bitwarden"
#     project_id = var.bitwarden_project_id
#     secrets    = var.secrets
#   }
#
# Bitwarden allows several secrets with the same name. A name that is already there
# gets a second secret, and external-secrets then fails to look it up.
resource "bitwarden-secrets_secret" "this" {
  # Only the names: for_each doesn't accept sensitive values
  for_each = nonsensitive(toset(keys(var.secrets)))

  key        = each.key
  value      = var.secrets[each.key]
  note       = "Managed by Terraform"
  project_id = var.project_id
}
