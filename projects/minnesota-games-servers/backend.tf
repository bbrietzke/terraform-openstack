# State lives in the terraform-state bucket on the NAS, which doesn't depend on
# the OpenStack cloud. The key is the terraform-state profile in ~/.aws/credentials.
terraform {
  backend "s3" {
    bucket  = "terraform-state"
    key     = "minnesota-games-servers/terraform.tfstate"
    region  = "us-east-1" # required by Terraform, not used by the NAS
    profile = "terraform-state"

    endpoints = {
      s3 = "http://192.168.1.19:30292"
    }

    use_lockfile                = true
    use_path_style              = true
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
  }
}
