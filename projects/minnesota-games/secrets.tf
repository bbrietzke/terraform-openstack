# Secrets in Barbican. External Secrets Operator copies them into the cluster.
#
# One Barbican secret for each Kubernetes Secret, named <namespace>/<secret>, with all its keys as
# JSON. The cluster looks them up by name: Barbican gives a secret a new ID when its value changes.

# Barbican saves secrets in the project of the login, so this needs the project's own
provider "openstack" {
  alias = "tenant"
  cloud = "minnesota-games"
}

module "secrets" {
  source    = "../../modules/v2/secrets"
  providers = { openstack = openstack.tenant }
  secrets   = { for name, values in var.secrets : name => jsonencode(values) }
}
