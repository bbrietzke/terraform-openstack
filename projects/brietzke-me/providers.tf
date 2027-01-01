# Credentials come from clouds.yaml, or from the OS_* environment variables when os_cloud is null
provider "openstack" {
  cloud = var.os_cloud
}

provider "gitlab" {
  base_url = var.gitlab_url
  token    = var.gitlab_token
}
