# ---------------------------------------------------------------------------
# public: external provider network bridged to the real world.
# Creating a provider/external network requires the admin role.
# ---------------------------------------------------------------------------
# resource "openstack_networking_network_v2" "public" {
#   name           = "public"
#   admin_state_up = true
#   external       = true
#   shared         = false

#   segments {
#     network_type     = var.public_network_type
#     physical_network = var.public_physical_network
#     segmentation_id  = var.public_network_type == "vlan" ? var.public_segmentation_id : null
#   }
# }

# resource "openstack_networking_subnet_v2" "public" {
#   name            = "public-subnet"
#   network_id      = openstack_networking_network_v2.public.id
#   cidr            = var.public_subnet_cidr
#   ip_version      = 4
#   gateway_ip      = var.public_gateway_ip
#   enable_dhcp     = false
#   dns_nameservers = var.public_dns_nameservers

#   allocation_pool {
#     start = var.public_allocation_pool.start
#     end   = var.public_allocation_pool.end
#   }
# }

# ---------------------------------------------------------------------------
# platform: internal network, addressed from a dedicated subnet pool.
# ---------------------------------------------------------------------------


module "platform_network" {
  source = "./v1/modules/networks"

  network_name        = "platform"
  network_subnet_cidr = var.platform_subnet_cidr
  external_network    = "72e19ffd-87e5-4b66-b840-243a70f667be"
  project_id          = "7632a49de1db4ce98f6cb91b32d62dbe"
}

# module "test_project" {
#   source = "./v1/modules/projects"

#   project_name        = "test-project"
#   project_description = "Test Project"
#   initial_password    = var.project_initial_password # declare as sensitive in variables.tf
#   admin_user = {
#     name        = "project-admin"
#     description = "Admin User"
#     email       = "admin@example.com"
#   }
#   member_users = [{
#     name        = "project-member"
#     description = "Member User"
#     email       = "member@example.com"
#   }]
# }

# module "test_network" {
#   source = "./v1/modules/networks"

#   network_name          = "test-network"
#   network_subnet_cidr   = "10.0.3.192/26"
#   external_network      = openstack_networking_network_v2.public.id

#   project_id = module.test_project.project_id
# }
