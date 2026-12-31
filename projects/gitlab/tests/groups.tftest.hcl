mock_provider "gitlab" {}

variables {
  gitlab_token = "test"
}

run "platform" {
  assert {
    condition     = module.platform.group_id != null
    error_message = "The platform group is missing."
  }
}

run "bad_name" {
  command = plan

  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name = "Not Valid"
  }

  expect_failures = [var.name]
}

run "visibility_default" {
  command = plan

  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name = "test"
  }

  assert {
    condition     = gitlab_group.this.visibility_level == "public"
    error_message = "Groups should be public unless told otherwise."
  }
}

run "visibility_private" {
  command = plan

  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name       = "test"
    visibility = "private"
  }

  assert {
    condition     = gitlab_group.this.visibility_level == "private"
    error_message = "The visibility setting is ignored."
  }
}

run "bad_visibility" {
  command = plan

  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name       = "test"
    visibility = "secret"
  }

  expect_failures = [var.visibility]
}

run "forks" {
  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name  = "test"
    forks = ["platform/argocd"]
  }

  override_resource {
    target = gitlab_group.this
    values = { id = "7" }
  }

  override_data {
    target = data.gitlab_project.source
    values = { id = "42" }
  }

  assert {
    condition     = gitlab_project.fork["platform/argocd"].path == "argocd" && gitlab_project.fork["platform/argocd"].namespace_id == 7
    error_message = "The fork should be argocd, in the new group."
  }

  assert {
    condition     = gitlab_project.fork["platform/argocd"].forked_from_project_id == 42 && gitlab_project.fork["platform/argocd"].mr_default_target_self
    error_message = "The fork should come from platform/argocd and keep its merge requests."
  }
}

run "fork_without_group" {
  command = plan

  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name  = "test"
    forks = ["argocd"]
  }

  expect_failures = [var.forks]
}

run "forks_with_the_same_name" {
  command = plan

  module {
    source = "../../modules/v2/gitlab"
  }

  variables {
    name  = "test"
    forks = ["platform/argocd", "other/argocd"]
  }

  expect_failures = [var.forks]
}
