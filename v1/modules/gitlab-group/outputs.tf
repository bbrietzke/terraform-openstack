output "group_id" {
  description = "ID of the group, for example as the parent_id of a subgroup."
  value       = gitlab_group.this.id
}

output "web_url" {
  description = "Address of the group in GitLab."
  value       = gitlab_group.this.web_url
}

output "repositories" {
  description = "Map of repository path to its ID (usable as a template_id) and clone URLs."
  value = {
    for path, project in gitlab_project.this : path => {
      id        = project.id
      http_url  = project.http_url_to_repo
      ssh_url   = project.ssh_url_to_repo
      web_url   = project.web_url
      namespace = project.path_with_namespace
    }
  }
}

output "initial_passwords" {
  description = "First password of each account this module created."
  value       = { for username, password in random_password.user : username => password.result }
  sensitive   = true
}
