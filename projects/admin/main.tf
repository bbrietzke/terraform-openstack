# The admin project was made when the cloud was installed: take it over, don't create it
import {
  to = module.tenant.openstack_identity_project_v3.this
  id = "b06fbb3152ef43e1b9b49e9bd7941af3"
}

module "tenant" {
  source = "../../modules/v2/tenant"

  project_name         = "admin"
  project_description  = "Bootstrap project for initializing the cloud."
  create_members_group = false # its members could change the public network and shared images
}

data "openstack_networking_network_v2" "public" {
  name     = "public"
  external = true
}

module "network" {
  source = "../../modules/v2/network"

  network_name      = var.network_name
  tenant_id         = module.tenant.project_id
  subnet_cidr       = var.subnet_cidr
  public_network_id = data.openstack_networking_network_v2.public.id
}

# Key pairs belong to a user, not a project. All Terraform here runs as the same
# user, so this one key pair works for the servers in every project.
resource "openstack_compute_keypair_v2" "terraform" {
  name       = "terraform"
  public_key = trimspace(file(pathexpand(var.public_key_file)))
}
