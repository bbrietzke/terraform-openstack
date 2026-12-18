output "floating_ip" {
  description = "Public address of the bastion."
  value       = module.server.servers[var.name].floating_ip
}

output "private_ip" {
  description = "Address of the bastion on the private network."
  value       = module.server.servers[var.name].private_ip
}

output "ssh_target" {
  description = "USER@ADDRESS of the bastion, for \"ssh\" and \"ssh -J\"."
  value       = "${var.ssh_user}@${module.server.servers[var.name].floating_ip}"
}

output "from_bastion_security_group_id" {
  description = "Security group that lets the bastion in over SSH, RDP and WinRM. Add it to each server the bastion should reach."
  value       = openstack_networking_secgroup_v2.from_bastion.id
}
