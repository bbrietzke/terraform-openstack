  locals {
    tiers = {
      homelab  = { instances = 5, cores = 10, ram_gb = 20, volumes = 10, disk_gb = 250, floating_ips = 2,
  load_balancers = 1 }
      standard = { instances = 10, cores = 24, ram_gb = 48, volumes = 20, disk_gb = 500, floating_ips = 3,
  load_balancers = 2 }
    }

    limits = local.tiers[var.tier]
  }