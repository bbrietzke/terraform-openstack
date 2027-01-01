# Talos images have no default user and no SSH, so the nodes need no key pair.
data "openstack_images_image_v2" "talos" {
  name_regex  = "^talos-${replace(var.talos_version, ".", "\\.")}-"
  most_recent = true
}

resource "random_string" "control_plane" {
  count = var.control_plane_count

  length  = 4
  upper   = false
  special = false
}

resource "random_string" "worker" {
  count = var.worker_count

  length  = 4
  upper   = false
  special = false
}

locals {
  control_plane_names = [for tag in random_string.control_plane : "${var.cluster_name}-cp-${tag.result}"]
  worker_names        = [for tag in random_string.worker : "${var.cluster_name}-worker-${tag.result}"]
}

# ------------------------------------------------------------------------------
# Spread the nodes over the compute hosts. These are limits and not preferences
# (soft-anti-affinity): Terraform creates the servers at the same moment, so
# OpenStack places each one before it knows about the others. It checks a limit
# again when the server starts, but not a preference.
# ------------------------------------------------------------------------------
resource "openstack_compute_servergroup_v2" "control_plane" {
  name     = "${var.cluster_name}-k8s-cp"
  policies = ["anti-affinity"]
}

resource "openstack_compute_servergroup_v2" "worker" {
  name     = "${var.cluster_name}-k8s-worker"
  policies = ["anti-affinity"]

  rules {
    max_server_per_host = var.max_workers_per_host
  }
}

# ------------------------------------------------------------------------------
# Servers. Talos and Kubernetes are upgraded in place, so a new image or setting
# must not replace running nodes: that would destroy etcd. To rebuild one with
# the current settings, use terraform apply -replace=ADDRESS.
# ------------------------------------------------------------------------------
resource "openstack_compute_instance_v2" "control_plane" {
  count = var.control_plane_count

  name        = local.control_plane_names[count.index]
  image_id    = data.openstack_images_image_v2.talos.id
  flavor_name = var.control_plane_flavor
  user_data   = data.talos_machine_configuration.control_plane.machine_configuration

  scheduler_hints {
    group = openstack_compute_servergroup_v2.control_plane.id
  }

  network {
    port = openstack_networking_port_v2.control_plane[count.index].id
  }

  lifecycle {
    ignore_changes = [user_data, image_id]

    precondition {
      condition     = length(base64encode(data.talos_machine_configuration.control_plane.machine_configuration)) <= 65535
      error_message = "The control plane's configuration is larger than Nova's limit of 64 KB."
    }
  }
}

resource "openstack_compute_instance_v2" "worker" {
  count = var.worker_count

  name        = local.worker_names[count.index]
  image_id    = data.openstack_images_image_v2.talos.id
  flavor_name = var.worker_flavor
  user_data   = data.talos_machine_configuration.worker.machine_configuration

  scheduler_hints {
    group = openstack_compute_servergroup_v2.worker.id
  }

  network {
    port = openstack_networking_port_v2.worker[count.index].id
  }

  lifecycle {
    ignore_changes = [user_data, image_id]
  }
}
