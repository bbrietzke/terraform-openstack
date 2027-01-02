# Servers and volumes go into the project of this credential, so it must be the one
# for minnesota-games, not the administrator's.
provider "openstack" {
  cloud = var.os_cloud
}
