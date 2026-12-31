# ------------------------------------------------------------------------------
# GitLab runner: runs the CI jobs, each in its own Docker container
#
# Created once gitlab_runner_token is set. It holds nothing worth keeping, so it
# can be rebuilt at any time:
#   terraform apply -replace='module.gitlab_runner[0].openstack_compute_instance_v2.this["gitlab-runner"]'
#
# Jobs may build container images, which needs privileged containers. That lets a
# job take over this server, so only give it to projects whose authors you trust,
# and don't keep anything else here.
# ------------------------------------------------------------------------------
variable "gitlab_runner_token" {
  description = "Token (glrt-...) that GitLab shows when you create a runner. Null creates no runner."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.gitlab_runner_token == null ? true : startswith(var.gitlab_runner_token, "glrt-")
    error_message = "gitlab_runner_token must start with \"glrt-\"."
  }
}

variable "gitlab_runner_concurrent" {
  description = "How many jobs run at the same time."
  type        = number
  default     = 2
}

# The runner asks GitLab for work, so nothing needs to reach it except SSH
resource "openstack_networking_secgroup_v2" "gitlab_runner" {
  name        = "gitlab-runner"
  description = "SSH from the GitLab server only"
  tenant_id   = module.tenant.project_id
}

resource "openstack_networking_secgroup_rule_v2" "gitlab_runner_ssh" {
  description       = "ssh from the GitLab server"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_group_id   = openstack_networking_secgroup_v2.gitlab.id
  security_group_id = openstack_networking_secgroup_v2.gitlab_runner.id
  tenant_id         = module.tenant.project_id
}

module "gitlab_runner" {
  source = "../../modules/v2/compute"
  count  = nonsensitive(var.gitlab_runner_token != null) ? 1 : 0

  names       = ["gitlab-runner"]
  image_name  = "ubuntu-26.04"
  flavor_name = "t3.large"
  key_pair    = openstack_compute_keypair_v2.terraform.name

  user_data = templatefile("${path.module}/user-data/gitlab-runner.sh.tftpl", {
    hostname     = var.gitlab_hostname
    runner_token = var.gitlab_runner_token
    concurrent   = var.gitlab_runner_concurrent
  })

  network_id         = module.network.network_id
  subnet_id          = module.network.subnet_id
  security_group_ids = [openstack_networking_secgroup_v2.gitlab_runner.id]
}

output "gitlab_runner_private_ip" {
  description = "Reach the runner with: ssh -J ubuntu@<GitLab's floating_ip> ubuntu@<this address>"
  value       = one(module.gitlab_runner[*].private_ips["gitlab-runner"])
}
