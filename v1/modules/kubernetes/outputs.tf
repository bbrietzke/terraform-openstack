# ------------------------------------------------------------------------------
# Sensitive Credentials
# ------------------------------------------------------------------------------
output "kubeconfig" {
  description = "Raw kubeconfig YAML for accessing the Kubernetes cluster."
  value       = talos_cluster_kubeconfig.this.kubeconfig_raw
  sensitive   = true
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = local.talos_endpoints
  nodes                = local.cp_private_ips
}

output "talosconfig" {
  description = "Raw talosconfig YAML for managing nodes with talosctl."
  value       = data.talos_client_configuration.this.talos_config
  sensitive   = true
}

# ------------------------------------------------------------------------------
# Cluster Endpoints & Node Details
# ------------------------------------------------------------------------------
output "vip_address" {
  description = "Internal Layer-2 Virtual IP (VIP) assigned to the control plane."
  value       = local.vip_address
}

output "api_endpoint" {
  description = "Reachable endpoint for the Kubernetes API (Floating IP if enabled, otherwise internal VIP)."
  value       = local.api_endpoint
}

output "talos_endpoints" {
  description = "Control plane addresses for the Talos API (node Floating IPs if enabled, otherwise private IPs)."
  value       = local.talos_endpoints
}

output "control_plane_nodes" {
  description = "Map of control plane node names to their private IP addresses."
  value = {
    for idx, instance in openstack_compute_instance_v2.control_plane :
    instance.name => openstack_networking_port_v2.cp_ports[idx].all_fixed_ips[0]
  }
}

output "worker_nodes" {
  description = "Map of worker node names to their private IP addresses."
  value = {
    for idx, instance in openstack_compute_instance_v2.worker :
    instance.name => openstack_networking_port_v2.worker_ports[idx].all_fixed_ips[0]
  }
}
