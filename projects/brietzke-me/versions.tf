terraform {
  required_version = ">= 1.10.0"

  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 3.6"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3"
    }
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.7"
    }
    bitwarden-secrets = {
      source  = "bitwarden/bitwarden-secrets"
      version = "~> 1.0"
    }
  }
}