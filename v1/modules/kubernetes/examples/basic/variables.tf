# See the module's variables.tf for full descriptions.
variable "cluster_name" {
  type = string
}

variable "network_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "talos_image_id" {
  type = string
}

variable "talos_version" {
  type    = string
  default = "v1.14.8"
}

variable "kubernetes_version" {
  type    = string
  default = "1.36.8"
}

variable "floating_ip_pool" {
  type    = string
  default = null
}

variable "allowed_api_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "cni" {
  type    = string
  default = "cilium"
}

variable "control_plane_count" {
  type    = number
  default = 3
}

variable "control_plane_flavor" {
  type    = string
  default = "m1.medium"
}

variable "worker_count" {
  type    = number
  default = 2
}

variable "worker_flavor" {
  type    = string
  default = "m1.large"
}

variable "control_plane_config_patches" {
  type    = list(string)
  default = []
}

variable "worker_config_patches" {
  type    = list(string)
  default = []
}
