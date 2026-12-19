terraform {
  required_version = ">= 1.11.0" # write-only arguments (password_wo)

  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "~> 0.12"
    }
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.6"
    }
  }
}

