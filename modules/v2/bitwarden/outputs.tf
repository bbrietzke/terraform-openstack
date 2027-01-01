output "secret_ids" {
  description = "ID of each secret in Bitwarden, by name."
  value       = { for name, secret in bitwarden-secrets_secret.this : name => secret.id }
}
