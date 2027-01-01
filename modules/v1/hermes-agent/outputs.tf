output "server_id" {
  description = "ID of the server."
  value       = module.server.servers[var.name].id
}

output "private_ip" {
  description = "Address of the server on its network."
  value       = module.server.servers[var.name].private_ip
}

output "floating_ip" {
  description = "Public address of the server, or null if it has none."
  value       = module.server.servers[var.name].floating_ip
}

output "api_url" {
  description = "Base URL of the OpenAI-compatible API, for clients such as Open WebUI. Null when the API is off or only listens on the server itself."
  value       = var.api_server.enabled && local.api_remote ? "http://${module.server.servers[var.name].private_ip}:${var.api_server.port}/v1" : null
}

output "api_key" {
  description = "Bearer key of the API (Authorization: Bearer KEY)."
  value       = random_password.api_key.result
  sensitive   = true
}

output "security_group_id" {
  description = "Security group of the server. Other groups can let it in by naming it as a remote group."
  value       = openstack_networking_secgroup_v2.this.id
}

output "webhook_secret" {
  description = "Key of the webhook listener. Senders put it in the X-Gitlab-Token header."
  value       = random_password.webhook.result
  sensitive   = true
}
