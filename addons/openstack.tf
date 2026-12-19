# ------------------------------------------------------------------------------
# Cinder CSI: persistent volumes
# ------------------------------------------------------------------------------
resource "helm_release" "cinder_csi" {
  name       = "openstack-cinder-csi"
  repository = "https://kubernetes.github.io/cloud-provider-openstack"
  chart      = "openstack-cinder-csi"
  version    = var.cloud_provider_openstack_version
  namespace  = "kube-system"

  values = [yamlencode({
    clusterID = var.cluster_name

    secret = {
      # Created by the kubernetes module, for the cloud controller manager
      enabled  = true
      create   = false
      name     = "cloud-config"
      filename = "cloud.conf"
    }

    storageClass = {
      delete = { isDefault = true }
    }

    csi = {
      # Needs the VolumeSnapshot CRDs and snapshot controller, not installed here
      snapshotter = { enabled = false }
      plugin = {
        # Drops the default /etc/cacert host path, which does not exist on Talos
        volumes = []
        volumeMounts = [
          {
            name      = "cloud-config"
            mountPath = "/etc/config"
            readOnly  = true
          }
        ]
      }
    }
  })]

  # Argo CD manages this release after the first install, from the same chart and
  # values
  lifecycle {
    ignore_changes = all
  }
}
