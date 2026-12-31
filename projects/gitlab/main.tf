# GitLab groups that belong to the cloud itself. A tenant's group is made in the
# tenant's own project, with the same module. The GitLab servers are in
# projects/admin.
module "platform" {
  source = "../../modules/v2/gitlab"

  name        = "platform"
  description = "The cloud's own repositories."
}
