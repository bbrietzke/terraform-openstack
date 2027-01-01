  resource "openstack_compute_quotaset_v2" "this" {
    project_id = var.project_id
    instances  = local.limits.instances
    cores      = local.limits.cores
    ram        = local.limits.ram_gb * 1024
  }

  resource "openstack_blockstorage_quotaset_v3" "this" {
    project_id = var.project_id
    volumes    = local.limits.volumes
    snapshots  = local.limits.volumes
    gigabytes  = local.limits.disk_gb # snapshots count too
  }

  resource "openstack_networking_quota_v2" "this" {
    project_id = var.project_id
    floatingip = local.limits.floating_ips
  }

  resource "openstack_lb_quota_v2" "this" {
    project_id   = var.project_id
    loadbalancer = local.limits.load_balancers
  }
