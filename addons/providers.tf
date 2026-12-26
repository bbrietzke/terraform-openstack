# Cluster add-ons. Apply this after the root config, which creates the cluster:
# it reads the kubeconfig from that config's state.
data "terraform_remote_state" "cluster" {
  backend = "s3"

  # Same settings as ../backend.tf.
  config = {
    bucket  = "terraform-state"
    key     = "platform/terraform.tfstate"
    region  = "us-east-1"
    profile = "terraform-state"

    endpoints = {
      s3 = "http://192.168.1.19:30292"
    }

    use_path_style              = true
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
  }
}

locals {
  kubeconfig = yamldecode(data.terraform_remote_state.cluster.outputs.kubeconfig)
}

provider "helm" {
  kubernetes = {
    host                   = local.kubeconfig.clusters[0].cluster.server
    cluster_ca_certificate = base64decode(local.kubeconfig.clusters[0].cluster["certificate-authority-data"])
    client_certificate     = base64decode(local.kubeconfig.users[0].user["client-certificate-data"])
    client_key             = base64decode(local.kubeconfig.users[0].user["client-key-data"])
  }
}
