# ---------------------------------------------------------------------------
# gitlab: GitLab CE on two servers, reachable from the home network.
#   gitlab     everything except the database
#   gitlab-db  PostgreSQL only, reachable only from gitlab
#
# Everything worth keeping is on each server's data volume, which survives a
# rebuild:
#   terraform apply -replace='module.gitlab.openstack_compute_instance_v2.this["gitlab"]'
#   terraform apply -replace='module.gitlab_db.openstack_compute_instance_v2.this["gitlab-db"]'
# Removing the modules deletes the volumes too.
#
# Upgrade gitlab-db before gitlab, and keep both on the same version.
# ---------------------------------------------------------------------------
resource "random_password" "gitlab_db" {
  length  = 32
  special = false
}

# Marks the GitLab server, so that gitlab-db can let in only that one
resource "openstack_networking_secgroup_v2" "gitlab" {
  name        = "gitlab"
  description = "Members may connect to gitlab-db"
}

resource "openstack_networking_secgroup_v2" "gitlab_db" {
  name        = "gitlab-db"
  description = "PostgreSQL from the GitLab server only"
}

resource "openstack_networking_secgroup_rule_v2" "gitlab_db" {
  for_each = { postgresql = 5432 }

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = each.value
  port_range_max    = each.value
  remote_group_id   = openstack_networking_secgroup_v2.gitlab.id
  security_group_id = openstack_networking_secgroup_v2.gitlab_db.id
}

# Worn by servers without a floating IP: log in to them with "ssh -J" through
# the GitLab server
resource "openstack_networking_secgroup_v2" "ssh_from_gitlab" {
  name        = "ssh-from-gitlab"
  description = "SSH from the GitLab server only"
}

resource "openstack_networking_secgroup_rule_v2" "ssh_from_gitlab" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_group_id   = openstack_networking_secgroup_v2.gitlab.id
  security_group_id = openstack_networking_secgroup_v2.ssh_from_gitlab.id
}

module "gitlab_db" {
  source = "./v1/modules/compute"

  names       = ["gitlab-db"]
  image_name  = "ubuntu-26.04"
  flavor_name = "t3.medium"
  key_pair    = openstack_compute_keypair_v2.admin.name

  user_data = templatefile("${path.module}/user-data/gitlab-db.sh.tftpl", {
    common = file("${path.module}/user-data/gitlab-common.sh")
    # The format PostgreSQL and "gitlab-ctl pg-password-md5 gitlab" use
    db_password_hash = md5("${random_password.gitlab_db.result}gitlab")
    client_cidr      = var.platform_subnet_cidr
  })

  # The user data expects exactly one data volume
  data_volumes = {
    data = { size = var.gitlab_db_volume_size }
  }

  network_id = module.platform_network.network_id
  subnet_id  = module.platform_network.subnets[0]
  security_group_ids = [
    openstack_networking_secgroup_v2.gitlab_db.id,
    openstack_networking_secgroup_v2.ssh_from_gitlab.id,
  ]
}

module "gitlab" {
  source = "./v1/modules/compute"

  names       = ["gitlab"]
  image_name  = "ubuntu-26.04"
  flavor_name = "t3.xlarge"
  key_pair    = openstack_compute_keypair_v2.admin.name

  user_data = templatefile("${path.module}/user-data/gitlab.sh.tftpl", {
    common               = file("${path.module}/user-data/gitlab-common.sh")
    hostname             = var.gitlab_hostname
    cloudflare_dns_token = var.cloudflare_dns_token
    db_host              = module.gitlab_db.servers["gitlab-db"].private_ip
    db_password          = random_password.gitlab_db.result
  })

  # The user data expects exactly one data volume
  data_volumes = {
    data = { size = var.gitlab_data_volume_size }
  }

  network_id       = module.platform_network.network_id
  subnet_id        = module.platform_network.subnets[0]
  floating_ip_pool = "public"
  security_group_ids = [
    module.platform_network.security_group_ids["default"],
    module.platform_network.security_group_ids["ssh"],
    module.platform_network.security_group_ids["http"],
    openstack_networking_secgroup_v2.gitlab.id,
  ]
}

