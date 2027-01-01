output "secret_refs" {
  description = "Address of each secret in Barbican, by name."
  value       = { for name, secret in openstack_keymanager_secret_v1.this : name => secret.secret_ref }
}
