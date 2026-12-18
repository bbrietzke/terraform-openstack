# ------------------------------------------------------------------------------
# Security Group & Rules
# ------------------------------------------------------------------------------
resource "openstack_networking_secgroup_v2" "talos_cluster" {
  name        = "${var.cluster_name}-sg"
  description = "Security group for Talos Linux Kubernetes cluster ${var.cluster_name}"
}

resource "openstack_networking_secgroup_rule_v2" "internal_all" {
  direction         = "ingress"
  ethertype         = "IPv4"
  remote_group_id   = openstack_networking_secgroup_v2.talos_cluster.id
  security_group_id = openstack_networking_secgroup_v2.talos_cluster.id
}

resource "openstack_networking_secgroup_rule_v2" "kube_api" {
  for_each          = toset(var.allowed_api_cidrs)
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 6443
  port_range_max    = 6443
  remote_ip_prefix  = each.value
  security_group_id = openstack_networking_secgroup_v2.talos_cluster.id
}

resource "openstack_networking_secgroup_rule_v2" "talos_api" {
  for_each          = toset(var.allowed_api_cidrs)
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 50000
  port_range_max    = 50000
  remote_ip_prefix  = each.value
  security_group_id = openstack_networking_secgroup_v2.talos_cluster.id
}

# ------------------------------------------------------------------------------
# Reserved VIP Port (Replaces Octavia)
# ------------------------------------------------------------------------------
resource "openstack_networking_port_v2" "cp_vip" {
  name               = "${var.cluster_name}-cp-vip"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = [openstack_networking_secgroup_v2.talos_cluster.id]

  fixed_ip {
    subnet_id = var.subnet_id
  }
}

# Optional Floating IP attached directly to the VIP port
resource "openstack_networking_floatingip_v2" "vip_fip" {
  count   = var.floating_ip_pool != null ? 1 : 0
  pool    = var.floating_ip_pool
  port_id = openstack_networking_port_v2.cp_vip.id
}

# Per-node Floating IPs for the Talos API. The VIP only comes up once etcd is
# running, so bootstrap (and recovery) must reach a control plane node directly.
resource "openstack_networking_floatingip_v2" "cp_fips" {
  count   = var.floating_ip_pool != null ? var.control_plane_count : 0
  pool    = var.floating_ip_pool
  port_id = openstack_networking_port_v2.cp_ports[count.index].id
}

# ------------------------------------------------------------------------------
# Control Plane & Worker Ports
# ------------------------------------------------------------------------------
resource "openstack_networking_port_v2" "cp_ports" {
  count              = var.control_plane_count
  name               = "${var.cluster_name}-cp-port-${random_string.cp_suffix[count.index].result}"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = [openstack_networking_secgroup_v2.talos_cluster.id]

  fixed_ip {
    subnet_id = var.subnet_id
  }

  # Allow control plane nodes to float the VIP IP across their interfaces
  allowed_address_pairs {
    ip_address = openstack_networking_port_v2.cp_vip.all_fixed_ips[0]
  }
}

resource "openstack_networking_port_v2" "worker_ports" {
  count              = var.worker_count
  name               = "${var.cluster_name}-worker-port-${random_string.worker_suffix[count.index].result}"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = [openstack_networking_secgroup_v2.talos_cluster.id]

  fixed_ip {
    subnet_id = var.subnet_id
  }

  # The cloud controller manager adds a security group for each load balancer
  lifecycle {
    ignore_changes = [security_group_ids]
  }
}
