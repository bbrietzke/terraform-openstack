# ------------------------------------------------------------------------------
# OpenStack credentials for the cluster
# ------------------------------------------------------------------------------
data "openstack_identity_auth_scope_v3" "current" {
  name = "current"
}

data "openstack_identity_user_v3" "owner" {
  name = var.openstack_user
}

data "openstack_identity_role_v3" "load_balancer_member" {
  name = "load-balancer_member"
}

# An application credential can only carry roles its user holds on the project
resource "openstack_identity_role_assignment_v3" "load_balancer_member" {
  user_id    = data.openstack_identity_user_v3.owner.id
  project_id = data.openstack_identity_auth_scope_v3.current.project_id
  role_id    = data.openstack_identity_role_v3.load_balancer_member.id
}

# Limited to these roles, so the cluster never holds admin rights or a password
resource "openstack_identity_application_credential_v3" "kubernetes" {
  name        = "kubernetes-${var.cluster_name}"
  description = "Cloud controller manager and Cinder CSI of the ${var.cluster_name} Kubernetes cluster"
  # reader is implied by member; leaving it out would replace this on every apply
  roles = ["reader", "member", "load-balancer_member"]

  depends_on = [openstack_identity_role_assignment_v3.load_balancer_member]
}

data "openstack_networking_network_v2" "external" {
  name     = var.floating_ip_pool
  external = true
}

# ------------------------------------------------------------------------------
# Cloud controller manager: node metadata and LoadBalancer services
# ------------------------------------------------------------------------------
resource "helm_release" "cloud_controller_manager" {
  name       = "openstack-cloud-controller-manager"
  repository = "https://kubernetes.github.io/cloud-provider-openstack"
  chart      = "openstack-cloud-controller-manager"
  version    = var.cloud_provider_openstack_version
  namespace  = "kube-system"

  values = [yamlencode({
    cluster = { name = var.cluster_name }

    # Cilium routes pod traffic, so the route controller is not needed
    enabledControllers = ["cloud-node", "cloud-node-lifecycle", "service"]

    # The default host paths do not exist on Talos, whose root is read-only
    extraVolumes      = []
    extraVolumeMounts = []

    # Also creates the cloud-config secret, which the Cinder CSI driver shares
    cloudConfig = {
      global = {
        auth-url                      = var.openstack_auth_url
        region                        = var.openstack_region
        application-credential-id     = openstack_identity_application_credential_v3.kubernetes.id
        application-credential-secret = openstack_identity_application_credential_v3.kubernetes.secret
      }
      loadBalancer = {
        floating-network-id = data.openstack_networking_network_v2.external.id
        # OVN load balancers need no amphora VMs. They are TCP/UDP only and
        # support no other balancing method.
        lb-provider = "ovn"
        lb-method   = "SOURCE_IP_PORT"
        # OVN keeps the client's address, so the nodes' security group would block
        # it. This opens only each service's own port, for as long as it exists.
        manage-security-groups = "true"
      }
    }
  })]

  # Argo CD manages this release after the first install, from the same chart and
  # values. This also freezes the cloud-config secret: after replacing the
  # application credential, update that secret by hand.
  lifecycle {
    ignore_changes = all
  }
}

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

  depends_on = [helm_release.cloud_controller_manager]

  # Managed by Argo CD after the first install, like the cloud controller manager
  lifecycle {
    ignore_changes = all
  }
}
