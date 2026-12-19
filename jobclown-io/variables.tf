variable "os_cloud" {
  description = "Name of the cloud entry in clouds.yaml. Leave null to use OS_* environment variables."
  type        = string
  default     = null
}

variable "os_region" {
  description = "OpenStack region."
  type        = string
  default     = null
}

variable "openstack_auth_url" {
  description = "Keystone URL used from inside the Kubernetes cluster. Must match the endpoint's TLS certificate."
  type        = string
  default     = "https://console.faultycloud.xyz:5000/v3"
}

variable "project_initial_password" {
  description = "Initial password for the project admin user."
  type        = string
  sensitive   = true
}

variable "admin_user" {
  description = "The ID of the admin user to assign to the project."
  type = object({
    name        = string
    email       = string
    description = string
  })
}

variable "project_name" {
  description = "Name of the project to create."
  type        = string
}

variable "project_description" {
  description = "Description of the project to create."
  type        = string
  default     = null
}

variable "subnet_cidr" {
  description = "CIDR of the network subnet."
  type        = string
  default     = null
}

variable "external_network" {
  description = "Name of the external network to connect to. Null uses the only one there is."
  type        = string
  default     = null
}

variable "allowed_ciders" {
  description = "List of CIDRs allowed to access the network."
  type        = list(string)
  default     = ["192.168.0.0/16", "172.16.0.0/12"]
}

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

variable "control_plane_flavor" {
  description = "OpenStack Nova flavor name or ID for control plane instances."
  type        = string
  default     = "t3.large"
}

variable "worker_flavor" {
  description = "OpenStack Nova flavor name or ID for worker instances."
  type        = string
  default     = "t3.xlarge"
}

variable "worker_count" {
  description = "Number of worker nodes to create."
  type        = number
  default     = 2
}

variable "control_plane_count" {
  description = "Number of control plane nodes to create."
  type        = number
  default     = 1
}

variable "pod_cidr" {
  description = "CIDR for pods in the cluster."
  type        = string
  default     = "10.200.0.0/23"
}

variable "node_pod_cidr_size" {
  description = "CIDR size for pods on each node."
  type        = number
  default     = 26
}

variable "service_cidr" {
  description = "CIDR for services in the cluster."
  type        = string
  default     = "172.16.0.0/24"
}

variable "max_pods" {
  description = "Maximum number of pods per node."
  type        = number
  default     = 60
}

