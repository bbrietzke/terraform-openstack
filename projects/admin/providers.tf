# Credentials come from clouds.yaml, or from the OS_* environment variables when os_cloud is null
provider "openstack" {
  cloud = var.os_cloud
}

provider "pocketid" {
  base_url  = "https://login.faultycloud.xyz"
  api_token = var.pocketid_api_token
}
