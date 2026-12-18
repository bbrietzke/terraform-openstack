# ---------------------------------------------------------------------------
# gitlab-runner: runs CI jobs for every GitLab project, in Docker containers.
#
# Created once gitlab_runner_token is set. The server holds nothing worth
# keeping, so it can be rebuilt at any time:
#   terraform apply -replace='module.gitlab_runner[0].openstack_compute_instance_v2.this["gitlab-runner"]'
# ---------------------------------------------------------------------------

# Inside the cloud, OpenStack's DNS resolves GitLab's name to its private
# address, which allow-http does not cover
resource "openstack_networking_secgroup_rule_v2" "gitlab_https_platform" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = var.platform_subnet_cidr
  security_group_id = openstack_networking_secgroup_v2.gitlab.id
}

module "gitlab_runner" {
  source = "./v1/modules/compute"
  count  = nonsensitive(var.gitlab_runner_token != null) ? 1 : 0

  names       = ["gitlab-runner"]
  image_name  = "ubuntu-26.04"
  flavor_name = "t3.large"
  key_pair    = openstack_compute_keypair_v2.admin.name

  user_data = templatefile("${path.module}/user-data/gitlab-runner.sh.tftpl", {
    hostname     = var.gitlab_hostname
    runner_token = var.gitlab_runner_token
    concurrent   = 2
  })

  network_id         = module.platform_network.network_id
  subnet_id          = module.platform_network.subnets[0]
  security_group_ids = [openstack_networking_secgroup_v2.ssh_from_gitlab.id]
}


