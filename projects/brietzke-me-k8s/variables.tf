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

# The tier "standard" has room for 10 servers, 24 vCPUs and 48 GB of memory
variable "control_plane_count" {
  description = "Number of control plane nodes: 1, 3 or 5."
  type        = number
  default     = 3
}

variable "control_plane_flavor" {
  description = "Flavor of the control plane nodes."
  type        = string
  default     = "t3.medium"
}

variable "worker_count" {
  description = "Number of workers."
  type        = number
  default     = 3
}

variable "worker_flavor" {
  description = "Flavor of the workers."
  type        = string
  default     = "t3.large"
}

variable "cluster_credential_id" {
  description = "ID of the application credential the cluster uses for load balancers and volumes."
  type        = string
}

variable "cluster_credential_secret" {
  description = "Secret of that application credential."
  type        = string
  sensitive   = true
}
