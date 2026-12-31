variable "gitlab_url" {
  description = "Address of GitLab's API."
  type        = string
  default     = "https://gitlab.faultycloud.cloud/api/v4/"
}

variable "gitlab_token" {
  description = "Access token of a GitLab administrator with the scope api."
  type        = string
  sensitive   = true
}
