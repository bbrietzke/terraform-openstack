output "servers" {
  description = "Map of server name to its ID, private IP and floating IP (null if it has none)."
  value = {
    for name, server in openstack_compute_instance_v2.this : name => {
      id          = server.id
      private_ip  = openstack_networking_port_v2.this[name].all_fixed_ips[0]
      floating_ip = try(openstack_networking_floatingip_v2.this[name].address, null)
    }
  }
}

output "image" {
  description = "Name of the image that new servers are created from."
  value       = data.openstack_images_image_v2.this.name
}

output "os_type" {
  description = "Operating system type: linux or windows."
  value       = local.os_type
}
