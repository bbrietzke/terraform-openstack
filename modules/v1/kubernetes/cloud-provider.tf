# ------------------------------------------------------------------------------
# OpenStack credentials for the cluster
# ------------------------------------------------------------------------------
# All of this is created in the project the openstack provider is logged in to.
data "openstack_identity_auth_scope_v3" "current" {
  count = var.external_cloud_provider ? 1 : 0
  name  = "current"
}

data "openstack_identity_role_v3" "load_balancer_member" {
  count = var.external_cloud_provider ? 1 : 0
  name  = "load-balancer_member"
}

data "openstack_networking_network_v2" "floating_ip_pool" {
  count    = var.external_cloud_provider && var.floating_ip_pool != null ? 1 : 0
  name     = var.floating_ip_pool
  external = true
}

# An application credential can only carry roles its user holds on the project
resource "openstack_identity_role_assignment_v3" "load_balancer_member" {
  count      = var.external_cloud_provider ? 1 : 0
  user_id    = data.openstack_identity_auth_scope_v3.current[0].user_id
  project_id = data.openstack_identity_auth_scope_v3.current[0].project_id
  role_id    = data.openstack_identity_role_v3.load_balancer_member[0].id

  # Replacing this would make Keystone delete the application credential. The
  # data sources above can be unknown during a plan, which would trigger that.
  lifecycle {
    ignore_changes = all
  }
}

# Limited to these roles, so the cluster never holds admin rights or a password
resource "openstack_identity_application_credential_v3" "cloud_provider" {
  count       = var.external_cloud_provider ? 1 : 0
  name        = "${var.cluster_name}-cloud-provider"
  description = "Cloud controller manager and Cinder CSI of the ${var.cluster_name} Kubernetes cluster"
  roles       = ["reader", "member", "load-balancer_member"]

  depends_on = [openstack_identity_role_assignment_v3.load_balancer_member]

  # The secret only reaches the cluster when control plane nodes are created, so
  # replacing this would cut off a running cluster. To rotate it, also update the
  # cloud-config secret and the control plane nodes' machine config.
  lifecycle {
    ignore_changes = all

    precondition {
      condition     = var.openstack_auth_url != null
      error_message = "openstack_auth_url is required when external_cloud_provider is true."
    }
  }
}

# ------------------------------------------------------------------------------
# Cloud controller manager: node metadata and LoadBalancer services
# ------------------------------------------------------------------------------
locals {
  cloud_config = var.external_cloud_provider ? templatefile("${path.module}/templates/cloud.conf.tftpl", {
    auth_url            = var.openstack_auth_url == null ? "" : var.openstack_auth_url
    region              = data.openstack_identity_auth_scope_v3.current[0].region
    credential_id       = openstack_identity_application_credential_v3.cloud_provider[0].id
    credential_secret   = openstack_identity_application_credential_v3.cloud_provider[0].secret
    floating_network_id = one(data.openstack_networking_network_v2.floating_ip_pool[*].id)
  }) : ""

  ccm_install_manifest = templatefile("${path.module}/templates/ccm-install.yaml.tftpl", {
    cluster_name        = var.cluster_name
    cloud_config_base64 = base64encode(local.cloud_config)
    chart_version       = var.cloud_controller_manager_version
    helm_version        = var.helm_version
  })

  # Control plane nodes only. Talos before v1.14
  ccm_patches_legacy = [
    yamlencode({
      cluster = {
        inlineManifests = [
          {
            name     = "ccm-install"
            contents = local.ccm_install_manifest
          }
        ]
      }
    })
  ]

  # Talos v1.14 and later
  ccm_patches_multi_doc = [
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "KubeInlineManifestConfig"
      name       = "ccm-install"
      manifest   = local.ccm_install_manifest
    })
  ]

  ccm_patches_for_version = local.talos_multi_doc_config ? local.ccm_patches_multi_doc : local.ccm_patches_legacy
  ccm_patches             = var.external_cloud_provider ? local.ccm_patches_for_version : []
}
