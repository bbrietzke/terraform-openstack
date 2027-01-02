terraform {
  required_version = ">= 1.10.0"

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.7"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.6"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3"
    }
  }
}
