# terraform output -json sign_in_links
output "sign_in_links" {
  description = "One-time link for each person to register their passkey. Whoever has it can sign in as them."
  value       = { for name, code in pocketid_one_time_access_token.this : name => "${var.pocketid_url}/lc/${code.token}" }
  sensitive   = true
}

output "projects" {
  description = "Project IDs, and the GitLab groups made for them."
  value = {
    for name in keys(var.projects) : name => {
      id     = local.project_ids[name]
      gitlab = try(module.gitlab_group[name].web_url, null)
    }
  }
}
