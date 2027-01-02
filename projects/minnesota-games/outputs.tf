output "project_id" {
  value = module.tenant.tenant_id
}

output "network_id" {
  value = module.network.network_id
}

output "subnet_id" {
  value = module.network.subnet_id
}

# projects/minnesota-games-k8s reads this from the state
output "cluster_access" {
  description = "Logins that the cluster starts with."
  sensitive   = true
  value = {
    openstack        = { id = openstack_identity_application_credential_v3.cluster.id, secret = openstack_identity_application_credential_v3.cluster.secret }
    external_secrets = { id = openstack_identity_application_credential_v3.external_secrets.id, secret = openstack_identity_application_credential_v3.external_secrets.secret }
    repo             = { url = "https://gitlab.faultycloud.cloud/minnesota-games/argocd.git", username = gitlab_group_deploy_token.argocd.username, password = gitlab_group_deploy_token.argocd.token }
  }
}
