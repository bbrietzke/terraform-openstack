# ------------------------------------------------------------------------------
# Project
# ------------------------------------------------------------------------------
output "project_id" {
  description = "ID of the project."
  value       = module.brietzke-me.project_id
}

# ------------------------------------------------------------------------------
# Network
# ------------------------------------------------------------------------------
output "network_id" {
  description = "ID of the project network."
  value       = module.brietzke-me-network.network_id
}

output "subnet_ids" {
  description = "IDs of the subnets on the project network."
  value       = module.brietzke-me-network.subnets
}

output "security_group_ids" {
  description = "IDs of the shared security groups, keyed by the access they allow. \"default\" allows ping and traffic between its members."
  value       = module.brietzke-me-network.security_group_ids
}

# ------------------------------------------------------------------------------
# Kubernetes
# ------------------------------------------------------------------------------
output "kubeconfig" {
  description = "Raw kubeconfig YAML for accessing the Kubernetes cluster."
  value       = module.brietzke-me-kubernetes.kubeconfig
  sensitive   = true
}

output "talosconfig" {
  description = "Raw talosconfig YAML for managing nodes with talosctl."
  value       = module.brietzke-me-kubernetes.talosconfig
  sensitive   = true
}

output "kubernetes_vip_address" {
  description = "Internal Layer-2 Virtual IP (VIP) assigned to the control plane."
  value       = module.brietzke-me-kubernetes.vip_address
}

output "kubernetes_api_endpoint" {
  description = "Reachable endpoint for the Kubernetes API (Floating IP if enabled, otherwise internal VIP)."
  value       = module.brietzke-me-kubernetes.api_endpoint
}

output "talos_endpoints" {
  description = "Control plane addresses for the Talos API (node Floating IPs if enabled, otherwise private IPs)."
  value       = module.brietzke-me-kubernetes.talos_endpoints
}

output "control_plane_nodes" {
  description = "Map of control plane node names to their private IP addresses."
  value       = module.brietzke-me-kubernetes.control_plane_nodes
}

output "worker_nodes" {
  description = "Map of worker node names to their private IP addresses."
  value       = module.brietzke-me-kubernetes.worker_nodes
}

output "repositories" {
  value = module.brietzke-me-gitlab.repositories
}

# terraform output -json initial_passwords
output "initial_passwords" {
  value     = module.brietzke-me-gitlab.initial_passwords
  sensitive = true
}