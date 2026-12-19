resource "random_string" "router_name" {
  length  = 8
  special = false
  upper   = false
}

resource "random_string" "subnetpool_name" {
  length  = 4
  special = false
  upper   = false
}

locals {
  all_subnets = [
    for i in range(pow(2, 1)) : cidrsubnet(var.network_subnet_cidr, 1, i)
  ]
}

resource "openstack_networking_network_v2" "local_network" {
  name           = var.network_name
  admin_state_up = true
  tenant_id      = var.project_id
}

resource "openstack_networking_subnetpool_v2" "local_subnetpool" {
  name       = "${var.network_name}-subnetpool-${random_string.subnetpool_name.result}"
  prefixes   = [var.network_subnet_cidr]
  ip_version = 4
}

resource "openstack_networking_subnet_v2" "local_subnet" {
  for_each = toset(local.all_subnets)

  name            = "${var.network_name}-subnet-${replace(each.key, "/", "-")}"
  network_id      = openstack_networking_network_v2.local_network.id
  subnetpool_id   = openstack_networking_subnetpool_v2.local_subnetpool.id
  ip_version      = 4
  enable_dhcp     = true
  dns_nameservers = var.network_nameservers
  cidr            = each.value
  tenant_id       = var.project_id
}

resource "openstack_networking_router_v2" "local_router" {
  name                = "${var.network_name}-router-${random_string.router_name.result}"
  admin_state_up      = true
  external_network_id = var.external_network
  tenant_id           = var.project_id
}

# Every subnet must be attached to the router: Neutron may place a port on any
# subnet of the network, and a port on an unattached subnet cannot get a
# floating IP ("External network ... is not reachable from subnet", HTTP 404).
#
# The first subnet (lowest CIDR, as values() orders by key) keeps its original
# resource address so existing deployments are not torn down; the rest are
# attached below.
locals {
  primary_subnet = sort(local.all_subnets)[0]
}

resource "openstack_networking_router_interface_v2" "local_router_interface" {
  router_id = openstack_networking_router_v2.local_router.id
  subnet_id = openstack_networking_subnet_v2.local_subnet[local.primary_subnet].id
}

resource "openstack_networking_router_interface_v2" "local_router_interface_extra" {
  for_each = toset([for cidr in local.all_subnets : cidr if cidr != local.primary_subnet])

  router_id = openstack_networking_router_v2.local_router.id
  subnet_id = openstack_networking_subnet_v2.local_subnet[each.key].id
}

# Project the security groups belong to: var.project_id, or the project
# Terraform is authenticated to when none is given. Every project has its own
# "default" group, so a name-only lookup as admin matches several of them.
data "openstack_identity_auth_scope_v3" "current" {
  name = "current"
}

locals {
  project_id = coalesce(var.project_id, data.openstack_identity_auth_scope_v3.current.project_id)
}

data "openstack_networking_secgroup_v2" "default_sg" {
  name      = "default"
  tenant_id = local.project_id

  depends_on = [openstack_networking_network_v2.local_network]
}

resource "openstack_networking_secgroup_v2" "ssh_sg" {
  name        = "allow-ssh"
  description = "Traffic rules to allow SSH access to app nodes"
  tenant_id   = local.project_id
}

resource "openstack_networking_secgroup_v2" "winrm_sg" {
  name        = "allow-winrm"
  description = "Traffic rules to allow WinRM access to app nodes"
  tenant_id   = local.project_id
}

resource "openstack_networking_secgroup_v2" "http_sg" {
  name        = "allow-http"
  description = "Traffic rules to allow HTTP/HTTPS access to app nodes"
  tenant_id   = local.project_id
}

resource "openstack_networking_secgroup_rule_v2" "icmp_rule" {
  for_each = toset(var.allowed_ciders)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = each.key
  security_group_id = data.openstack_networking_secgroup_v2.default_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "ssh_rule" {
  for_each = toset(var.allowed_ciders)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.ssh_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "winrm_rule" {
  for_each = toset(var.allowed_ciders)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 5985
  port_range_max    = 5986
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.winrm_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "http_rule" {
  for_each = toset(var.allowed_ciders)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 80
  port_range_max    = 80
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.http_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "https_rule" {
  for_each = toset(var.allowed_ciders)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.http_sg.id
}
