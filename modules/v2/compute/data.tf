data "openstack_images_image_v2" "this" {
  name_regex  = "^${replace(var.image_name, ".", "\\.")}(-[0-9]{8})?$"
  most_recent = true
}

data "openstack_compute_flavor_v2" "this" {
  name = var.flavor_name
}

data "openstack_networking_network_v2" "public" {
  name     = "public"
  external = true
}

data "openstack_compute_keypair_v2" "this" {
  name = var.key_pair
}
