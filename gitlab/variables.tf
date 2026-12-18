variable "gitlab_url" {
  description = "Address of the GitLab server."
  type        = string
  default     = "https://gitlab.faultycloud.cloud"
}

variable "gitlab_admin_token" {
  description = "Personal access token of an administrator, with the api scope."
  type        = string
  sensitive   = true
}
