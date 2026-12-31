output "group_id" {
  value = gitlab_group.this.id
}

output "web_url" {
  value = gitlab_group.this.web_url
}

output "forks" {
  description = "Addresses of the forks, by the repository they came from."
  value       = { for source, fork in gitlab_project.fork : source => fork.web_url }
}
