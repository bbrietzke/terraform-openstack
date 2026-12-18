# ---------------------------------------------------------------------------
# quotas: limits of the admin project, which holds everything in this config.
#
# Anything not listed keeps its current value. Removing a resource does not
# restore the old limit: change the number instead.
# ---------------------------------------------------------------------------
locals {
  admin_project_id = "7632a49de1db4ce98f6cb91b32d62dbe"
}

resource "openstack_compute_quotaset_v2" "admin" {
  project_id = local.admin_project_id
  cores      = 64
  ram        = 131072 # MB (128 GB)
  instances  = 40
}

resource "openstack_blockstorage_quotaset_v3" "admin" {
  project_id = local.admin_project_id
  volumes    = 40
}

resource "openstack_networking_quota_v2" "admin" {
  project_id     = local.admin_project_id
  security_group = 40
}
