data "openstack_networking_network_v2" "public" {
  name     = var.public_network_name
  external = true
}

# ------------------------------------------------------------------------------
# Security group
# ------------------------------------------------------------------------------
resource "openstack_networking_secgroup_v2" "nodes" {
  name        = "${var.cluster_name}-k8s-nodes"
  description = "Nodes of the Kubernetes cluster ${var.cluster_name}"
}

resource "openstack_networking_secgroup_rule_v2" "between_nodes" {
  direction         = "ingress"
  ethertype         = "IPv4"
  remote_group_id   = openstack_networking_secgroup_v2.nodes.id
  security_group_id = openstack_networking_secgroup_v2.nodes.id
}

resource "openstack_networking_secgroup_rule_v2" "api" {
  for_each = {
    for pair in setproduct(["6443", "50000"], var.allowed_cidrs) : "${pair[0]} ${pair[1]}" => { port = tonumber(pair[0]), cidr = pair[1] }
  }

  description       = each.value.port == 6443 ? "Kubernetes API" : "Talos API"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_ip_prefix  = each.value.cidr
  security_group_id = openstack_networking_secgroup_v2.nodes.id
}

# ------------------------------------------------------------------------------
# Address of the Kubernetes API. The control plane nodes share it: whichever is
# healthy answers, so the API needs no load balancer.
# ------------------------------------------------------------------------------
resource "openstack_networking_port_v2" "api" {
  name               = "${var.cluster_name}-k8s-api"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = [openstack_networking_secgroup_v2.nodes.id]

  fixed_ip {
    subnet_id = var.subnet_id
  }
}

resource "openstack_networking_floatingip_v2" "api" {
  description = "Kubernetes API of ${var.cluster_name}"
  pool        = data.openstack_networking_network_v2.public.name
  port_id     = openstack_networking_port_v2.api.id
}

# The shared address only answers once etcd runs, so starting and repairing the
# cluster needs a node with an address of its own. It passes requests for the
# other nodes on to them.
resource "openstack_networking_floatingip_v2" "talos" {
  description = "Talos API of ${var.cluster_name}"
  pool        = data.openstack_networking_network_v2.public.name
  port_id     = openstack_networking_port_v2.control_plane[0].id
}

# ------------------------------------------------------------------------------
# Ports of the nodes
# ------------------------------------------------------------------------------
resource "openstack_networking_port_v2" "control_plane" {
  count = var.control_plane_count

  name               = "${local.control_plane_names[count.index]}-port"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = [openstack_networking_secgroup_v2.nodes.id]

  fixed_ip {
    subnet_id = var.subnet_id
  }

  allowed_address_pairs {
    ip_address = local.api_private_ip
  }
}

resource "openstack_networking_port_v2" "worker" {
  count = var.worker_count

  name               = "${local.worker_names[count.index]}-port"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = [openstack_networking_secgroup_v2.nodes.id]

  fixed_ip {
    subnet_id = var.subnet_id
  }

  # The cloud controller manager adds a security group for each load balancer
  lifecycle {
    ignore_changes = [security_group_ids]
  }
}
