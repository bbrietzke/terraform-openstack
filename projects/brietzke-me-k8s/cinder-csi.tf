# Persistent volumes, on OpenStack's block storage
resource "helm_release" "cinder_csi" {
  name       = "openstack-cinder-csi" # the Argo CD repository takes over the release with this name
  repository = "https://kubernetes.github.io/cloud-provider-openstack"
  chart      = "openstack-cinder-csi"
  version    = var.cinder_csi_version
  namespace  = "kube-system"
  timeout    = 600

  # The same as components/cinder-csi-plugin/helm/values.yaml in the Argo CD repository
  values = [yamlencode({
    clusterID = var.cluster_name

    # The cluster's OpenStack credential, which the kubernetes module installed
    secret = {
      enabled  = true
      create   = false
      name     = "cloud-config"
      filename = "cloud.conf"
    }

    storageClass = {
      delete = { isDefault = true }
    }

    csi = {
      snapshotter = { enabled = false } # needs CRDs that nothing installs
      plugin = {
        # Without the chart's /etc/cacert, which Talos doesn't have
        volumes      = []
        volumeMounts = [{ name = "cloud-config", mountPath = "/etc/config", readOnly = true }]
      }
    }
  })]

  depends_on = [module.kubernetes]

  # Argo CD manages it after the first install. Don't remove this resource: that
  # uninstalls the driver.
  lifecycle {
    ignore_changes = all
  }
}
