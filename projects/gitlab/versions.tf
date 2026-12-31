terraform {
  required_version = ">= 1.10.0"

  required_providers {
    gitlab = {
      source  = "gitlabhq/gitlab"
      version = "~> 19.7"
    }
  }
}
