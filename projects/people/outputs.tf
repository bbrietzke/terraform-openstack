output "sign_in_links" {
  description = "One-time links for registering a passkey. A link signs in as that person."
  value       = { for name, code in pocketid_one_time_access_token.this : name => "${var.pocketid_url}/lc/${code.token}" }
  sensitive   = true
}
