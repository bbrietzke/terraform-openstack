output "private_ips" {
  value = { for name, port in openstack_networking_port_v2.this : name => port.all_fixed_ips[0] }
}

output "floating_ips" {
  value = { for name, ip in openstack_networking_floatingip_v2.this : name => ip.address }
}
