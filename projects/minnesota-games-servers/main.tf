# ------------------------------------------------------------------------------
# minnesota.games: Mastodon on three servers
#   mastodon  the website, its background jobs and the Cloudflare tunnel, in containers
#   db        PostgreSQL
#   valkey    Valkey: job queues and cache
#
# db and valkey are only reachable from mastodon. Visitors come in through the
# tunnel: no port is open to the internet. Uploaded files are in Ceph's S3.
#
# What has to survive a rebuild is on each server's data volume:
#   terraform apply -replace='module.db.openstack_compute_instance_v2.this["db"]'
#
# The project, its network and its limits are in projects/minnesota-games.
# ------------------------------------------------------------------------------

# Stops Terraform when the credential is for another project
data "openstack_identity_auth_scope_v3" "current" {
  name = "current"

  lifecycle {
    postcondition {
      condition     = self.project_name == var.project_name
      error_message = "The cloud \"${var.os_cloud}\" in clouds.yaml is for the project ${self.project_name}, not ${var.project_name}. The servers would be created there."
    }
  }
}

locals {
  project_id = data.openstack_identity_auth_scope_v3.current.project_id
  common     = file("${path.module}/user-data/common.sh")
}

data "openstack_networking_network_v2" "this" {
  name      = var.network_name
  tenant_id = local.project_id
}

data "openstack_networking_subnet_v2" "this" {
  network_id = data.openstack_networking_network_v2.this.id
}

data "openstack_networking_secgroup_v2" "ssh" {
  name      = "allow-ssh"
  tenant_id = local.project_id
}

# ------------------------------------------------------------------------------
# Secrets. They are in the state, which is the only copy of the encryption keys.
# ------------------------------------------------------------------------------
resource "random_password" "db" {
  length  = 32
  special = false
}

resource "random_password" "valkey" {
  length  = 32
  special = false
}

resource "random_password" "backup" {
  length  = 40
  special = false

  lifecycle {
    prevent_destroy = true # the backups can't be read without it
  }
}

resource "random_password" "secret_key_base" {
  length  = 128
  special = false

  lifecycle {
    prevent_destroy = true
  }
}

# A new value makes what Mastodon encrypted in the database unreadable
resource "random_password" "encryption" {
  for_each = toset(["DETERMINISTIC_KEY", "KEY_DERIVATION_SALT", "PRIMARY_KEY"])

  length  = 32
  special = false

  lifecycle {
    prevent_destroy = true
  }
}

# ------------------------------------------------------------------------------
# Security groups
# ------------------------------------------------------------------------------
resource "openstack_networking_secgroup_v2" "mastodon" {
  name        = "mastodon"
  description = "The Mastodon server. Its members may connect to db and valkey."
}

resource "openstack_networking_secgroup_v2" "db" {
  name        = "db"
  description = "PostgreSQL and SSH from the Mastodon server only"
}

resource "openstack_networking_secgroup_v2" "valkey" {
  name        = "valkey"
  description = "Valkey and SSH from the Mastodon server only"
}

resource "openstack_networking_secgroup_rule_v2" "from_mastodon" {
  for_each = {
    db_postgresql = { port = 5432, group = openstack_networking_secgroup_v2.db.id }
    db_ssh        = { port = 22, group = openstack_networking_secgroup_v2.db.id }
    valkey_valkey = { port = 6379, group = openstack_networking_secgroup_v2.valkey.id }
    valkey_ssh    = { port = 22, group = openstack_networking_secgroup_v2.valkey.id }
  }

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_group_id   = openstack_networking_secgroup_v2.mastodon.id
  security_group_id = each.value.group
}

# Key pairs belong to the account of the credential, which can't see those of other accounts
# The servers use its id, which is the same as its name but makes them wait for it
resource "openstack_compute_keypair_v2" "this" {
  name       = var.project_name
  public_key = trimspace(file(pathexpand(var.public_key_file)))
}

# ------------------------------------------------------------------------------
# Servers. The scripts expect exactly one data volume on each.
# ------------------------------------------------------------------------------
module "db" {
  source = "../../modules/v2/compute"

  names       = ["db"]
  image_name  = "ubuntu-26.04"
  flavor_name = var.db_flavor
  key_pair    = openstack_compute_keypair_v2.this.id

  user_data = templatefile("${path.module}/user-data/db.sh.tftpl", {
    common          = local.common
    db_password     = random_password.db.result
    client_cidr     = data.openstack_networking_subnet_v2.this.cidr
    backup          = var.backup
    backup_password = random_password.backup.result
  })

  data_volumes = {
    data = { size = var.db_volume_size }
  }

  network_id         = data.openstack_networking_network_v2.this.id
  subnet_id          = data.openstack_networking_subnet_v2.this.id
  security_group_ids = [openstack_networking_secgroup_v2.db.id]
}

module "valkey" {
  source = "../../modules/v2/compute"

  names       = ["valkey"]
  image_name  = "ubuntu-26.04"
  flavor_name = var.valkey_flavor
  key_pair    = openstack_compute_keypair_v2.this.id

  user_data = templatefile("${path.module}/user-data/valkey.sh.tftpl", {
    common          = local.common
    valkey_password = random_password.valkey.result
  })

  data_volumes = {
    data = { size = 10 }
  }

  network_id         = data.openstack_networking_network_v2.this.id
  subnet_id          = data.openstack_networking_subnet_v2.this.id
  security_group_ids = [openstack_networking_secgroup_v2.valkey.id]
}

module "mastodon" {
  source = "../../modules/v2/compute"

  names       = ["mastodon"]
  image_name  = "ubuntu-26.04"
  flavor_name = var.mastodon_flavor
  key_pair    = openstack_compute_keypair_v2.this.id
  floating_ip = true # only for SSH from home

  user_data = templatefile("${path.module}/user-data/mastodon.sh.tftpl", {
    common           = local.common
    domain           = var.domain
    media_domain     = var.media_domain
    mastodon_version = var.mastodon_version
    tunnel_token     = var.cloudflare_tunnel_token
    s3               = var.s3
    s3_host          = trimprefix(var.s3.endpoint, "https://")
    email_token      = var.cloudflare_email_token
    mail_from        = var.mail_from
    db_host          = module.db.private_ips["db"]
    db_password      = random_password.db.result
    valkey_host      = module.valkey.private_ips["valkey"]
    valkey_password  = random_password.valkey.result
    secret_key_base  = random_password.secret_key_base.result
    encryption       = { for name, key in random_password.encryption : name => key.result }
  })

  data_volumes = {
    data = { size = 10 }
  }

  network_id = data.openstack_networking_network_v2.this.id
  subnet_id  = data.openstack_networking_subnet_v2.this.id
  security_group_ids = [
    openstack_networking_secgroup_v2.mastodon.id,
    data.openstack_networking_secgroup_v2.ssh.id,
  ]
}
