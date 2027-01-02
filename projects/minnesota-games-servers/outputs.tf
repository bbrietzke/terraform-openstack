output "ssh" {
  description = "How to log in to each server from home."
  value = {
    mastodon = "ssh ubuntu@${module.mastodon.floating_ips["mastodon"]}"
    db       = "ssh -J ubuntu@${module.mastodon.floating_ips["mastodon"]} ubuntu@${module.db.private_ips["db"]}"
    valkey   = "ssh -J ubuntu@${module.mastodon.floating_ips["mastodon"]} ubuntu@${module.valkey.private_ips["valkey"]}"
  }
}

# terraform output -raw backup_password
output "backup_password" {
  description = "restic's password. Save it outside this cloud: the backups can't be read without it."
  value       = random_password.backup.result
  sensitive   = true
}

# terraform output -json mastodon_secrets
output "mastodon_secrets" {
  description = "Save these outside this cloud too: a restored database needs the same encryption keys."
  value = {
    SECRET_KEY_BASE = random_password.secret_key_base.result
    encryption      = { for name, key in random_password.encryption : name => key.result }
  }
  sensitive = true
}
