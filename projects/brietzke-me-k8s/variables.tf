variable "os_cloud" {
  description = "Name of the cloud in clouds.yaml. Its credential must belong to project_name."
  type        = string
  default     = "brietzke-me"
}

variable "project_name" {
  description = "The project the cluster belongs to. projects/brietzke-me creates it."
  type        = string
  default     = "brietzke-me"
}

variable "network_name" {
  description = "The project's network. projects/brietzke-me creates it."
  type        = string
  default     = "brietzke-me"
}
