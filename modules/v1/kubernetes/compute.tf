# ------------------------------------------------------------------------------
# Random 4-Character Alphanumeric Node Suffixes
# ------------------------------------------------------------------------------
resource "random_string" "cp_suffix" {
  count   = var.control_plane_count
  length  = 4
  special = false
  upper   = false
}

resource "random_string" "worker_suffix" {
  count   = var.worker_count
  length  = 4
  special = false
  upper   = false
}

# ------------------------------------------------------------------------------
# Server Groups (Hypervisor Anti-Affinity)
# ------------------------------------------------------------------------------
resource "openstack_compute_servergroup_v2" "cp_anti_affinity" {
  name     = "${var.cluster_name}-cp-sg"
  policies = [var.control_plane_anti_affinity]
}

resource "openstack_compute_servergroup_v2" "worker_anti_affinity" {
  name     = "${var.cluster_name}-worker-sg"
  policies = ["soft-anti-affinity"]
}

# ------------------------------------------------------------------------------
# Control Plane Instances
# ------------------------------------------------------------------------------
resource "openstack_compute_instance_v2" "control_plane" {
  count       = var.control_plane_count
  name        = "${var.cluster_name}-cp-${random_string.cp_suffix[count.index].result}"
  image_id    = var.talos_image_id
  flavor_name = var.control_plane_flavor
  user_data   = data.talos_machine_configuration.control_plane.machine_configuration

  scheduler_hints {
    group = openstack_compute_servergroup_v2.cp_anti_affinity.id
  }

  network {
    port = openstack_networking_port_v2.cp_ports[count.index].id
  }

  # Kubernetes and Talos are upgraded in place. Without this, any version or
  # config change would replace every node and destroy etcd. To rebuild a node
  # with the current config, use terraform apply -replace=ADDRESS.
  lifecycle {
    ignore_changes = [user_data, image_id]
  }
}

# ------------------------------------------------------------------------------
# Worker Instances
# ------------------------------------------------------------------------------
resource "openstack_compute_instance_v2" "worker" {
  count       = var.worker_count
  name        = "${var.cluster_name}-worker-${random_string.worker_suffix[count.index].result}"
  image_id    = var.talos_image_id
  flavor_name = var.worker_flavor
  user_data   = data.talos_machine_configuration.worker.machine_configuration

  scheduler_hints {
    group = openstack_compute_servergroup_v2.worker_anti_affinity.id
  }

  network {
    port = openstack_networking_port_v2.worker_ports[count.index].id
  }

  # See the control plane instances: nodes are upgraded in place, not replaced.
  lifecycle {
    ignore_changes = [user_data, image_id]
  }
}
