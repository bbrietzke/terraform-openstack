data "openstack_images_image_v2" "this" {
  name_regex  = "^${replace(var.image_name, ".", "\\.")}(-[0-9]{8})?$"
  most_recent = true
}

data "openstack_compute_flavor_v2" "this" {
  name = var.flavor_name
}

locals {
  image_is_windows = contains([
    lookup(data.openstack_images_image_v2.this.properties, "os_type", ""),
    lookup(data.openstack_images_image_v2.this.properties, "os_distro", ""),
  ], "windows")
  os_type = var.os_type != null ? var.os_type : (local.image_is_windows ? "windows" : "linux")

  # cloud-init and cloudbase-init silently skip user data that does not start
  # with a header they know
  user_data_headers = {
    linux   = "^(#cloud-config\\s|#!|#include|#cloud-boothook\\s|#part-handler\\s|## template: ?jinja\\s|Content-Type: multipart/|MIME-Version:)"
    windows = "^(#cloud-config\\s|#ps1\\s|#ps1_sysnative\\s|#ps1_x86\\s|rem cmd\\s|<powershell>|<script>|Content-Type: multipart/)"
  }

  boot_disk_size = var.boot_volume_size != null ? var.boot_volume_size : data.openstack_compute_flavor_v2.this.disk

  server_volumes = {
    for pair in setproduct(var.names, keys(var.data_volumes)) : "${pair[0]}-${pair[1]}" => {
      server = pair[0]
      volume = var.data_volumes[pair[1]]
    }
  }
}

# ------------------------------------------------------------------------------
# Servers
# ------------------------------------------------------------------------------
resource "openstack_compute_servergroup_v2" "this" {
  count    = var.anti_affinity != null ? 1 : 0
  name     = "${join("-", sort(var.names))}-sg"
  policies = [var.anti_affinity]
}

resource "openstack_compute_instance_v2" "this" {
  for_each = var.names

  name        = each.key
  image_id    = var.boot_volume_size == null ? data.openstack_images_image_v2.this.id : null
  flavor_name = var.flavor_name
  key_pair    = var.key_pair
  user_data   = var.user_data

  network {
    port = openstack_networking_port_v2.this[each.key].id
  }

  dynamic "block_device" {
    for_each = var.boot_volume_size != null ? [var.boot_volume_size] : []

    content {
      uuid                  = data.openstack_images_image_v2.this.id
      source_type           = "image"
      destination_type      = "volume"
      volume_size           = block_device.value
      boot_index            = 0
      delete_on_termination = true
    }
  }

  dynamic "scheduler_hints" {
    for_each = openstack_compute_servergroup_v2.this[*].id

    content {
      group = scheduler_hints.value
    }
  }

  lifecycle {
    # A new image build or an edited script must not wipe a running server. To
    # rebuild one with the current settings, use terraform apply -replace=ADDRESS.
    ignore_changes = [user_data, image_id, block_device]

    precondition {
      condition     = local.boot_disk_size >= data.openstack_images_image_v2.this.min_disk_gb
      error_message = "Image ${data.openstack_images_image_v2.this.name} needs a boot disk of at least ${data.openstack_images_image_v2.this.min_disk_gb} GB, but this server would get ${local.boot_disk_size} GB. Use a larger flavor or set boot_volume_size."
    }

    precondition {
      condition     = var.user_data == null ? true : can(regex(local.user_data_headers[local.os_type], var.user_data))
      error_message = "user_data does not start with a header that ${local.os_type == "windows" ? "cloudbase-init" : "cloud-init"} recognizes, so it would be silently ignored. See the module's README.md."
    }

    precondition {
      condition     = var.user_data == null ? true : length(base64encode(var.user_data)) <= 65535
      error_message = "user_data is larger than Nova's limit of 64 KB after base64 encoding."
    }
  }
}

# ------------------------------------------------------------------------------
# Networking
# ------------------------------------------------------------------------------
resource "openstack_networking_port_v2" "this" {
  for_each = var.names

  name               = "${each.key}-port"
  network_id         = var.network_id
  admin_state_up     = true
  security_group_ids = var.security_group_ids

  fixed_ip {
    subnet_id = var.subnet_id
  }
}

resource "openstack_networking_floatingip_v2" "this" {
  for_each = var.floating_ip_pool != null ? var.names : []

  pool    = var.floating_ip_pool
  port_id = openstack_networking_port_v2.this[each.key].id

  # Nova gives the port its DNS name when the server is created. Neutron only
  # creates the DNS record if the name is there when the floating IP is attached.
  depends_on = [openstack_compute_instance_v2.this]
}

# ------------------------------------------------------------------------------
# Data volumes
# ------------------------------------------------------------------------------
resource "openstack_blockstorage_volume_v3" "data" {
  for_each = local.server_volumes

  name        = each.key
  size        = each.value.volume.size
  volume_type = each.value.volume.type
}

resource "openstack_compute_volume_attach_v2" "data" {
  for_each = local.server_volumes

  instance_id = openstack_compute_instance_v2.this[each.value.server].id
  volume_id   = openstack_blockstorage_volume_v3.data[each.key].id
}
