# ------------------------------------------------------------------------------
# CNI Selection
# ------------------------------------------------------------------------------
# Talos deploys Flannel and kube-proxy from the control plane machine config, so
# these patches are only needed on control plane nodes. With cni = "flannel" no
# patches are applied and the Talos defaults are used.
locals {
  cilium_install_manifest = templatefile("${path.module}/templates/cilium-install.yaml.tftpl", {
    cilium_version     = var.cilium_version
    cilium_cli_version = var.cilium_cli_version
  })

  # Talos before v1.14
  cilium_patches_legacy = [
    yamlencode({
      cluster = {
        network = { cni = { name = "none" } }
        proxy   = { disabled = true }
        inlineManifests = [
          {
            name     = "cilium-install"
            contents = local.cilium_install_manifest
          }
        ]
      }
    })
  ]

  # Talos v1.14 and later. The older cluster.network.cni setting does not remove
  # Flannel there.
  cilium_patches_multi_doc = [
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeFlannelCNIConfig"
      "$patch"   = "delete"
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeProxyConfig"
      enabled    = false
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeInlineManifestConfig"
      name       = "cilium-install"
      manifest   = local.cilium_install_manifest
    }),
  ]

  cilium_patches = local.talos_multi_doc_config ? local.cilium_patches_multi_doc : local.cilium_patches_legacy
  cni_patches    = var.cni == "cilium" ? local.cilium_patches : []
}
