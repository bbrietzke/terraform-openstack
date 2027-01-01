locals {
  # Fixed so that files on a kept data volume still belong to hermes after a rebuild
  hermes_uid = 9100

  api_remote = length(var.api_server.allowed_cidrs) + length(var.api_server.allowed_security_group_ids) > 0
  api_host   = local.api_remote ? "0.0.0.0" : "127.0.0.1"

  api_environment = var.api_server.enabled ? {
    API_SERVER_ENABLED = "true"
    API_SERVER_HOST    = local.api_host
    API_SERVER_PORT    = tostring(var.api_server.port)
    API_SERVER_KEY     = random_password.api_key.result
  } : {}

  webhook_environment = var.webhook.enabled ? {
    WEBHOOK_ENABLED = "true"
    WEBHOOK_PORT    = tostring(var.webhook.port)
    WEBHOOK_SECRET  = random_password.webhook.result
  } : {}

  home_files = merge(var.files, var.instructions != null ? { ".hermes/SOUL.md" = var.instructions } : {})

  env_file = join("", [for k, v in merge(var.environment, local.api_environment, local.webhook_environment) : "${k}='${v}'\n"])

  # hermes config set KEY VALUE, run in this order
  settings = concat(
    [
      ["model.provider", var.model.provider],
      ["model.default", var.model.name],
      ["terminal.backend", var.terminal_backend],
    ],
    var.model.base_url != null ? [["model.base_url", var.model.base_url]] : [],
  )
}

# ------------------------------------------------------------------------------
# Security group
# ------------------------------------------------------------------------------
resource "openstack_networking_secgroup_v2" "this" {
  name        = var.name
  description = "Hermes Agent API"
}

resource "openstack_networking_secgroup_rule_v2" "api_cidr" {
  for_each = var.api_server.enabled ? toset(var.api_server.allowed_cidrs) : []

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = var.api_server.port
  port_range_max    = var.api_server.port
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.this.id
}

resource "openstack_networking_secgroup_rule_v2" "api_group" {
  for_each = var.api_server.enabled ? toset(var.api_server.allowed_security_group_ids) : []

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = var.api_server.port
  port_range_max    = var.api_server.port
  remote_group_id   = each.key
  security_group_id = openstack_networking_secgroup_v2.this.id
}

resource "openstack_networking_secgroup_rule_v2" "webhook" {
  for_each = var.webhook.enabled ? toset(var.webhook.allowed_cidrs) : []

  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = var.webhook.port
  port_range_max    = var.webhook.port
  remote_ip_prefix  = each.key
  security_group_id = openstack_networking_secgroup_v2.this.id
}

resource "random_password" "webhook" {
  length  = 48
  special = false
}

# Hermes requires a key on the API, even on the server itself
resource "random_password" "api_key" {
  length  = 48
  special = false
}

# ------------------------------------------------------------------------------
# Data volume, kept when the server is rebuilt
# ------------------------------------------------------------------------------
resource "openstack_blockstorage_volume_v3" "data" {
  count = var.data_volume_size != null ? 1 : 0

  name        = "${var.name}-data"
  size        = var.data_volume_size
  volume_type = var.data_volume_type
}

resource "openstack_compute_volume_attach_v2" "data" {
  count = var.data_volume_size != null ? 1 : 0

  instance_id = module.server.servers[var.name].id
  volume_id   = openstack_blockstorage_volume_v3.data[0].id
}

# ------------------------------------------------------------------------------
# Server
# ------------------------------------------------------------------------------
module "server" {
  source = "../compute"

  names            = [var.name]
  image_name       = var.image_name
  flavor_name      = var.flavor_name
  boot_volume_size = var.boot_volume_size
  key_pair         = var.key_pair

  user_data = templatefile("${path.module}/user-data.yaml.tftpl", {
    uid            = local.hermes_uid
    version        = var.hermes_version
    install_args   = join(" ", concat(["--skip-computer-use"], var.install_browser ? [] : ["--skip-browser"]))
    settings       = local.settings
    env_file       = local.env_file
    data_volume_id = var.data_volume_size != null ? openstack_blockstorage_volume_v3.data[0].id : ""
    api_enabled    = var.api_server.enabled
    api_port       = var.api_server.port
    docker         = var.terminal_backend == "docker"
    block_metadata = var.block_metadata
    packages       = var.packages
    scripts        = var.scripts
    files          = local.home_files
    git_repos      = var.git_repos
    managed_config = length(var.managed_config) > 0 ? yamlencode(var.managed_config) : ""
  })

  network_id         = var.network_id
  subnet_id          = var.subnet_id
  floating_ip_pool   = var.floating_ip_pool
  security_group_ids = concat([openstack_networking_secgroup_v2.this.id], var.security_group_ids)
}
