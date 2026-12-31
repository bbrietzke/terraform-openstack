data "openstack_networking_secgroup_v2" "default_sg" {
  name       = "default"
  tenant_id  = openstack_identity_project_v3.this.id
  depends_on = [openstack_networking_secgroup_v2.ssh_sg]
}

resource "openstack_networking_secgroup_v2" "ssh_sg" {
  name        = "allow-ssh"
  description = "Traffic rules to allow SSH access to app nodes"
  tenant_id   = openstack_identity_project_v3.this.id
}

resource "openstack_networking_secgroup_v2" "http_sg" {
  name        = "allow-http"
  description = "Traffic rules to allow HTTP/HTTPS access to app nodes"
  tenant_id   = openstack_identity_project_v3.this.id
}

resource "openstack_networking_secgroup_rule_v2" "icmp_rule" {
  for_each = toset(var.allowed_cidrs)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = each.key
  security_group_id = data.openstack_networking_secgroup_v2.default_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "ssh_rule" {
  for_each = toset(var.allowed_cidrs)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.ssh_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "http_rule" {
  for_each = toset(var.allowed_cidrs)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 80
  port_range_max    = 80
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.http_sg.id
}

resource "openstack_networking_secgroup_rule_v2" "https_rule" {
  for_each = toset(var.allowed_cidrs)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.http_sg.id
}
