locals {
  # projects/people makes the Pocket ID group: its name must be exactly the same
  members_group_name = "openstack-${var.project_name}"
}
