# Servers and volumes go into the project of this credential, so it must be the one
# for minnesota-games, not the administrator's.
provider "openstack" {
  cloud = var.os_cloud
}

# The login for the cluster, which the kubernetes module makes
locals {
  kubeconfig = yamldecode(module.kubernetes.kubeconfig)

  cluster = {
    host                   = local.kubeconfig.clusters[0].cluster.server
    cluster_ca_certificate = base64decode(local.kubeconfig.clusters[0].cluster["certificate-authority-data"])
    client_certificate     = base64decode(local.kubeconfig.users[0].user["client-certificate-data"])
    client_key             = base64decode(local.kubeconfig.users[0].user["client-key-data"])
  }
}

provider "helm" {
  kubernetes = local.cluster
}

provider "kubernetes" {
  host                   = local.cluster.host
  cluster_ca_certificate = local.cluster.cluster_ca_certificate
  client_certificate     = local.cluster.client_certificate
  client_key             = local.cluster.client_key
}
