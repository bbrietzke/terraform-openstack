module "tenant" {
  source = "../../modules/v2/tenant"

  project_name        = "brietzke-me"
  project_description = "Personal Project."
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

# Key pairs belong to a user, not a project. All Terraform here runs as the same
# user, so this one key pair works for the servers in every project.
resource "openstack_compute_keypair_v2" "terraform" {
  name       = "brietzke-me"
  public_key = trimspace(file(pathexpand(var.public_key_file)))
}

module "gitlab" {
  source = "../../modules/v2/gitlab"

  name        = "brietzke-me"
  description = "Personal project."

  # Unlimited build minutes
  shared_runners_minutes_limit = 0
}

data "openstack_identity_user_v3" "console" {
  name = var.console_user
}

resource "openstack_compute_keypair_v2" "console" {
  name       = "brietzke-me-console"
  user_id    = data.openstack_identity_user_v3.console.id
  public_key = openstack_compute_keypair_v2.terraform.public_key
}

module "tiers" {
  source = "../../modules/v2/tiers"

  project_id = module.tenant.tenant_id
  tier       = "standard"
}

# Lets Terraform's account work in this project. Servers and volumes always go into the project
# of the credential that creates them, so the cluster has one of its own (clouds.yaml: brietzke-me).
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
