# The OpenStack project of minnesota.games, a Mastodon server for gamers in Minnesota.
# Its Kubernetes cluster is in projects/minnesota-games-k8s: apply this first.
module "tenant" {
  source = "../../modules/v2/tenant"

  project_name        = "minnesota-games"
  project_description = "Mastodon community for gamers in Minnesota."
}

module "tiers" {
  source = "../../modules/v2/tiers"

  project_id = module.tenant.tenant_id
  tier       = "homelab"
}

data "openstack_networking_network_v2" "public" {
  name     = "public"
  external = true
}

module "network" {
  source = "../../modules/v2/network"

  network_name      = var.network_name
  tenant_id         = module.tenant.tenant_id
  subnet_cidr       = var.subnet_cidr
  public_network_id = data.openstack_networking_network_v2.public.id
}

# Lets Terraform's account work in this project. Servers and volumes always go into the project
# of the credential that creates them, so the cluster has one of its own (clouds.yaml: minnesota-games).
data "openstack_identity_user_v3" "terraform" {
  name = "admin"
}

data "openstack_identity_role_v3" "member" {
  name = "member"
}

resource "openstack_identity_role_assignment_v3" "terraform" {
  user_id    = data.openstack_identity_user_v3.terraform.id
  project_id = module.tenant.tenant_id
  role_id    = data.openstack_identity_role_v3.member.id
}

# The project's manager, by name. openstack-admins gives the same role, but only to people
# who signed in through Pocket ID. Not "admin": that role counts for the whole cloud.
data "openstack_identity_user_v3" "manager" {
  name = var.manager_user
}

data "openstack_identity_role_v3" "manager" {
  name = "manager"
}

resource "openstack_identity_role_assignment_v3" "manager" {
  user_id    = data.openstack_identity_user_v3.manager.id
  project_id = module.tenant.tenant_id
  role_id    = data.openstack_identity_role_v3.manager.id
}
