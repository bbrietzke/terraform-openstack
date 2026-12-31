output "project_id" {
  value = openstack_identity_project_v3.this.id
}

output "ssh_security_group_id" {
  value = openstack_networking_secgroup_v2.ssh_sg.id
}

output "http_security_group_id" {
  value = openstack_networking_secgroup_v2.http_sg.id
}

output "default_security_group_id" {
  value = data.openstack_networking_secgroup_v2.default_sg.id
}

output "allowed_cidrs" {
  value = var.allowed_cidrs
}
