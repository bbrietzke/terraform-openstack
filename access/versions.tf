# People, projects and who can use what: Pocket ID, OpenStack and GitLab. See README.md.
terraform {
  required_version = ">= 1.9.0" # validations that look at other variables

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.6"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.0"
    }
    pocketid = {
      source  = "pocket-id/pocketid"
      version = "~> 3.2"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# Credentials come from the standard OS_* environment variables
# (source your openrc file) or from clouds.yaml via OS_CLOUD.
provider "openstack" {
  cloud  = var.os_cloud
  region = var.os_region
}

provider "pocketid" {
  base_url  = var.pocketid_url
  api_token = var.pocketid_api_token
}

provider "gitlab" {
  base_url = var.gitlab_url
  token    = var.gitlab_admin_token
}
