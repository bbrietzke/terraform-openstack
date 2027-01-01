output "network_id" {
  value = data.openstack_networking_network_v2.this.id
}

output "subnet_id" {
  value = data.openstack_networking_subnet_v2.this.id
}
