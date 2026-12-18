# Credentials come from the standard OS_* environment variables
# (source your openrc file) or from clouds.yaml via OS_CLOUD.
provider "openstack" {
  cloud  = var.os_cloud
  region = var.os_region
}

provider "random" {}
