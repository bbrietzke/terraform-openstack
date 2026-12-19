# Credentials come from the standard OS_* environment variables
# (source your openrc file) or from clouds.yaml via OS_CLOUD.
provider "openstack" {
  cloud  = var.os_cloud
  region = var.os_region
}

# Same user, logged in to the new project. The ID is read from the role
# assignment so that the role exists before this provider logs in, and is only
# removed after everything this provider created. Needs password credentials:
# application credentials cannot switch project.
provider "openstack" {
  alias       = "project"
  cloud       = var.os_cloud
  region      = var.os_region
  tenant_id   = openstack_identity_role_assignment_v3.terraform.project_id
  tenant_name = var.project_name
}

provider "random" {}

provider "talos" {}

provider "gitlab" {
  base_url = var.gitlab_url
  token    = var.gitlab_admin_token
}