# Secrets in Barbican, OpenStack's key store.
#
# Barbican saves a secret in the project that the provider is logged in to, and
# has no setting for another one. Give this module a provider for the right project:
#
#   provider "openstack" {
#     alias = "tenant"
#     cloud = "brietzke-me" # in clouds.yaml
#   }
#
#   module "secrets" {
#     source    = "../../modules/v2/secrets"
#     providers = { openstack = openstack.tenant }
#     secrets   = var.secrets
#   }
resource "openstack_keymanager_secret_v1" "this" {
  # Only the names: for_each doesn't accept sensitive values
  for_each = nonsensitive(toset(keys(var.secrets)))

  name                 = each.key
  payload              = var.secrets[each.key]
  payload_content_type = "text/plain"
}
