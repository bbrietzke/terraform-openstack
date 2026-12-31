

resource "random_string" "tag" {
  for_each = var.random_tag ? var.names : []

  length  = 4
  upper   = false # lowercase letters and digits only, safe for hostnames
  special = false
}

locals {
  tagged_names = { for name in var.names : name => var.random_tag ? "${name}-${random_string.tag[name].result}" : name }
  data_volumes = {
    for pair in setproduct(var.names, keys(var.data_volumes)) : "${pair[0]}-${pair[1]}" => {
      server = pair[0]
      volume = var.data_volumes[pair[1]]
    }
  }
}

resource "openstack_compute_instance_v2" "this" {
  for_each = var.names

  name        = local.tagged_names[each.key]
  image_id    = data.openstack_images_image_v2.this.id
  flavor_name = var.flavor_name
  key_pair    = data.openstack_compute_keypair_v2.this.name
  user_data   = var.user_data

  network {
    port = openstack_networking_port_v2.this[each.key].id
  }

  lifecycle {
    # A new image build or an edited script must not wipe a running server. To
    # rebuild one with the current settings, use terraform apply -replace=ADDRESS.
    ignore_changes = [user_data, image_id, block_device]

    precondition {
      condition     = data.openstack_compute_flavor_v2.this.disk >= data.openstack_images_image_v2.this.min_disk_gb
      error_message = "Image ${data.openstack_images_image_v2.this.name} needs a boot disk of at least ${data.openstack_images_image_v2.this.min_disk_gb} GB, but this server would get ${data.openstack_compute_flavor_v2.this.disk} GB. Use a larger flavor."
    }

    precondition {
      condition     = var.user_data == null ? true : length(base64encode(var.user_data)) <= 65535
      error_message = "user_data is larger than Nova's limit of 64 KB after base64 encoding."
    }
  }
}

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

# ------------------------------------------------------------------------------
# Data volumes
# ------------------------------------------------------------------------------
resource "openstack_blockstorage_volume_v3" "data" {
  for_each = local.data_volumes

  name        = each.key
  size        = each.value.volume.size
  volume_type = each.value.volume.type

  lifecycle {
    prevent_destroy = true
  }
}

resource "openstack_compute_volume_attach_v2" "data" {
  for_each = local.data_volumes

  instance_id = openstack_compute_instance_v2.this[each.value.server].id
  volume_id   = openstack_blockstorage_volume_v3.data[each.key].id
}

resource "openstack_networking_floatingip_v2" "this" {
  for_each = var.floating_ip ? var.names : []

  pool    = data.openstack_networking_network_v2.public.name
  port_id = openstack_networking_port_v2.this[each.key].id

  # The DNS record is only made if the server already exists
  depends_on = [openstack_compute_instance_v2.this]
}