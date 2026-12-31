# Credentials come from clouds.yaml, or from the OS_* environment variables when os_cloud is null
provider "openstack" {
  cloud = var.os_cloud
}
