# ------------------------------------------------------------------------------
# GitLab CE on two servers, reachable from the home network
#   gitlab     everything except the database
#   gitlab-db  PostgreSQL only, reachable only from gitlab
#
# Everything worth keeping is on each server's data volume, which survives a
# rebuild:
#   terraform apply -replace='module.gitlab.openstack_compute_instance_v2.this["gitlab"]'
#   terraform apply -replace='module.gitlab_db.openstack_compute_instance_v2.this["gitlab-db"]'
#
# Upgrade gitlab-db before gitlab, and keep both on the same version.
# ------------------------------------------------------------------------------
resource "random_password" "gitlab_db" {
  length  = 32
  special = false
}

# ------------------------------------------------------------------------------
# Security groups
# ------------------------------------------------------------------------------
resource "openstack_networking_secgroup_v2" "gitlab" {
  name        = "gitlab"
  description = "The GitLab server. Its members may connect to gitlab-db."
  tenant_id   = module.tenant.project_id
}

# allow-http only lets in the home network. Servers on the platform network, such
# as the runner, reach GitLab on its private address.
resource "openstack_networking_secgroup_rule_v2" "gitlab_https" {
  description       = "HTTPS from the platform network"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = var.subnet_cidr
  security_group_id = openstack_networking_secgroup_v2.gitlab.id
  tenant_id         = module.tenant.project_id
}

# Container registry: the home network, and servers on the platform network
resource "openstack_networking_secgroup_rule_v2" "gitlab_registry" {
  for_each = toset(["192.168.0.0/16", var.subnet_cidr])

  description       = "Container registry"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 5050
  port_range_max    = 5050
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.gitlab.id
  tenant_id         = module.tenant.project_id
}

resource "openstack_networking_secgroup_v2" "gitlab_db" {
  name        = "gitlab-db"
  description = "PostgreSQL and SSH from the GitLab server only"
  tenant_id   = module.tenant.project_id
}

resource "openstack_networking_secgroup_rule_v2" "gitlab_db" {
  for_each = { postgresql = 5432, ssh = 22 }

  description       = "${each.key} from the GitLab server"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = each.value
  port_range_max    = each.value
  remote_group_id   = openstack_networking_secgroup_v2.gitlab.id
  security_group_id = openstack_networking_secgroup_v2.gitlab_db.id
  tenant_id         = module.tenant.project_id
}

# ------------------------------------------------------------------------------
# Servers. The scripts expect exactly one data volume on each.
# ------------------------------------------------------------------------------
module "gitlab_db" {
  source = "../../modules/v2/compute"

  names       = ["gitlab-db"]
  image_name  = "ubuntu-26.04"
  flavor_name = "t3.medium"
  key_pair    = openstack_compute_keypair_v2.terraform.name

  user_data = templatefile("${path.module}/user-data/gitlab-db.sh.tftpl", {
    common = file("${path.module}/user-data/gitlab-common.sh")
    # The format PostgreSQL and "gitlab-ctl pg-password-md5 gitlab" use
    db_password_hash = md5("${random_password.gitlab_db.result}gitlab")
    client_cidr      = var.subnet_cidr
  })

  data_volumes = {
    data = { size = var.gitlab_db_volume_size }
  }

  network_id         = module.network.network_id
  subnet_id          = module.network.subnet_id
  security_group_ids = [openstack_networking_secgroup_v2.gitlab_db.id]
}

module "gitlab" {
  source = "../../modules/v2/compute"

  names       = ["gitlab"]
  image_name  = "ubuntu-26.04"
  flavor_name = "t3.xlarge"
  key_pair    = openstack_compute_keypair_v2.terraform.name
  floating_ip = true

  user_data = templatefile("${path.module}/user-data/gitlab.sh.tftpl", {
    common               = file("${path.module}/user-data/gitlab-common.sh")
    hostname             = var.gitlab_hostname
    cloudflare_dns_token = var.cloudflare_dns_token
    db_host              = module.gitlab_db.private_ips["gitlab-db"]
    db_password          = random_password.gitlab_db.result
  })

  data_volumes = {
    data = { size = var.gitlab_volume_size }
  }

  network_id = module.network.network_id
  subnet_id  = module.network.subnet_id
  security_group_ids = [
    module.tenant.default_security_group_id,
    module.tenant.ssh_security_group_id,
    module.tenant.http_security_group_id,
    openstack_networking_secgroup_v2.gitlab.id,
  ]
}
