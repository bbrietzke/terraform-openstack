output "network_id" {
  value      = openstack_networking_network_v2.local_network.id
  depends_on = [openstack_networking_router_interface_v2.local_router_interface]
}

output "subnet_id" {
  value      = openstack_networking_subnet_v2.local_subnet.id
  depends_on = [openstack_networking_router_interface_v2.local_router_interface]
}