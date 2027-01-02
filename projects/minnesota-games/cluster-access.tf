# The cluster's own account in OpenStack. It can only work in this project.
#
# An application credential belongs to the user that makes it, so the account makes its own.
resource "random_password" "cluster" {
  length  = 40
  special = false
}

resource "openstack_identity_user_v3" "cluster" {
  name                                  = "minnesota-games-k8s"
  description                           = "The Kubernetes cluster of minnesota-games"
  default_project_id                    = module.tenant.tenant_id
  password                              = random_password.cluster.result
  ignore_change_password_upon_first_use = true
  ignore_password_expiry                = true
}

resource "openstack_identity_role_assignment_v3" "cluster" {
  user_id    = openstack_identity_user_v3.cluster.id
  project_id = module.tenant.tenant_id
  role_id    = data.openstack_identity_role_v3.member.id
}

provider "openstack" {
  alias            = "cluster"
  auth_url         = var.openstack_auth_url
  region           = "HOME"
  user_name        = openstack_identity_user_v3.cluster.name
  password         = random_password.cluster.result
  tenant_id        = openstack_identity_role_assignment_v3.cluster.project_id
  user_domain_name = "Default"
}

# For volumes and load balancers
resource "openstack_identity_application_credential_v3" "cluster" {
  provider = openstack.cluster

  name        = "minnesota-games-k8s"
  description = "Cloud controller manager and Cinder CSI"
  roles       = ["member", "reader"] # member includes reader, and OpenStack lists both
}

# For External Secrets Operator: it can only read secrets
resource "openstack_identity_application_credential_v3" "external_secrets" {
  provider = openstack.cluster

  name        = "minnesota-games-external-secrets"
  description = "External Secrets Operator reads Barbican"
  roles       = ["member", "reader"] # member includes reader, and OpenStack lists both

  access_rules {
    service = "key-manager"
    method  = "GET"
    path    = "/v1/secrets"
  }

  access_rules {
    service = "key-manager"
    method  = "GET"
    path    = "/v1/secrets/**"
  }
}
