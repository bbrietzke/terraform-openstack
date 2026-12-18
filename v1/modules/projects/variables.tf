variable "project_name" {
  description = "The name of the project to create."
  type        = string
}

variable "project_description" {
  description = "The description of the project to create."
  type        = string
  default     = null
}

variable "admin_user" {
  description = "The ID of the admin user to assign to the project."
  type = object({
    name        = string
    email       = string
    description = string
  })
}

variable "member_users" {
  description = "A list of member users to assign to the project."
  type = list(object({
    name        = string
    email       = string
    description = string
  }))
  default = []
}

variable "initial_password" {
  description = "Initial password for the admin and member users. To push a changed value to existing users, also raise password_wo_version in main.tf."
  type        = string
  sensitive   = true
}
