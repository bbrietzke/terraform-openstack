output "network_id" {
  description = "Network for Packer: network_id in variables.pkvars.hcl."
  value       = module.network.network_id
}

output "subnet_id" {
  value = module.network.subnet_id
}

output "security_group_ids" {
  value = {
    default = module.tenant.default_security_group_id
    ssh     = module.tenant.ssh_security_group_id
    http    = module.tenant.http_security_group_id
  }
}

output "gitlab" {
  description = "GitLab's address. Reach the database server with: ssh -J ubuntu@<floating_ip> ubuntu@<db_private_ip>"
  value = {
    url           = "https://${var.gitlab_hostname}"
    floating_ip   = module.gitlab.floating_ips["gitlab"]
    private_ip    = module.gitlab.private_ips["gitlab"]
    db_private_ip = module.gitlab_db.private_ips["gitlab-db"]
  }
}
