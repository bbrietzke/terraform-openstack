locals {
  wireguard_enabled = length(var.wireguard_allowed_cidrs) > 0
}

# ------------------------------------------------------------------------------
# Security groups
# ------------------------------------------------------------------------------

# Worn by the bastion only, so that other groups can let in just that server
resource "openstack_networking_secgroup_v2" "bastion" {
  name        = var.name
  description = "Marks the bastion host"
}

resource "openstack_networking_secgroup_rule_v2" "ssh" {
  for_each = toset(var.ssh_allowed_cidrs)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.bastion.id
}

resource "openstack_networking_secgroup_rule_v2" "wireguard" {
  for_each = toset(var.wireguard_allowed_cidrs)

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "udp"
  port_range_min    = 51820
  port_range_max    = 51820
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.bastion.id
}

# Worn by the servers that the bastion may reach
resource "openstack_networking_secgroup_v2" "from_bastion" {
  name        = "from-${var.name}"
  description = "SSH, RDP and WinRM from the bastion host only"
}

resource "openstack_networking_secgroup_rule_v2" "from_bastion" {
  for_each = {
    ssh   = [22, 22]
    rdp   = [3389, 3389]
    winrm = [5985, 5986]
  }

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = each.value[0]
  port_range_max    = each.value[1]
  remote_group_id   = openstack_networking_secgroup_v2.bastion.id
  security_group_id = openstack_networking_secgroup_v2.from_bastion.id
}

# ------------------------------------------------------------------------------
# Server
# ------------------------------------------------------------------------------
module "server" {
  source = "../compute"

  names            = [var.name]
  image_name       = var.image_name
  flavor_name      = var.flavor_name
  boot_volume_size = var.boot_volume_size
  key_pair         = var.key_pair

  user_data = templatefile("${path.module}/user-data.yaml.tftpl", {
    ssh_user  = var.ssh_user
    wireguard = local.wireguard_enabled
  })

  network_id         = var.network_id
  subnet_id          = var.subnet_id
  floating_ip_pool   = var.floating_ip_pool
  security_group_ids = [openstack_networking_secgroup_v2.bastion.id]
}
