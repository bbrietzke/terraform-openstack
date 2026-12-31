variable "project_name" {
  description = "The name of the project to create."
  type        = string
}

variable "project_description" {
  description = "The description of the project to create."
  type        = string
}

variable "allowed_cidrs" {
  description = "A list of CIDRs that are allowed to access the project."
  type        = list(string)
  default     = ["192.168.0.0/16"]
}

variable "create_members_group" {
  description = "Create the group that gives people the member role. Turn off for the admin project."
  type        = bool
  default     = true
}
