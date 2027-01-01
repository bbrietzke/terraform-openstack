# terraform output -raw kubeconfig
output "kubeconfig" {
  value     = module.kubernetes.kubeconfig
  sensitive = true
}

# terraform output -raw talosconfig
output "talosconfig" {
  value     = module.kubernetes.talosconfig
  sensitive = true
}

output "api_endpoint" {
  value = module.kubernetes.api_endpoint
}

output "talos_endpoint" {
  value = module.kubernetes.talos_endpoint
}

output "control_plane_nodes" {
  value = module.kubernetes.control_plane_nodes
}

output "worker_nodes" {
  value = module.kubernetes.worker_nodes
}
