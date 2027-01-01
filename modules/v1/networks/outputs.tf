output "network_id" {
  value = openstack_networking_network_v2.local_network.id
}

output "subnets" {
  value = [for s in openstack_networking_subnet_v2.local_subnet : s.id]
}

output "security_group_ids" {
  description = "IDs of the shared security groups, keyed by the access they allow. \"default\" allows ping and traffic between its members."
  value = {
    default = data.openstack_networking_secgroup_v2.default_sg.id
    ssh     = openstack_networking_secgroup_v2.ssh_sg.id
    http    = openstack_networking_secgroup_v2.http_sg.id
    winrm   = openstack_networking_secgroup_v2.winrm_sg.id
  }
}
