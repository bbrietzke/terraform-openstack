output "kubeconfig" {
  description = "For kubectl. It gives full access to the cluster."
  value       = talos_cluster_kubeconfig.this.kubeconfig_raw
  sensitive   = true
}

output "talosconfig" {
  description = "For talosctl. It gives full access to the nodes."
  value       = data.talos_client_configuration.this.talos_config
  sensitive   = true
}

output "api_endpoint" {
  description = "Address of the Kubernetes API."
  value       = "https://${local.api_public_ip}:6443"
}

output "talos_endpoint" {
  description = "Address of the Talos API."
  value       = local.talos_ip
}

output "control_plane_nodes" {
  description = "Private addresses of the control plane nodes, by name."
  value       = zipmap(local.control_plane_names, local.control_plane_ips)
}

output "worker_nodes" {
  description = "Private addresses of the workers, by name."
  value       = zipmap(local.worker_names, local.worker_ips)
}
