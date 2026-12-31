resource "random_string" "router_name" {
  length  = 8
  special = false
  upper   = false
}

resource "openstack_networking_network_v2" "local_network" {
  name           = var.network_name
  admin_state_up = true
  tenant_id      = var.tenant_id
}

resource "openstack_networking_subnet_v2" "local_subnet" {
  name            = "${var.network_name}-subnet-${replace(var.subnet_cidr, "/", "-")}"
  network_id      = openstack_networking_network_v2.local_network.id
  ip_version      = 4
  enable_dhcp     = true
  dns_nameservers = var.network_nameservers
  cidr            = var.subnet_cidr
  tenant_id       = var.tenant_id
}

resource "openstack_networking_router_v2" "local_router" {
  name                = "${var.network_name}-router-${random_string.router_name.result}"
  admin_state_up      = true
  external_network_id = var.public_network_id
  tenant_id           = var.tenant_id
}

resource "openstack_networking_router_interface_v2" "local_router_interface" {
  router_id = openstack_networking_router_v2.local_router.id
  subnet_id = openstack_networking_subnet_v2.local_subnet.id
}



