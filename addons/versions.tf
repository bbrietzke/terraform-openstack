terraform {
  required_version = ">= 1.11.0" # state locking in S3 (use_lockfile)

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.3"
    }
  }
}
